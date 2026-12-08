// Choosing your own username (like "rahul_vlogs"): the rules, and the ways
// people could misuse it - taking someone's name, posing as NIKAT or the
// police, or flipping names around to confuse people.
import { BadRequestException, ConflictException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { UsersService } from './users.service';
import {
  normalizeUsername,
  usernameProblem,
  usernameSuggestions,
} from './username';

jest.mock('firebase-admin/auth', () => ({ getAuth: jest.fn() }));

describe('username rules', () => {
  it.each(['hariom_003', 'rahul.vlogs', 'priya', 'a1b', 'blr.foodie_99'])(
    'allows %s',
    (u) => {
      expect(usernameProblem(u)).toBeNull();
    },
  );

  it.each([
    ['ab', 'too_short'],
    ['a'.repeat(31), 'too_long'],
    ['rahul vlogs', 'invalid_chars'],
    ['rahul-vlogs', 'invalid_chars'],
    ['राहुल', 'invalid_chars'],
    ['9876543210', 'needs_letter'],
    ['.rahul', 'bad_dots'],
    ['rahul.', 'bad_dots'],
    ['rahul..vlogs', 'bad_dots'],
    ['admin', 'reserved'],
    ['police', 'reserved'],
    ['nikat_official', 'reserved'],
    ['real.niikat', 'reserved'],
    ['n.i.k.a.t', 'reserved'],
  ])('rejects %s (%s)', (u, problem) => {
    expect(usernameProblem(u)).toBe(problem);
  });

  it('ignores case, spaces and a leading @', () => {
    expect(normalizeUsername('  @Rahul_Vlogs ')).toBe('rahul_vlogs');
  });

  it('only suggests usernames that follow the rules', () => {
    for (const s of usernameSuggestions('rahul_vlogs'))
      expect(usernameProblem(s)).toBeNull();
    for (const s of usernameSuggestions('a'.repeat(30)))
      expect(s.length).toBeLessThanOrEqual(30);
  });
});

describe('changing your username', () => {
  const DAY = 24 * 60 * 60 * 1000;

  function setup({
    current = 'rahul4821',
    changedAt = null as Date | null,
    takenBy = null as string | null,
    raceLost = false,
  } = {}) {
    const prisma = {
      user: {
        findFirst: jest
          .fn()
          .mockResolvedValue(takenBy ? { id: takenBy } : null),
        findMany: jest.fn().mockResolvedValue([]),
        findUnique: jest.fn().mockResolvedValue({
          username: current,
          usernameChangedAt: changedAt,
        }),
        findUniqueOrThrow: jest
          .fn()
          .mockResolvedValue({ id: 'me', username: current }),
        update: raceLost
          ? jest.fn().mockRejectedValue(
              new Prisma.PrismaClientKnownRequestError('dup', {
                code: 'P2002',
                clientVersion: 'x',
              }),
            )
          : jest.fn(({ data }: { data: { username: string } }) =>
              Promise.resolve({
                id: 'me',
                username: data.username,
                passwordHash: 'secret',
              }),
            ),
      },
    };
    const service = new UsersService(
      prisma as never,
      {} as never,
      {} as never,
      null,
      {} as never,
    );
    return { service, prisma };
  }

  it('saves a free name, lowercased, without leaking the password hash', async () => {
    const { service, prisma } = setup();
    const user = await service.changeUsername('me', '@Rahul_Vlogs');
    expect(user.username).toBe('rahul_vlogs');
    expect(user).not.toHaveProperty('passwordHash');
    expect(prisma.user.update).toHaveBeenCalledWith({
      where: { id: 'me' },
      data: {
        username: 'rahul_vlogs',
        usernameChangedAt: expect.any(Date) as Date,
      },
    });
  });

  it("can't take a name someone else has", async () => {
    const { service } = setup({ takenBy: 'someone-else' });
    await expect(service.changeUsername('me', 'priya')).rejects.toThrow(
      BadRequestException,
    );
  });

  it('offers free alternatives when a name is taken', async () => {
    const { service } = setup({ takenBy: 'someone-else' });
    const check = await service.checkUsername('me', 'priya');
    expect(check).toMatchObject({ available: false, reason: 'taken' });
    expect(check.suggestions.length).toBeGreaterThan(0);
  });

  it('treats your own current name as available', async () => {
    const { service } = setup({ takenBy: 'me' });
    await expect(
      service.checkUsername('me', 'rahul4821'),
    ).resolves.toMatchObject({ available: true });
  });

  it('allows the first change any time, then once every 14 days', async () => {
    await expect(
      setup({ changedAt: null }).service.changeUsername('me', 'rahul_vlogs'),
    ).resolves.toBeDefined();
    await expect(
      setup({
        changedAt: new Date(Date.now() - 3 * DAY),
      }).service.changeUsername('me', 'rahul_vlogs'),
    ).rejects.toMatchObject({ response: { code: 'username_cooldown' } });
    await expect(
      setup({
        changedAt: new Date(Date.now() - 15 * DAY),
      }).service.changeUsername('me', 'rahul_vlogs'),
    ).resolves.toBeDefined();
  });

  it('reports "taken" when someone grabs the name at the same moment', async () => {
    const { service } = setup({ raceLost: true });
    await expect(service.changeUsername('me', 'rahul_vlogs')).rejects.toThrow(
      ConflictException,
    );
  });

  it('refuses reserved names even when nobody has them', async () => {
    const { service } = setup();
    await expect(
      service.changeUsername('me', 'nikat.support'),
    ).rejects.toMatchObject({
      response: { code: 'username_reserved' },
    });
  });
});
