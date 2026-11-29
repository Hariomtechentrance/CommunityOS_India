import { ConfigService } from '@nestjs/config';
import { R2StorageService } from './r2-storage.service';

const baseEnv: Record<string, string> = {
  R2_ACCOUNT_ID: 'acct123',
  R2_ACCESS_KEY_ID: 'AKIDEXAMPLE',
  R2_SECRET_ACCESS_KEY: 'secret',
  R2_BUCKET: 'niikat-media',
  R2_PUBLIC_BASE_URL: 'https://media.example.com/',
};

const make = (env: Record<string, string> = baseEnv) =>
  new R2StorageService({
    get: (k: string) => env[k],
  } as unknown as ConfigService);

describe('R2StorageService', () => {
  it('refuses when R2 env vars are missing', async () => {
    const svc = make({});
    expect(svc.isConfigured).toBe(false);
    await expect(
      svc.createUploadUrl('u1', {
        kind: 'image',
        contentType: 'image/jpeg',
        size: 1000,
      }),
    ).rejects.toThrow(/not configured/);
  });

  it('signs content-type and content-length, with no checksum params', async () => {
    const res = await make().createUploadUrl('u1', {
      kind: 'image',
      contentType: 'image/jpeg',
      size: 1234,
    });
    const url = new URL(res.uploadUrl);
    expect(url.host).toBe('acct123.r2.cloudflarestorage.com');
    expect(url.pathname).toMatch(
      /^\/niikat-media\/images\/u1\/[0-9a-f-]{36}\.jpg$/,
    );
    expect(url.searchParams.get('X-Amz-SignedHeaders')).toBe(
      'content-length;content-type;host',
    );
    expect(url.searchParams.get('X-Amz-Expires')).toBe('900');
    expect(
      [...url.searchParams.keys()].some((k) => k.startsWith('x-amz-checksum')),
    ).toBe(false);
    expect(res.headers).toEqual({ 'Content-Type': 'image/jpeg' });
    expect(res.publicUrl).toBe(
      `https://media.example.com${url.pathname.replace('/niikat-media', '')}`,
    );
  });

  it('derives the extension from the content type, not the client', async () => {
    const res = await make().createUploadUrl('u1', {
      kind: 'video',
      contentType: 'Video/MP4; codecs=avc1',
      size: 5000,
    });
    expect(res.publicUrl).toMatch(/\/videos\/u1\/[0-9a-f-]{36}\.mp4$/);
    expect(res.headers['Content-Type']).toBe('video/mp4');
  });

  it('rejects types outside the allowlist for that kind', async () => {
    const svc = make();
    await expect(
      svc.createUploadUrl('u1', {
        kind: 'image',
        contentType: 'text/html',
        size: 10,
      }),
    ).rejects.toThrow(/Unsupported/);
    await expect(
      svc.createUploadUrl('u1', {
        kind: 'image',
        contentType: 'video/mp4',
        size: 10,
      }),
    ).rejects.toThrow(/Unsupported/);
  });

  it('enforces per-kind size caps', async () => {
    await expect(
      make().createUploadUrl('u1', {
        kind: 'video',
        contentType: 'video/mp4',
        size: 101 * 1024 * 1024,
      }),
    ).rejects.toThrow(/too large/);
  });

  it('issues a sibling .jpg thumbnail URL for videos', async () => {
    const res = await make().createUploadUrl('u1', {
      kind: 'video',
      contentType: 'video/mp4',
      size: 5000,
      thumbnailSize: 800,
    });
    expect(res.thumbnail).toBeDefined();
    expect(res.thumbnail!.publicUrl).toBe(
      res.publicUrl.replace(/\.mp4$/, '.jpg'),
    );
    expect(res.thumbnail!.headers).toEqual({ 'Content-Type': 'image/jpeg' });
  });

  it('ignores thumbnailSize for non-video kinds', async () => {
    const res = await make().createUploadUrl('u1', {
      kind: 'image',
      contentType: 'image/jpeg',
      size: 5000,
      thumbnailSize: 800,
    });
    expect(res.thumbnail).toBeUndefined();
  });

  it('enforces the per-user daily byte budget', async () => {
    const svc = make({ ...baseEnv, MEDIA_DAILY_UPLOAD_MB: '1' });
    await svc.createUploadUrl('u1', {
      kind: 'image',
      contentType: 'image/jpeg',
      size: 700 * 1024,
    });
    await expect(
      svc.createUploadUrl('u1', {
        kind: 'image',
        contentType: 'image/jpeg',
        size: 400 * 1024,
      }),
    ).rejects.toThrow(/upload limit/);
    // Another user is unaffected.
    await expect(
      svc.createUploadUrl('u2', {
        kind: 'image',
        contentType: 'image/jpeg',
        size: 400 * 1024,
      }),
    ).resolves.toBeDefined();
  });

  it('puts story media under the auto-expiring stories/ prefix', async () => {
    const svc = make();
    const story = await svc.createUploadUrl('u1', {
      kind: 'video',
      contentType: 'video/mp4',
      size: 5000,
      thumbnailSize: 800,
      purpose: 'story',
    });
    expect(story.publicUrl).toMatch(/\/stories\/u1\/[0-9a-f-]{36}\.mp4$/);
    expect(story.thumbnail!.publicUrl).toMatch(
      /\/stories\/u1\/[0-9a-f-]{36}\.jpg$/,
    );

    const post = await svc.createUploadUrl('u1', {
      kind: 'image',
      contentType: 'image/webp',
      size: 5000,
    });
    expect(post.publicUrl).toMatch(/\/images\/u1\/[0-9a-f-]{36}\.webp$/);
  });
});
