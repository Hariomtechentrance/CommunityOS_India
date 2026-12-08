/* eslint-disable @typescript-eslint/no-unsafe-member-access -- inspecting jest mocks */
// Regression tests for the security fixes - each describes the attack it
// guards against, so a later change that reopens one fails loudly here.
import {
  HttpException,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { isMediaUrl } from './common/validators/is-media-url';
import * as userSelect from './common/user-select';
import { PUBLIC_USER_SELECT } from './common/user-select';
import { flagEnabled } from './common/environment';
import { CallsGateway } from './calls/calls.gateway';
import { JwtStrategy } from './auth/jwt.strategy';
import { AuthController } from './auth/auth.controller';
import { AreaService } from './area/area.service';
import { WalletService } from './wallet/wallet.service';

jest.mock('firebase-admin/auth', () => ({ getAuth: jest.fn() }));
jest.mock('firebase-admin/messaging', () => ({ getMessaging: jest.fn() }));

const SENSITIVE = [
  'phone',
  'email',
  'fcmToken',
  'passwordHash',
  'latitude',
  'longitude',
  'firebaseUid',
  'tokenVersion',
  'isSuperAdmin',
];

describe('user data sent to other users', () => {
  it('public fields never include private data', () => {
    for (const field of SENSITIVE)
      expect(PUBLIC_USER_SELECT).not.toHaveProperty(field);
  });
  it('no exported user select shares the phone number', () => {
    // Society posts, listings, complaints, join requests and job applications
    // used to include the author's phone. Contact now goes through in-app
    // chat/calls, so no select handed to other users may carry it.
    for (const select of Object.values(userSelect)) {
      expect(select).not.toHaveProperty('phone');
    }
  });
});

describe('media URLs must point at our own storage', () => {
  const env = { ...process.env };
  beforeAll(() => {
    process.env.R2_PUBLIC_BASE_URL = 'https://pub-abc.r2.dev';
  });
  afterAll(() => {
    process.env = env;
  });

  it.each([
    'https://pub-abc.r2.dev/videos/u1/a.mp4',
    'https://res.cloudinary.com/dhgiecip6/image/upload/v1/x.jpg',
  ])('accepts %s', (url) => expect(isMediaUrl(url)).toBe(true));

  it.each([
    [
      'tracking pixel on an attacker server',
      'https://evil.example.com/pixel.png',
    ],
    ['plain http', 'http://pub-abc.r2.dev/videos/u1/a.mp4'],
    [
      "someone else's Cloudinary account",
      'https://res.cloudinary.com/other/image/upload/x.jpg',
    ],
    ['look-alike host', 'https://pub-abc.r2.dev.evil.com/x.jpg'],
    ['credentials in the URL', 'https://user:pw@pub-abc.r2.dev/x.jpg'],
    ['script URL', 'javascript:alert(1)'],
    ['not a string', 42],
  ])('rejects %s', (_why, url) => expect(isMediaUrl(url)).toBe(false));
});

describe('developer-only endpoints are off in production', () => {
  const env = { ...process.env };
  afterEach(() => {
    process.env = env;
  });
  it('demo login / API docs are off on Render unless explicitly enabled', () => {
    process.env = { ...env, RENDER: 'true' };
    delete process.env.ENABLE_DEMO_LOGIN;
    expect(flagEnabled('ENABLE_DEMO_LOGIN')).toBe(false);
    process.env.ENABLE_DEMO_LOGIN = 'true';
    expect(flagEnabled('ENABLE_DEMO_LOGIN')).toBe(true);
  });
  it('stay on for local development', () => {
    process.env = { ...env };
    delete process.env.RENDER;
    delete process.env.ENABLE_DEMO_LOGIN;
    process.env.NODE_ENV = 'development';
    expect(flagEnabled('ENABLE_DEMO_LOGIN')).toBe(true);
  });
});

describe('login tokens after "log out of all devices"', () => {
  const strategy = (tokenVersion: number) =>
    new JwtStrategy(
      { get: () => 'x'.repeat(40) } as never,
      {
        user: {
          findUnique: jest
            .fn()
            .mockResolvedValue({ isSuspended: false, tokenVersion }),
        },
      } as never,
    );

  it('accepts a token of the current version', async () => {
    await expect(
      strategy(2).validate({ sub: 'u1', phone: null, tv: 2 }),
    ).resolves.toEqual({ userId: 'u1', phone: null });
  });
  it('rejects a token issued before the last logout-everywhere', async () => {
    await expect(
      strategy(3).validate({ sub: 'u1', phone: null, tv: 2 }),
    ).rejects.toBeInstanceOf(UnauthorizedException);
  });
  it('treats tokens from before versioning as version 0', async () => {
    await expect(
      strategy(0).validate({ sub: 'u1', phone: null }),
    ).resolves.toBeDefined();
  });
});

describe('calls', () => {
  function setup({ blocked = false } = {}) {
    const emitted: { to: string; event: string; payload: any }[] = [];
    const prisma = {
      user: {
        findUnique: jest.fn(({ where }: { where: { id: string } }) =>
          Promise.resolve({
            name: where.id === 'alice' ? 'Alice' : 'Bob',
            username: null,
            isSuspended: false,
            fcmToken: null,
          }),
        ),
      },
    };
    const blocks = { isBlockedEitherWay: jest.fn().mockResolvedValue(blocked) };
    const gw = new CallsGateway(
      prisma as never,
      {} as never,
      blocks as never,
      null,
    );
    gw.server = {
      to: (to: string) => ({
        emit: (event: string, payload: unknown) =>
          emitted.push({ to, event, payload }),
      }),
    } as never;
    const sock = (id: string, user: string) => {
      const client = { id, emit: jest.fn() };
      (gw as any).profileToSocket.set(user, id);
      (gw as any).socketToProfile.set(id, user);
      return client;
    };
    return {
      gw,
      emitted,
      alice: sock('s-alice', 'alice'),
      bob: sock('s-bob', 'bob'),
      mallory: sock('s-mal', 'mallory'),
    };
  }

  it("shows the caller's real name, ignoring a spoofed one", async () => {
    const { gw, emitted, alice } = setup();
    await gw.handleInvite(
      { toProfileId: 'bob', fromName: 'SBI Bank Support' } as never,
      alice as never,
    );
    expect(emitted).toContainEqual({
      to: 's-bob',
      event: 'call:incoming',
      payload: { fromProfileId: 'alice', fromName: 'Alice' },
    });
  });

  it('a blocked caller cannot ring - and just sees "declined"', async () => {
    const { gw, emitted, alice } = setup({ blocked: true });
    await gw.handleInvite({ toProfileId: 'bob' }, alice as never);
    expect(emitted).toHaveLength(0);
    expect(alice.emit).toHaveBeenCalledWith('call:rejected', {
      fromProfileId: 'bob',
    });
  });

  it("an outsider can't hang up or inject into someone else's call", async () => {
    const { gw, emitted, alice, mallory } = setup();
    await gw.handleInvite({ toProfileId: 'bob' }, alice as never);
    emitted.length = 0;
    gw.handleHangup({ toProfileId: 'bob' }, mallory as never);
    gw.handleOffer({ toProfileId: 'bob', offer: 'x' }, mallory as never);
    expect(emitted).toHaveLength(0);
    gw.handleOffer({ toProfileId: 'bob', offer: 'sdp' }, alice as never);
    expect(emitted).toContainEqual({
      to: 's-bob',
      event: 'call:offer',
      payload: { fromProfileId: 'alice', offer: 'sdp' },
    });
  });

  it('limits how fast one account can ring people', async () => {
    const { gw, emitted, alice } = setup();
    for (let i = 0; i < 15; i++)
      await gw.handleInvite({ toProfileId: 'bob' }, alice as never);
    expect(emitted.filter((e) => e.event === 'call:incoming')).toHaveLength(10);
  });
});

describe('payment webhooks', () => {
  it('a duplicate delivery does not credit coins twice', async () => {
    let credited = 0;
    let paid = false;
    const tx = {
      coinPurchase: {
        updateMany: jest.fn(() => {
          const count = paid ? 0 : 1;
          paid = true;
          return Promise.resolve({ count });
        }),
      },
      coinTransaction: { create: jest.fn() },
      wallet: { update: jest.fn(() => (credited++, Promise.resolve())) },
    };
    const prisma = {
      coinPurchase: {
        findUnique: jest.fn().mockResolvedValue({
          id: 'p1',
          status: 'pending',
          walletId: 'w1',
          coinsAmount: 100,
        }),
      },
      $transaction: (fn: (t: typeof tx) => Promise<unknown>) => fn(tx),
    };
    const svc = new WalletService(
      prisma as never,
      { verifyWebhookSignature: () => true } as never,
      {} as never,
    );
    const body = Buffer.from(
      JSON.stringify({
        event: 'payment_link.paid',
        payload: {
          payment_link: { entity: { id: 'link1' } },
          payment: { entity: { id: 'pay1' } },
        },
      }),
    );
    await Promise.all([
      svc.handleWebhook(body, 'sig'),
      svc.handleWebhook(body, 'sig'),
    ]);
    expect(credited).toBe(1);
  });
});

describe('emergency SOS', () => {
  it('caps how many alerts one account can send', async () => {
    const prisma = {
      areaPost: { count: jest.fn().mockResolvedValue(2) },
      user: { findUnique: jest.fn() },
    };
    const unused = {} as never;
    const svc = new AreaService(
      prisma as never,
      unused,
      unused,
      unused,
      unused,
      unused,
      unused,
      unused,
      unused,
    );
    const err = await svc
      .createAreaPost('u1', {
        kind: 'EMERGENCY_SOS',
        area: 'x',
        title: 'Help',
        description: 'd',
      } as never)
      .catch((e: unknown) => e);
    expect(err).toBeInstanceOf(HttpException);
    expect((err as HttpException).getStatus()).toBe(429);
    expect(prisma.user.findUnique).not.toHaveBeenCalled();
  });
});

describe('demo endpoints', () => {
  it('404 in production', () => {
    const env = { ...process.env };
    process.env = { ...env, RENDER: 'true' };
    delete process.env.ENABLE_DEMO_LOGIN;
    const ctrl = new AuthController({
      loginAsDemo: jest.fn(),
      listDemoUsers: jest.fn(),
      demoLoginAs: jest.fn(),
    } as never);
    expect(() => ctrl.demo()).toThrow(NotFoundException);
    expect(() => ctrl.demoUsers()).toThrow(NotFoundException);
    expect(() => ctrl.demoLogin('u1')).toThrow(NotFoundException);
    process.env = env;
  });
});
