import {
  AccountDeletionService,
  normalizeIndianPhone,
} from './account-deletion.service';

function make(users: Record<string, string> = {}) {
  // users: lookup value -> user id (phone, email, username or id)
  const created: unknown[] = [];
  const find = ({ where }: { where: Record<string, unknown> }) => {
    const v = Object.values(where)[0];
    const key =
      typeof v === 'object' && v !== null
        ? String((v as { equals: string }).equals).toLowerCase()
        : String(v);
    return Promise.resolve(users[key] ? { id: users[key] } : null);
  };
  const prisma = {
    user: { findUnique: jest.fn(find), findFirst: jest.fn(find) },
    accountDeletionRequest: {
      findFirst: jest.fn().mockResolvedValue(null),
      create: jest.fn(
        ({ data }: { data: unknown }) => (
          created.push(data),
          Promise.resolve(data)
        ),
      ),
    },
  };
  return { svc: new AccountDeletionService(prisma as never), created, prisma };
}

describe('account deletion requests (niikat.com/delete-account)', () => {
  it('normalises Indian phone numbers the way accounts store them', () => {
    expect(normalizeIndianPhone('98765 43210')).toBe('+919876543210');
    expect(normalizeIndianPhone('+91-98765-43210')).toBe('+919876543210');
    expect(normalizeIndianPhone('919876543210')).toBe('+919876543210');
    expect(normalizeIndianPhone('asha@gmail.com')).toBeNull();
  });

  it('records the request and quietly links it to the matching account', async () => {
    const { svc, created } = make({ '+919876543210': 'user-1' });
    await expect(
      svc.create({
        contact: '98765 43210',
        confirm: 'on',
        reason: 'Too many notifications',
      }),
    ).resolves.toBe('received');
    expect(created).toEqual([
      expect.objectContaining({
        contact: '98765 43210',
        matchedUserId: 'user-1',
        reason: 'Too many notifications',
      }),
    ]);
  });

  it('gives the same answer whether or not an account exists (no enumeration)', async () => {
    const { svc } = make({});
    await expect(
      svc.create({ contact: 'nobody@example.com', confirm: 'on' }),
    ).resolves.toBe('received');
  });

  it('requires the confirmation box and a contact', async () => {
    const { svc, created } = make();
    await expect(svc.create({ contact: '9876543210' })).resolves.toBe(
      'unconfirmed',
    );
    await expect(svc.create({ contact: ' ', confirm: 'on' })).resolves.toBe(
      'invalid',
    );
    expect(created).toHaveLength(0);
  });

  it('silently drops bot submissions that fill the hidden field', async () => {
    const { svc, created } = make();
    await expect(
      svc.create({
        contact: '9876543210',
        confirm: 'on',
        website: 'http://spam',
      }),
    ).resolves.toBe('received');
    expect(created).toHaveLength(0);
  });

  it('never deletes anything itself', async () => {
    const { svc, prisma } = make({ '+919876543210': 'user-1' });
    await svc.create({ contact: '9876543210', confirm: 'on' });
    expect(prisma.user).not.toHaveProperty('delete');
  });
});
