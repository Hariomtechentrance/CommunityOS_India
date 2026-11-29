/* eslint-disable @typescript-eslint/no-unsafe-member-access -- reads Prisma args off jest mocks */
import { AreaPostVisibility } from '@prisma/client';
import { AreaService } from './area.service';

const author = {
  id: 'a1',
  name: 'Ravi',
  username: 'ravi1234',
  avatarUrl: null,
  area: 'Kothrud Pune',
  city: 'Pune',
};

const post = (over: Record<string, unknown>) => ({
  id: 'p',
  userId: 'a1',
  user: author,
  title: 't',
  description: 'd',
  visibility: AreaPostVisibility.NEARBY,
  pincode: '411038',
  latitude: 18.5074,
  longitude: 73.8077,
  radiusKm: null,
  createdAt: new Date(),
  _count: { interests: 0, reactions: 0 },
  ...over,
});

function make(findMany: jest.Mock) {
  const prisma = {
    areaPost: { findMany },
    membership: { findMany: jest.fn().mockResolvedValue([]) },
  };
  const unused = {} as never;
  return new AreaService(
    prisma as never,
    unused,
    unused,
    unused,
    unused,
    unused,
    unused,
    unused,
  );
}

describe('AreaService.listPublic (logged-out feed)', () => {
  it('only selects public author fields and strips post coordinates', async () => {
    const findMany = jest.fn().mockResolvedValue([post({ id: 'p1' })]);
    const res = await make(findMany).listPublic(18.51, 73.81);

    const select = findMany.mock.calls[0][0].include.user.select as object;
    expect(Object.keys(select).sort()).toEqual([
      'area',
      'avatarUrl',
      'city',
      'id',
      'name',
      'username',
    ]);
    expect(res.scope).toBe('nearby');
    expect(res.items[0]).toMatchObject({
      latitude: null,
      longitude: null,
      pincode: null,
    });
    expect(res.items[0].user).toEqual({ ...author, verified: false });
  });

  it('never queries PINCODE_ONLY posts for anonymous viewers', async () => {
    const findMany = jest.fn().mockResolvedValue([post({})]);
    await make(findMany).listPublic(18.51, 73.81);
    expect(findMany.mock.calls[0][0].where.visibility).toEqual({
      not: AreaPostVisibility.PINCODE_ONLY,
    });
  });

  it('shows a radius-limited post only when the device is inside its radius', async () => {
    const limited = post({ id: 'limited', radiusKm: 1 });
    const findMany = jest.fn().mockResolvedValue([limited]);
    // ~0.3km away -> inside the 1km radius
    expect(
      (await make(findMany).listPublic(18.51, 73.81)).items.map((p) => p.id),
    ).toEqual(['limited']);

    // ~8km away -> outside; nothing nearby, so it falls back to India-wide
    const far = jest
      .fn()
      .mockResolvedValueOnce([limited])
      .mockResolvedValueOnce([]);
    const res = await make(far).listPublic(18.58, 73.84);
    expect(res.scope).toBe('india');
    expect(far.mock.calls[1][0].where).toEqual({
      visibility: AreaPostVisibility.ALL_INDIA,
    });
  });

  it('without a location, lists only ALL_INDIA posts', async () => {
    const findMany = jest.fn().mockResolvedValue([]);
    const res = await make(findMany).listPublic();
    expect(res.scope).toBe('india');
    expect(findMany).toHaveBeenCalledTimes(1);
    expect(findMany.mock.calls[0][0].where).toEqual({
      visibility: AreaPostVisibility.ALL_INDIA,
    });
  });
});
