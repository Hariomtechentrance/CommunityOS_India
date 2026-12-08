import {
  ForbiddenException,
  Inject,
  Injectable,
  NotFoundException,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import {
  ListingCategory,
  MembershipRole,
  MembershipStatus,
  PostType,
} from '@prisma/client';
import type { App } from 'firebase-admin/app';
import { getAuth, type DecodedIdToken } from 'firebase-admin/auth';
import { PrismaService } from '../prisma/prisma.service';
import { sanitizeUser } from '../users/sanitize-user';
import { UsersService } from '../users/users.service';
import { FIREBASE_ADMIN } from './firebase-admin.provider';

const DEMO_SOCIETY_NAME = 'Demo Society (Preview)';

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly users: UsersService,
    private readonly jwt: JwtService,
    @Inject(FIREBASE_ADMIN) private readonly firebaseApp: App | null,
  ) {}

  async verifyFirebaseToken(idToken: string) {
    if (!this.firebaseApp) {
      throw new ServiceUnavailableException(
        'Firebase Admin is not configured yet (set FIREBASE_* env vars)',
      );
    }

    let decoded: DecodedIdToken;
    try {
      // checkRevoked: after "log out of all devices" the old Firebase session
      // must not be able to sign straight back in.
      decoded = await getAuth(this.firebaseApp).verifyIdToken(idToken, true);
    } catch {
      throw new UnauthorizedException('Invalid Firebase token');
    }

    // Google sign-in is the primary login and needs no phone number; phone
    // OTP still works on its own, and a phone can be linked later.
    const phone = decoded.phone_number ?? null;
    const email =
      decoded.email && decoded.email_verified ? decoded.email : null;
    if (!phone && !email) {
      throw new UnauthorizedException('Sign in with Google or a phone number');
    }

    const user = await this.users.findOrCreateByFirebaseIdentity({
      uid: decoded.uid,
      phone,
      email,
      name: typeof decoded.name === 'string' ? decoded.name : null,
      picture: decoded.picture ?? null,
    });
    if (user.isSuspended) {
      throw new ForbiddenException('This account has been suspended');
    }

    // Fire-and-forget: a login timestamp is bookkeeping, not something the
    // client needs to wait on - every login was previously paying for a
    // full extra DB round-trip here before the token could even be issued.
    this.users.markLoggedIn(user.id).catch(() => {});
    const accessToken = await this.issueToken(user);

    return {
      accessToken,
      user: sanitizeUser({ ...user, lastLoginAt: new Date() }),
    };
  }

  /**
   * Sliding session: the app swaps its token for a fresh one on every
   * launch, so anyone who opens the app at least once per token lifetime
   * (JWT_EXPIRES_IN, 30 days) never sees the login screen again. The JWT
   * guard has already re-checked the account exists and isn't suspended.
   */
  async refreshToken(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user || user.isSuspended) {
      throw new UnauthorizedException('Account not found or suspended');
    }
    return { accessToken: await this.issueToken(user) };
  }

  private issueToken(user: {
    id: string;
    phone: string | null;
    tokenVersion: number;
  }) {
    return this.jwt.signAsync({
      sub: user.id,
      phone: user.phone,
      tv: user.tokenVersion,
    });
  }

  /**
   * "Log out of all devices" - e.g. after losing a phone. Every login token
   * issued so far stops working at once (see JwtStrategy), and the Firebase
   * sessions on those devices are revoked too, so the app can't silently
   * sign itself back in with them.
   */
  async logoutEverywhere(userId: string) {
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: { tokenVersion: { increment: 1 } },
      select: { firebaseUid: true, phone: true },
    });
    // Stop encrypting chats to phones that are now signed out. Each phone
    // re-registers its key when it signs in again.
    await this.prisma.deviceKey.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    if (this.firebaseApp) {
      try {
        const auth = getAuth(this.firebaseApp);
        const uid =
          user.firebaseUid ??
          (user.phone
            ? (await auth.getUserByPhoneNumber(user.phone)).uid
            : null);
        if (uid) await auth.revokeRefreshTokens(uid);
      } catch {
        // Best effort - the app tokens above are already invalid either way.
      }
    }
    return { success: true };
  }

  /**
   * Issues a fresh anonymous demo identity (unique per call, so concurrent
   * visitors don't collide) as Committee Admin of one shared, pre-seeded
   * "Demo Society" - lets every screen/feature be explored end-to-end with
   * real data, with no login/Firebase setup required.
   */
  async loginAsDemo() {
    const society = await this.findOrCreateDemoSociety();

    const demoUser = await this.prisma.user.create({
      data: {
        phone: `+91-demo-${Date.now()}-${Math.floor(Math.random() * 10000)}`,
        name: 'Demo User',
        addressLine: society.addressLine,
        city: society.city,
        state: society.state,
        pincode: society.pincode,
        area: `${society.city} ${society.name}`,
        latitude: 12.9698,
        longitude: 77.75,
      },
    });
    const membership = await this.prisma.membership.create({
      data: {
        userId: demoUser.id,
        societyId: society.id,
        role: MembershipRole.COMMITTEE_ADMIN,
        status: MembershipStatus.APPROVED,
      },
    });

    const accessToken = await this.jwt.signAsync({
      sub: demoUser.id,
      phone: demoUser.phone,
    });
    return { accessToken, user: sanitizeUser(demoUser), society, membership };
  }

  /**
   * Lists demo/seeded identities that already have a location profile, so
   * they can be switched into directly for testing - without needing a fresh
   * "+91-demo-..." identity or a real OTP each time.
   */
  listDemoUsers() {
    return this.prisma.user.findMany({
      where: {
        phone: { startsWith: '+91-demo-' },
        NOT: { name: 'Demo Seed Author' },
      },
      select: {
        id: true,
        name: true,
        area: true,
        pincode: true,
        city: true,
        createdAt: true,
      },
      orderBy: { createdAt: 'desc' },
      take: 60,
    });
  }

  /** Mints a fresh token for an existing demo identity - same permissive,
   * no-real-auth-required pattern as `loginAsDemo`, just for a known user
   * instead of a brand new one. Restricted to `+91-demo-*` phones only -
   * this is an unauthenticated endpoint, so without that check it would let
   * anyone mint a valid token for *any* real user by ID (account takeover). */
  async demoLoginAs(userId: string) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user || !user.phone?.startsWith('+91-demo-')) {
      throw new NotFoundException('User not found');
    }
    const accessToken = await this.jwt.signAsync({
      sub: user.id,
      phone: user.phone,
    });
    return { accessToken, user: sanitizeUser(user) };
  }

  private async findOrCreateDemoSociety() {
    const existing = await this.prisma.society.findFirst({
      where: { name: DEMO_SOCIETY_NAME },
    });
    if (existing) return existing;

    const society = await this.prisma.society.create({
      data: {
        name: DEMO_SOCIETY_NAME,
        addressLine: 'Whitefield Main Road',
        city: 'Bengaluru',
        state: 'Karnataka',
        pincode: '560066',
      },
    });

    const seedAuthor = await this.prisma.user.create({
      data: { phone: `+91-demo-seed-${Date.now()}`, name: 'Demo Seed Author' },
    });
    await this.prisma.membership.create({
      data: {
        userId: seedAuthor.id,
        societyId: society.id,
        role: MembershipRole.COMMITTEE_ADMIN,
        status: MembershipStatus.APPROVED,
      },
    });

    await this.seedDemoContent(society.id, seedAuthor.id);
    return society;
  }

  private async seedDemoContent(societyId: string, authorId: string) {
    await this.prisma.notice.createMany({
      data: [
        {
          societyId,
          authorId,
          title: 'Water supply maintenance on Sunday',
          body: 'Water will be shut off from 10am-2pm for tank cleaning.',
          pinned: true,
        },
        {
          societyId,
          authorId,
          title: 'Diwali celebration this weekend',
          body: 'Join us at the clubhouse for the annual Diwali get-together.',
          pinned: false,
        },
      ],
    });

    await this.prisma.complaint.create({
      data: {
        societyId,
        raisedById: authorId,
        category: 'Plumbing',
        description: 'Leaking pipe under kitchen sink in common area.',
      },
    });

    await this.prisma.post.createMany({
      data: [
        {
          societyId,
          authorId,
          type: PostType.GENERAL,
          title: 'Welcome to the community!',
          body: 'This is a sample post to show how the Community feed works.',
        },
        {
          societyId,
          authorId,
          type: PostType.QUESTION,
          title: 'Any recommendations for a good electrician?',
          body: 'Looking for someone reliable nearby.',
        },
        {
          societyId,
          authorId,
          type: PostType.RECOMMENDATION,
          title: 'Great local bakery',
          body: 'Fresh bread every morning, highly recommend!',
        },
        {
          societyId,
          authorId,
          type: PostType.LOST_FOUND,
          title: 'Found a set of keys near Tower B',
          body: "Has a red keychain. Contact if it's yours.",
        },
      ],
    });

    await this.prisma.poll.create({
      data: {
        societyId,
        authorId,
        question: 'Any cricket this Sunday?',
        options: {
          create: [
            { label: 'Yes, 7am' },
            { label: 'Yes, 5pm' },
            { label: 'No' },
          ],
        },
      },
    });

    await this.prisma.event.create({
      data: {
        societyId,
        authorId,
        title: 'Sunday Morning Cricket',
        description: 'Friendly match, all skill levels welcome.',
        location: 'Society clubhouse ground',
        startAt: new Date(Date.now() + 3 * 24 * 60 * 60 * 1000),
      },
    });

    await this.prisma.listing.create({
      data: {
        societyId,
        sellerId: authorId,
        category: ListingCategory.ITEM_SALE,
        title: 'Study table, barely used',
        description: 'Wooden study table, 3ft x 2ft, no scratches.',
        price: 1500,
        imageUrls: [],
      },
    });
  }
}
