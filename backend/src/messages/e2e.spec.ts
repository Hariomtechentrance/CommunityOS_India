// End-to-end encrypted chat: what the server must refuse. It can't read
// messages, but it decides who a message is addressed to and which phones
// get a key for it - each test names the trick it blocks.
import {
  BadRequestException,
  ConflictException,
  HttpException,
} from '@nestjs/common';
import { MessagesService } from './messages.service';
import { DeviceKeysService } from './device-keys.service';
import { E2E_VERSION, parseEnvelope } from './e2e';

const b64 = (bytes: number) => Buffer.alloc(bytes, 7).toString('base64');
const dev = (name: string) => `${name}-device-0000000000`;
const wrapped = () => ({ n: b64(12), k: b64(48) });

interface StoredMessage {
  body: string;
  e2e?: { sd: string };
}

function envelope(sd: string, devices: string[]) {
  return {
    v: E2E_VERSION,
    sd,
    n: b64(12),
    c: b64(40),
    k: Object.fromEntries(devices.map((d) => [d, wrapped()])),
  };
}

describe('encrypted envelope format', () => {
  it('accepts a well-formed envelope and drops unknown fields', () => {
    const parsed = parseEnvelope({
      ...envelope(dev('a'), [dev('b')]),
      extra: 'x',
    });
    expect(parsed).not.toHaveProperty('extra');
    expect(Object.keys(parsed.k)).toEqual([dev('b')]);
  });

  it.each([
    ['wrong version', { v: 2 }],
    ['short nonce', { n: b64(8) }],
    ['empty ciphertext', { c: '' }],
    ['huge ciphertext', { c: b64(20_000) }],
    ['bad device id', { sd: 'x' }],
    ['no keys', { k: {} }],
    [
      'wrapped key of the wrong size',
      { k: { [dev('b')]: { n: b64(12), k: b64(32) } } },
    ],
    ['not base64', { n: '!!!!!!!!!!!!!!!!' }],
  ])('rejects %s', (_name, patch) => {
    expect(() =>
      parseEnvelope({ ...envelope(dev('a'), [dev('b')]), ...patch }),
    ).toThrow(BadRequestException);
  });
});

describe('sending encrypted messages', () => {
  function setup(devices: Record<string, string[]>) {
    const prisma = {
      user: {
        findUnique: jest
          .fn()
          .mockResolvedValue({ allowMessagesFrom: 'EVERYONE' }),
      },
      message: {
        findFirst: jest.fn().mockResolvedValue(null),
        create: jest.fn(({ data }: { data: StoredMessage }) =>
          Promise.resolve({ id: 'm1', ...data }),
        ),
      },
    };
    const blocks = { isBlockedEitherWay: jest.fn().mockResolvedValue(false) };
    const deviceKeys = {
      activeDevices: jest.fn((userId: string) =>
        Promise.resolve(
          (devices[userId] ?? []).map((deviceId) => ({
            deviceId,
            userId,
            publicKey: b64(32),
          })),
        ),
      ),
    } as unknown as DeviceKeysService;
    const service = new MessagesService(
      prisma as never,
      blocks as never,
      deviceKeys,
    );
    return { service, prisma };
  }

  it('stores an encrypted message without any readable text', async () => {
    const { service, prisma } = setup({
      alice: [dev('a1')],
      bob: [dev('b1'), dev('b2')],
    });
    await service.send('alice', 'bob', {
      body: 'this must not be stored',
      e2e: envelope(dev('a1'), [dev('a1'), dev('b1'), dev('b2')]),
    });
    const data = prisma.message.create.mock.calls[0][0].data;
    expect(data.body).toBe('');
    expect(data.e2e?.sd).toBe(dev('a1'));
  });

  it("refuses when one of the recipient's phones was left out", async () => {
    const { service } = setup({
      alice: [dev('a1')],
      bob: [dev('b1'), dev('b2')],
    });
    await expect(
      service.send('alice', 'bob', {
        e2e: envelope(dev('a1'), [dev('a1'), dev('b1')]),
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('refuses a key for a device outside the conversation (a hidden extra reader)', async () => {
    const { service } = setup({
      alice: [dev('a1')],
      bob: [dev('b1')],
      eve: [dev('e1')],
    });
    await expect(
      service.send('alice', 'bob', {
        e2e: envelope(dev('a1'), [dev('b1'), dev('e1')]),
      }),
    ).rejects.toThrow(ConflictException);
  });

  it("refuses to send from a device that isn't the sender's", async () => {
    const { service } = setup({ alice: [dev('a1')], bob: [dev('b1')] });
    await expect(
      service.send('alice', 'bob', { e2e: envelope(dev('b1'), [dev('b1')]) }),
    ).rejects.toThrow(ConflictException);
  });

  it('refuses plain text once the recipient can receive encrypted messages', async () => {
    const { service } = setup({ alice: [], bob: [dev('b1')] });
    const attempt = service.send('alice', 'bob', { body: 'hello' });
    await expect(attempt).rejects.toThrow(HttpException);
    await expect(attempt).rejects.toMatchObject({ status: 426 });
  });

  it("still delivers plain text to someone who hasn't updated yet", async () => {
    const { service, prisma } = setup({ alice: [dev('a1')], bob: [] });
    await service.send('alice', 'bob', { body: 'hello' });
    expect(prisma.message.create.mock.calls[0][0].data.body).toBe('hello');
  });
});

describe('device keys', () => {
  function setup(
    existing: { id: string; userId: string; publicKey: string } | null,
  ) {
    const prisma = {
      deviceKey: {
        findUnique: jest.fn().mockResolvedValue(existing),
        upsert: jest.fn().mockResolvedValue({}),
        findMany: jest
          .fn()
          .mockResolvedValue(
            Array.from({ length: 7 }, (_, i) => ({ id: `d${i}` })),
          ),
        updateMany: jest.fn().mockResolvedValue({ count: 2 }),
      },
    };
    return { keys: new DeviceKeysService(prisma as never), prisma };
  }

  it("can't take over someone else's device id", async () => {
    const { keys } = setup({
      id: dev('b1'),
      userId: 'bob',
      publicKey: b64(32),
    });
    await expect(keys.register('mallory', dev('b1'), b64(32))).rejects.toThrow(
      ConflictException,
    );
  });

  it("can't swap a new key in under an existing device id", async () => {
    const { keys } = setup({
      id: dev('b1'),
      userId: 'bob',
      publicKey: b64(32),
    });
    const other = Buffer.alloc(32, 9).toString('base64');
    await expect(keys.register('bob', dev('b1'), other)).rejects.toThrow(
      ConflictException,
    );
  });

  it('keeps only the 5 most recently used phones active', async () => {
    const { keys, prisma } = setup(null);
    await keys.register('bob', dev('b9'), b64(32));
    const [args] = prisma.deviceKey.updateMany.mock.calls[0] as [
      { where: unknown; data: { revokedAt: unknown } },
    ];
    expect(args.where).toEqual({ id: { in: ['d5', 'd6'] } });
    expect(args.data.revokedAt).toBeInstanceOf(Date);
  });
});
