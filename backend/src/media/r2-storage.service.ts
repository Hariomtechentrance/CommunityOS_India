import {
  BadRequestException,
  HttpException,
  HttpStatus,
  Injectable,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  DeleteObjectsCommand,
  ListObjectsV2Command,
  PutObjectCommand,
  S3Client,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { randomUUID } from 'crypto';

export type MediaKind = 'image' | 'video' | 'audio';
export const MEDIA_KINDS: MediaKind[] = ['image', 'video', 'audio'];

/**
 * Media that only lives for a limited time goes under its own top-level
 * prefix so an R2 lifecycle rule can delete it automatically - e.g. a rule
 * on `stories/` that deletes objects after 2 days, since stories expire
 * after 24h and nothing (archive, highlights, reports) references them
 * afterwards. Everything else stays under the permanent per-kind prefixes.
 */
export type MediaPurpose = 'story';
export const MEDIA_PURPOSES: MediaPurpose[] = ['story'];
const PURPOSE_PREFIX: Record<MediaPurpose, string> = { story: 'stories' };

export interface UploadRequest {
  kind: MediaKind;
  contentType: string;
  size: number;
  thumbnailSize?: number;
  purpose?: MediaPurpose;
}

const MB = 1024 * 1024;

/**
 * Per-kind upload rules. The client compresses media on-device before asking
 * for an upload URL (a 90s reel lands around 15-25MB, a photo around
 * 150-300KB), so these caps are deliberately well above normal sizes - they
 * exist to bound abuse and the "compression wasn't possible" fallback (e.g.
 * the web build), not to reject ordinary uploads.
 *
 * The file extension is derived from the content type here, never from a
 * client-supplied filename, so the stored object's extension always matches
 * what R2 will serve it as.
 */
const KIND_RULES: Record<
  MediaKind,
  { prefix: string; maxBytes: number; types: Record<string, string> }
> = {
  image: {
    prefix: 'images',
    maxBytes: 15 * MB,
    types: {
      'image/jpeg': 'jpg',
      'image/png': 'png',
      'image/webp': 'webp',
      'image/gif': 'gif',
    },
  },
  video: {
    prefix: 'videos',
    maxBytes: 100 * MB,
    types: {
      'video/mp4': 'mp4',
      'video/quicktime': 'mov',
      'video/webm': 'webm',
    },
  },
  audio: {
    prefix: 'audio',
    maxBytes: 10 * MB,
    types: {
      'audio/mp4': 'm4a',
      'audio/x-m4a': 'm4a',
      'audio/aac': 'aac',
      'audio/mpeg': 'mp3',
      'audio/webm': 'webm',
      'audio/ogg': 'ogg',
      'audio/wav': 'wav',
    },
  },
};

const THUMBNAIL_MAX_BYTES = 2 * MB;

// Long enough for a 100MB upload to *start* on a slow connection (S3/R2
// check expiry when the request begins, not when it finishes) - the client
// only asks for a URL after compression is done, so it uploads immediately.
const URL_TTL_SECONDS = 15 * 60;

export interface PresignedUpload {
  uploadUrl: string;
  publicUrl: string;
  /** Headers the client MUST send verbatim - they're part of the signature. */
  headers: Record<string, string>;
}

export interface UploadUrlResponse extends PresignedUpload {
  expiresIn: number;
  /**
   * Only for videos when the client sent a thumbnailSize: a URL for the
   * poster frame at the same key with a `.jpg` extension, so feed cards can
   * derive the thumbnail URL from the video URL alone (no extra DB column).
   */
  thumbnail?: PresignedUpload;
}

/**
 * Issues short-lived presigned PUT URLs for Cloudflare R2 (S3-compatible),
 * so the app uploads bytes straight to storage and our backend never
 * handles file data - same shape as the previous Cloudinary signed-upload
 * flow, just with zero egress fees and a 10GB free tier.
 *
 * Each URL is locked to one object key we choose, one Content-Type and one
 * exact Content-Length (all three are in the SigV4 signature), so it can't
 * be reused to upload something bigger, something else, or somewhere else.
 */
@Injectable()
export class R2StorageService {
  private readonly bucket?: string;
  private readonly publicBaseUrl?: string;
  private readonly s3?: S3Client;
  private readonly dailyBudgetBytes: number;

  // userId -> bytes presigned today (UTC). In-memory like the throttler's
  // own storage - resets on restart, which is acceptable for a soft abuse
  // ceiling on a single instance. Move to Redis/DB if we scale out.
  private budgetDay = '';
  private readonly bytesToday = new Map<string, number>();

  constructor(config: ConfigService) {
    const accountId = config.get<string>('R2_ACCOUNT_ID');
    const accessKeyId = config.get<string>('R2_ACCESS_KEY_ID');
    const secretAccessKey = config.get<string>('R2_SECRET_ACCESS_KEY');
    this.bucket = config.get<string>('R2_BUCKET');
    this.publicBaseUrl = config
      .get<string>('R2_PUBLIC_BASE_URL')
      ?.replace(/\/+$/, '');
    this.dailyBudgetBytes =
      Number(config.get<string>('MEDIA_DAILY_UPLOAD_MB') ?? 500) * MB;

    if (accountId && accessKeyId && secretAccessKey) {
      this.s3 = new S3Client({
        region: 'auto',
        endpoint: `https://${accountId}.r2.cloudflarestorage.com`,
        forcePathStyle: true,
        credentials: { accessKeyId, secretAccessKey },
        // SDK >=3.729 otherwise adds a precomputed x-amz-checksum-crc32
        // (of an empty body) to presigned PUT URLs, which makes every real
        // upload fail its checksum. Cloudflare's R2 docs call this out.
        requestChecksumCalculation: 'WHEN_REQUIRED',
        responseChecksumValidation: 'WHEN_REQUIRED',
      });
    }
  }

  get isConfigured(): boolean {
    return !!this.s3 && !!this.bucket && !!this.publicBaseUrl;
  }

  async createUploadUrl(
    userId: string,
    { kind, contentType, size, thumbnailSize, purpose }: UploadRequest,
  ): Promise<UploadUrlResponse> {
    if (!this.isConfigured) {
      throw new ServiceUnavailableException(
        'Uploads are not configured yet (R2_* env vars missing)',
      );
    }

    const rules = KIND_RULES[kind];
    const normalizedType = contentType.split(';')[0].trim().toLowerCase();
    const ext = rules.types[normalizedType];
    if (!ext) {
      throw new BadRequestException(`Unsupported ${kind} type: ${contentType}`);
    }
    if (size > rules.maxBytes) {
      throw new BadRequestException(
        `This ${kind} is too large (${(size / MB).toFixed(1)}MB, max ${rules.maxBytes / MB}MB)`,
      );
    }
    const thumbBytes = kind === 'video' ? (thumbnailSize ?? 0) : 0;
    if (thumbBytes > THUMBNAIL_MAX_BYTES) {
      throw new BadRequestException('Video thumbnail is too large');
    }

    this.reserveBudget(userId, size + thumbBytes);

    const prefix = purpose ? PURPOSE_PREFIX[purpose] : rules.prefix;
    const baseKey = `${prefix}/${userId}/${randomUUID()}`;
    const main = await this.presign(`${baseKey}.${ext}`, normalizedType, size);
    const thumbnail =
      thumbBytes > 0
        ? await this.presign(`${baseKey}.jpg`, 'image/jpeg', thumbBytes)
        : undefined;

    return {
      ...main,
      expiresIn: URL_TTL_SECONDS,
      ...(thumbnail && { thumbnail }),
    };
  }

  private async presign(
    key: string,
    contentType: string,
    size: number,
  ): Promise<PresignedUpload> {
    const uploadUrl = await getSignedUrl(
      this.s3!,
      new PutObjectCommand({
        Bucket: this.bucket,
        Key: key,
        ContentType: contentType,
        ContentLength: size,
      }),
      {
        expiresIn: URL_TTL_SECONDS,
        // content-length is signed by default; content-type is not unless
        // asked. Without this a client could PUT text/html onto our media
        // domain using a URL that was issued for a JPEG.
        signableHeaders: new Set(['content-type']),
      },
    );
    return {
      uploadUrl,
      publicUrl: `${this.publicBaseUrl}/${key}`,
      headers: { 'Content-Type': contentType },
    };
  }

  /**
   * Deletes the stored files behind these public URLs (and a video's .jpg
   * poster frame). URLs that aren't in our bucket - e.g. legacy Cloudinary
   * media - are skipped. Best effort: a storage hiccup must never fail the
   * user's delete, so errors are only logged.
   */
  async deleteByUrls(urls: Array<string | null | undefined>): Promise<void> {
    if (!this.isConfigured) return;
    const base = `${this.publicBaseUrl}/`;
    const keys = new Set<string>();
    for (const url of urls) {
      if (!url?.startsWith(base)) continue;
      const key = decodeURIComponent(url.slice(base.length).split('?')[0]);
      keys.add(key);
      if (/\.(mp4|mov|webm)$/i.test(key))
        keys.add(key.replace(/\.[^.]+$/, '.jpg'));
    }
    await this.deleteKeys([...keys]);
  }

  /**
   * Everything a user ever uploaded - for account deletion, so their photos,
   * videos and voice notes don't outlive the account (privacy policy +
   * DPDP erasure).
   */
  async deleteUserMedia(userId: string): Promise<void> {
    if (!this.isConfigured) return;
    const prefixes = [
      ...Object.values(KIND_RULES).map((r) => r.prefix),
      ...Object.values(PURPOSE_PREFIX),
    ];
    for (const prefix of prefixes) {
      let token: string | undefined;
      do {
        try {
          const page = await this.s3!.send(
            new ListObjectsV2Command({
              Bucket: this.bucket,
              Prefix: `${prefix}/${userId}/`,
              ContinuationToken: token,
            }),
          );
          await this.deleteKeys(
            (page.Contents ?? []).map((o) => o.Key!).filter(Boolean),
          );
          token = page.IsTruncated ? page.NextContinuationToken : undefined;
        } catch (error) {
          this.logger.warn(
            `Listing ${prefix}/${userId}/ for deletion failed: ${error}`,
          );
          token = undefined;
        }
      } while (token);
    }
  }

  private async deleteKeys(keys: string[]) {
    for (let i = 0; i < keys.length; i += 1000) {
      const batch = keys.slice(i, i + 1000);
      try {
        await this.s3!.send(
          new DeleteObjectsCommand({
            Bucket: this.bucket,
            Delete: { Objects: batch.map((Key) => ({ Key })), Quiet: true },
          }),
        );
      } catch (error) {
        this.logger.warn(
          `Deleting ${batch.length} stored file(s) failed: ${error}`,
        );
      }
    }
  }

  private readonly logger = new Logger(R2StorageService.name);

  private reserveBudget(userId: string, bytes: number) {
    const today = new Date().toISOString().slice(0, 10);
    if (today !== this.budgetDay) {
      this.budgetDay = today;
      this.bytesToday.clear();
    }
    const used = this.bytesToday.get(userId) ?? 0;
    if (used + bytes > this.dailyBudgetBytes) {
      throw new HttpException(
        "You've hit today's upload limit. Please try again tomorrow.",
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    this.bytesToday.set(userId, used + bytes);
  }
}
