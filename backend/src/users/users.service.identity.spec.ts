import { UsersService } from './users.service';

// firebase-admin/auth pulls in an ESM-only dependency Jest can't load, and
// none of these flows touch Firebase anyway.
jest.mock('firebase-admin/auth', () => ({ getAuth: jest.fn() }));

type Row = Record<string, unknown> & { id: string };

/** Minimal in-memory stand-in for the bits of PrismaService these flows use. */
function fakePrisma(rows: Row[]) {
  const matches = (row: Row, where: Record<string, unknown>) =>
    Object.entries(where).every(([k, v]) => row[k] === v);
  return {
    rows,
    user: {
      findUnique: jest.fn(({ where }: { where: Record<string, unknown> }) =>
        Promise.resolve(rows.find((r) => matches(r, where)) ?? null),
      ),
      create: jest.fn(({ data }: { data: Record<string, unknown> }) => {
        const row = { id: `u${rows.length + 1}`, ...data } as Row;
        rows.push(row);
        return Promise.resolve(row);
      }),
      update: jest.fn(
        ({
          where,
          data,
        }: {
          where: { id: string };
          data: Record<string, unknown>;
        }) => {
          const row = rows.find((r) => r.id === where.id)!;
          Object.assign(row, data);
          return Promise.resolve(row);
        },
      ),
    },
    locationVisit: { upsert: jest.fn(() => Promise.resolve({})) },
  };
}

const make = (prisma: ReturnType<typeof fakePrisma>, geocoding: unknown = {}) =>
  new UsersService(prisma as never, geocoding as never, {} as never, null, {} as never);

const google = {
  uid: 'fb-google-1',
  phone: null,
  email: 'asha@gmail.com',
  name: 'Asha Rao',
  picture: 'https://lh3.googleusercontent.com/a/photo',
};

describe('UsersService.findOrCreateByFirebaseIdentity', () => {
  it('creates a Google-only account with no phone, prefilled from Google', async () => {
    const prisma = fakePrisma([]);
    const user = await make(prisma).findOrCreateByFirebaseIdentity(google);
    expect(user).toMatchObject({
      firebaseUid: 'fb-google-1',
      phone: null,
      email: 'asha@gmail.com',
      name: 'Asha Rao',
      avatarUrl: google.picture,
    });
    expect(user.username).toMatch(/^asharao\d{4}$/);
  });

  it('returns the same account on the next Google login (matched by uid)', async () => {
    const prisma = fakePrisma([
      { id: 'u1', firebaseUid: 'fb-google-1', phone: null, name: 'Asha' },
    ]);
    const user = await make(prisma).findOrCreateByFirebaseIdentity(google);
    expect(user.id).toBe('u1');
    expect(prisma.user.create).not.toHaveBeenCalled();
    // Doesn't overwrite a name the user already set.
    expect(user.name).toBe('Asha');
  });

  it('finds a pre-existing phone account and backfills its Firebase uid', async () => {
    const prisma = fakePrisma([
      { id: 'u1', phone: '+919876543210', firebaseUid: null },
    ]);
    const user = await make(prisma).findOrCreateByFirebaseIdentity({
      uid: 'fb-phone-1',
      phone: '+919876543210',
      email: null,
      name: null,
      picture: null,
    });
    expect(user.id).toBe('u1');
    expect(user.firebaseUid).toBe('fb-phone-1');
  });

  it('adds a phone the user just linked to their Google account', async () => {
    const prisma = fakePrisma([
      { id: 'u1', firebaseUid: 'fb-google-1', phone: null },
    ]);
    const user = await make(prisma).findOrCreateByFirebaseIdentity({
      ...google,
      phone: '+919000000001',
    });
    expect(user.phone).toBe('+919000000001');
  });

  it('never matches by email (super-admin accounts use it for password login)', async () => {
    const prisma = fakePrisma([
      {
        id: 'admin',
        email: 'asha@gmail.com',
        isSuperAdmin: true,
        firebaseUid: null,
        phone: null,
      },
    ]);
    const user = await make(prisma).findOrCreateByFirebaseIdentity(google);
    expect(user.id).not.toBe('admin');
    // Email is unique, so the new consumer account just doesn't store it.
    expect(user.email).toBeNull();
  });
});

describe('UsersService.syncCurrentLocation', () => {
  const pune = {
    area: 'Kothrud Pune',
    city: 'Pune',
    state: 'Maharashtra',
    pincode: '411038',
  };
  const home = { latitude: 18.5074, longitude: 73.8077 };

  const setup = (user: Row, place: Record<string, unknown>) => {
    const prisma = fakePrisma([user]);
    const geocoding = {
      reverseGeocodeDetailed: jest.fn(() => Promise.resolve(place)),
    };
    return { prisma, svc: make(prisma, geocoding) };
  };

  it('moves the profile when the phone is in a different, distant locality', async () => {
    const { prisma, svc } = setup(
      { id: 'u1', ...pune, ...home },
      {
        area: 'Andheri West Mumbai',
        city: 'Mumbai',
        state: 'Maharashtra',
        pincode: '400053',
      },
    );
    const res = await svc.syncCurrentLocation('u1', 19.1364, 72.8296);
    expect(res.moved).toBe(true);
    expect(prisma.rows[0]).toMatchObject({
      area: 'Andheri West Mumbai',
      city: 'Mumbai',
      pincode: '400053',
      latitude: 19.1364,
    });
    expect(prisma.locationVisit.upsert).toHaveBeenCalled();
  });

  it('leaves the profile alone within the same pincode', async () => {
    const { prisma, svc } = setup({ id: 'u1', ...pune, ...home }, pune);
    const res = await svc.syncCurrentLocation('u1', 18.51, 73.81);
    expect(res.moved).toBe(false);
    expect(prisma.user.update).not.toHaveBeenCalled();
  });

  it('ignores a pincode flip within 2km (GPS jitter at a border)', async () => {
    const { prisma, svc } = setup(
      { id: 'u1', ...pune, ...home },
      { ...pune, pincode: '411029' },
    );
    const res = await svc.syncCurrentLocation('u1', 18.5094, 73.8097);
    expect(res.moved).toBe(false);
    expect(prisma.user.update).not.toHaveBeenCalled();
  });

  it("doesn't set a location for users who haven't finished onboarding", async () => {
    const { prisma, svc } = setup({ id: 'u1', area: null }, pune);
    const res = await svc.syncCurrentLocation('u1', 18.5, 73.8);
    expect(res.moved).toBe(false);
    expect(prisma.user.update).not.toHaveBeenCalled();
  });
});
