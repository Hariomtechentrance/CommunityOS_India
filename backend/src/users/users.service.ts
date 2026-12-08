import {
  BadRequestException,
  ConflictException,
  Inject,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, type MessagePrivacy } from '@prisma/client';
import type { App } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { BlocksService } from '../blocks/blocks.service';
import { haversineKm } from '../common/geo';
import { FIREBASE_ADMIN } from '../auth/firebase-admin.provider';
import { GeocodingService } from '../geocoding/geocoding.service';
import { PrismaService } from '../prisma/prisma.service';
import { UpdateLocationDto } from './dto/update-location.dto';
import { sanitizeUser } from './sanitize-user';
import { PUBLIC_USER_SELECT } from '../common/user-select';
import {
  normalizeUsername,
  USERNAME_COOLDOWN_DAYS,
  usernameProblem,
  usernameSuggestions,
  type UsernameProblem,
} from './username';
import { R2StorageService } from '../media/r2-storage.service';

/** How far (km) from the saved location the phone must be, on top of being
 * in a different pincode, before the profile location auto-moves. */
const MOVE_THRESHOLD_KM = 2;

export interface FirebaseIdentity {
  uid: string;
  phone: string | null;
  /** Only when Google/Firebase reports it as verified. */
  email: string | null;
  name: string | null;
  picture: string | null;
}

@Injectable()
export class UsersService {
  private readonly logger = new Logger(UsersService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly geocoding: GeocodingService,
    private readonly blocks: BlocksService,
    @Inject(FIREBASE_ADMIN) private readonly firebaseApp: App | null,
    private readonly storage: R2StorageService,
  ) {}

  findByPhone(phone: string) {
    return this.prisma.user.findUnique({ where: { phone } });
  }

  findById(id: string) {
    return this.prisma.user.findUnique({ where: { id } });
  }

  /** Anyone's public-facing profile (post authors, followers/following lists,
   * search results) - deliberately excludes phone/email/location precision
   * beyond area, unlike `findById`/`findByPhone` used for the caller's own
   * account. */
  async getPublicProfile(id: string) {
    const user = await this.prisma.user.findUnique({
      where: { id },
      select: {
        id: true,
        name: true,
        username: true,
        avatarUrl: true,
        area: true,
        city: true,
        createdAt: true,
        headline: true,
        skills: true,
        availableFor: true,
        hideLikeCounts: true,
      },
    });
    if (!user) throw new NotFoundException('User not found');
    return user;
  }

  /** Find people by their shareable @username (exact or prefix) or display
   * name - the only way to look someone up without already knowing them
   * (phone numbers are never searchable/shared). */
  async searchUsers(query: string, excludeUserId?: string) {
    const q = query.trim().replace(/^@/, '');
    if (!q) return [];
    return this.prisma.user.findMany({
      where: {
        ...(excludeUserId ? { id: { not: excludeUserId } } : {}),
        OR: [
          { username: { startsWith: q, mode: 'insensitive' } },
          { name: { contains: q, mode: 'insensitive' } },
          { headline: { contains: q, mode: 'insensitive' } },
          { skills: { has: q } },
        ],
      },
      select: {
        id: true,
        name: true,
        username: true,
        avatarUrl: true,
        area: true,
        headline: true,
        skills: true,
      },
      take: 20,
    });
  }

  /**
   * Whether [raw] can be this user's username: allowed by the rules and not
   * taken by anyone else (their own current username counts as available).
   * When taken, offers a few free variations.
   */
  async checkUsername(userId: string, raw: string) {
    const username = normalizeUsername(raw);
    const problem = usernameProblem(username);
    if (problem) {
      return {
        username,
        available: false,
        reason: problem as UsernameProblem | 'taken',
        suggestions: [] as string[],
      };
    }
    const owner = await this.prisma.user.findFirst({
      where: { username: { equals: username, mode: 'insensitive' } },
      select: { id: true },
    });
    if (!owner || owner.id === userId) {
      return {
        username,
        available: true,
        reason: null,
        suggestions: [] as string[],
      };
    }
    return {
      username,
      available: false,
      reason: 'taken' as const,
      suggestions: await this.freeUsernames(usernameSuggestions(username)),
    };
  }

  private async freeUsernames(candidates: string[]): Promise<string[]> {
    if (candidates.length === 0) return [];
    const taken = await this.prisma.user.findMany({
      where: { username: { in: candidates } },
      select: { username: true },
    });
    const takenSet = new Set(taken.map((t) => t.username));
    return candidates.filter((c) => !takenSet.has(c)).slice(0, 3);
  }

  /**
   * Sets a username the user chose. The first change (away from the one the
   * app generated at sign-up) is always allowed; after that, once every
   * USERNAME_COOLDOWN_DAYS, so a name can't be flipped around to confuse or
   * impersonate people.
   */
  async changeUsername(userId: string, raw: string) {
    const check = await this.checkUsername(userId, raw);
    if (!check.available) {
      throw new BadRequestException({
        statusCode: 400,
        code: `username_${check.reason}`,
        message:
          check.reason === 'taken'
            ? 'That username is taken.'
            : 'That username is not allowed.',
        suggestions: check.suggestions,
      });
    }

    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { username: true, usernameChangedAt: true },
    });
    if (!user) throw new NotFoundException('User not found');
    if (user.username === check.username) {
      return sanitizeUser(
        await this.prisma.user.findUniqueOrThrow({ where: { id: userId } }),
      );
    }
    if (user.usernameChangedAt) {
      const nextAllowed = new Date(
        user.usernameChangedAt.getTime() +
          USERNAME_COOLDOWN_DAYS * 24 * 60 * 60 * 1000,
      );
      if (nextAllowed > new Date()) {
        throw new BadRequestException({
          statusCode: 400,
          code: 'username_cooldown',
          message: `You can change your username again on ${nextAllowed.toDateString()}.`,
          nextAllowedAt: nextAllowed.toISOString(),
        });
      }
    }

    try {
      const updated = await this.prisma.user.update({
        where: { id: userId },
        data: { username: check.username, usernameChangedAt: new Date() },
      });
      return sanitizeUser(updated);
    } catch (err) {
      // Someone took it between the check and the save.
      if (
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      ) {
        throw new ConflictException({
          statusCode: 409,
          code: 'username_taken',
          message: 'That username is taken.',
          suggestions: await this.freeUsernames(
            usernameSuggestions(check.username),
          ),
        });
      }
      throw err;
    }
  }

  /** Slugified-name + random suffix, retried on collision - e.g. "Hariom
   * Singh" -> "hariomsingh4821". Falls back to a plain "user" prefix when
   * there's no usable name yet (registration order: phone first, name
   * later via location onboarding). */
  private async generateUsername(name?: string | null): Promise<string> {
    const base =
      (name ?? '')
        .toLowerCase()
        .replace(/[^a-z0-9]/g, '')
        .slice(0, 20) || 'user';

    for (let attempt = 0; attempt < 10; attempt++) {
      const suffix = Math.floor(1000 + Math.random() * 9000);
      const candidate = `${base}${suffix}`;
      const existing = await this.prisma.user.findUnique({
        where: { username: candidate },
      });
      if (!existing) return candidate;
    }
    // Astronomically unlikely to ever reach this, but stay correct rather
    // than silently returning a possibly-colliding handle.
    return `${base}${Date.now()}`;
  }

  /**
   * Resolves the app account behind a verified Firebase login. The Firebase
   * uid is the identity (it's the same whether the person signed in with
   * Google, phone OTP, or both linked); phone is the fallback for accounts
   * created before uids were stored. Email is deliberately never used to
   * match - super admins log in by email+password, and a Google sign-in
   * must not be able to land in one of their accounts.
   *
   * Each login also backfills whatever it newly proves (uid, a phone the
   * user just linked, Google name/photo) without overwriting anything the
   * user already set.
   */
  async findOrCreateByFirebaseIdentity(identity: FirebaseIdentity) {
    const { uid, phone, email, name, picture } = identity;

    let user = await this.prisma.user.findUnique({
      where: { firebaseUid: uid },
    });
    if (!user && phone) user = await this.findByPhone(phone);

    if (!user) {
      try {
        return await this.prisma.user.create({
          data: {
            firebaseUid: uid,
            phone: phone && (await this.isPhoneFree(phone)) ? phone : null,
            email: email && (await this.isEmailFree(email)) ? email : null,
            name,
            avatarUrl: picture,
            username: await this.generateUsername(name),
          },
        });
      } catch (err) {
        // Double-tapped sign-in: the other request created it first.
        if (
          err instanceof Prisma.PrismaClientKnownRequestError &&
          err.code === 'P2002'
        ) {
          const existing = await this.prisma.user.findUnique({
            where: { firebaseUid: uid },
          });
          if (existing) return existing;
        }
        throw err;
      }
    }

    const backfill: Prisma.UserUpdateInput = {};
    if (!user.firebaseUid) backfill.firebaseUid = uid;
    if (!user.phone && phone && (await this.isPhoneFree(phone)))
      backfill.phone = phone;
    if (!user.email && email && (await this.isEmailFree(email)))
      backfill.email = email;
    if (!user.name && name) backfill.name = name;
    if (!user.avatarUrl && picture) backfill.avatarUrl = picture;
    if (Object.keys(backfill).length === 0) return user;
    return this.prisma.user.update({ where: { id: user.id }, data: backfill });
  }

  private async isPhoneFree(phone: string) {
    return !(await this.prisma.user.findUnique({
      where: { phone },
      select: { id: true },
    }));
  }

  private async isEmailFree(email: string) {
    return !(await this.prisma.user.findUnique({
      where: { email },
      select: { id: true },
    }));
  }

  markLoggedIn(userId: string) {
    return this.prisma.user.update({
      where: { id: userId },
      data: { lastLoginAt: new Date() },
    });
  }

  async updateLocation(userId: string, dto: UpdateLocationDto) {
    let area = dto.area;
    let lat = dto.lat;
    let lng = dto.lng;

    if (lat !== undefined && lng !== undefined && !area) {
      area = (await this.geocoding.reverseGeocode(lat, lng)) ?? undefined;
    } else if (area && (lat === undefined || lng === undefined)) {
      // A bare locality/landmark name (e.g. "Kade Pathar Chowk") is often too
      // hyperlocal for Google to resolve on its own - city/state/pincode give
      // it the context it needs to disambiguate.
      const fullAddress = [area, dto.city, dto.state, dto.pincode, 'India']
        .filter(Boolean)
        .join(', ');
      const point = await this.geocoding.geocode(fullAddress);
      if (point) {
        lat = point.lat;
        lng = point.lng;
      }
    }

    return this.prisma.user.update({
      where: { id: userId },
      data: {
        ...(dto.name !== undefined ? { name: dto.name } : {}),
        ...(dto.addressLine !== undefined
          ? { addressLine: dto.addressLine }
          : {}),
        ...(dto.city !== undefined ? { city: dto.city } : {}),
        ...(dto.state !== undefined ? { state: dto.state } : {}),
        ...(dto.pincode !== undefined ? { pincode: dto.pincode } : {}),
        ...(area !== undefined ? { area } : {}),
        ...(lat !== undefined ? { latitude: lat } : {}),
        ...(lng !== undefined ? { longitude: lng } : {}),
      },
    });
  }

  /** `area` is all older app versions read; newer ones also prefill
   * city/state/pincode so onboarding needs no typing at all. */
  async detectArea(lat: number, lng: number) {
    return this.geocoding.reverseGeocodeDetailed(lat, lng);
  }

  /** Records that this user's device was physically at (lat, lng) right now,
   * for the travel feed (see LocationVisit in schema.prisma) - upserts on
   * (userId, pincode) so revisiting the same city just refreshes lastSeenAt
   * rather than piling up duplicate rows. Silently no-ops if reverse
   * geocoding can't resolve a pincode, same best-effort spirit as push
   * registration - this must never fail the caller's app-open flow. */
  async recordLocationVisit(userId: string, lat: number, lng: number) {
    const place = await this.geocoding.reverseGeocodeDetailed(lat, lng);
    return this.upsertVisit(userId, lat, lng, place);
  }

  private upsertVisit(
    userId: string,
    lat: number,
    lng: number,
    {
      pincode,
      area,
      city,
    }: { pincode: string | null; area: string | null; city: string | null },
  ) {
    if (!pincode) return null;
    return this.prisma.locationVisit.upsert({
      where: { userId_pincode: { userId, pincode } },
      update: {
        lastSeenAt: new Date(),
        area,
        city,
        latitude: lat,
        longitude: lng,
      },
      create: { userId, pincode, area, city, latitude: lat, longitude: lng },
    });
  }

  /**
   * Sent by the app on every launch when the phone's location is on: the
   * user's location follows them automatically instead of making them edit
   * it by hand after moving or travelling.
   *
   * Always records a LocationVisit (the travel feed). Then, if the device
   * is now in a different pincode AND more than MOVE_THRESHOLD_KM from the
   * saved point, moves the profile's area/city/state/pincode/coordinates
   * there. Both conditions together keep GPS jitter at a pincode border
   * from flip-flopping the profile. The previous locality isn't lost: its
   * LocationVisit row keeps its posts in the feed for the visit window.
   * Users who haven't finished onboarding are left alone - onboarding sets
   * their first location (prefilled from this same lookup).
   */
  async syncCurrentLocation(userId: string, lat: number, lng: number) {
    const [place, user] = await Promise.all([
      this.geocoding.reverseGeocodeDetailed(lat, lng),
      this.prisma.user.findUnique({ where: { id: userId } }),
    ]);
    await this.upsertVisit(userId, lat, lng, place);

    if (!user?.area || !place.pincode || !place.area)
      return { moved: false, user: null };

    const samePincode = user.pincode === place.pincode;
    const nearSavedPoint =
      user.latitude != null &&
      user.longitude != null &&
      haversineKm(user.latitude, user.longitude, lat, lng) <= MOVE_THRESHOLD_KM;
    if (samePincode || nearSavedPoint) return { moved: false, user: null };

    const updated = await this.prisma.user.update({
      where: { id: userId },
      data: {
        area: place.area,
        pincode: place.pincode,
        ...(place.city ? { city: place.city } : {}),
        ...(place.state ? { state: place.state } : {}),
        latitude: lat,
        longitude: lng,
      },
    });
    return { moved: true, user: sanitizeUser(updated) };
  }

  async listNeighbours(area: string, excludeUserId?: string) {
    const blockedIds = excludeUserId
      ? await this.blocks.blockedUserIds(excludeUserId)
      : [];
    return this.prisma.user.findMany({
      where: {
        area: { equals: area, mode: 'insensitive' },
        ...(excludeUserId
          ? { id: { notIn: [excludeUserId, ...blockedIds] } }
          : {}),
      },
      select: { ...PUBLIC_USER_SELECT, createdAt: true },
      orderBy: { createdAt: 'desc' },
    });
  }

  updateNotificationSettings(
    userId: string,
    data: {
      activityNotificationsEnabled?: boolean;
      hideLikeCounts?: boolean;
      allowMessagesFrom?: MessagePrivacy;
    },
  ) {
    return this.prisma.user.update({ where: { id: userId }, data });
  }

  updateProfessionalProfile(
    userId: string,
    data: { headline?: string; skills?: string[]; availableFor?: string[] },
  ) {
    return this.prisma.user.update({ where: { id: userId }, data });
  }

  updateFcmToken(userId: string, token: string) {
    return this.prisma.user.update({
      where: { id: userId },
      data: { fcmToken: token },
    });
  }

  updateAvatar(userId: string, avatarUrl: string) {
    return this.prisma.user.update({
      where: { id: userId },
      data: { avatarUrl },
    });
  }

  /** Self-service account deletion - required by Play Store policy for any
   * app that allows account creation. Removes the Firebase Auth identity
   * too (Google and/or phone) (best-effort - a lookup/delete failure there shouldn't
   * block the user from deleting their own app data), then deletes the
   * Prisma User row, which cascades to every owned relation across the
   * schema (posts, messages, wallet, memberships, etc. all have
   * onDelete: Cascade back to User). */
  async deleteOwnAccount(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) throw new NotFoundException('User not found');

    if (this.firebaseApp) {
      try {
        const firebaseUid =
          user.firebaseUid ??
          (user.phone
            ? (await getAuth(this.firebaseApp).getUserByPhoneNumber(user.phone))
                .uid
            : null);
        if (firebaseUid)
          await getAuth(this.firebaseApp).deleteUser(firebaseUid);
      } catch (err) {
        this.logger.warn(
          `Firebase account cleanup failed for user ${userId}: ${err}`,
        );
      }
    }

    await this.prisma.user.delete({ where: { id: userId } });
    // Photos, videos and voice notes must not outlive the account.
    await this.storage.deleteUserMedia(userId);
    return { success: true };
  }
}
