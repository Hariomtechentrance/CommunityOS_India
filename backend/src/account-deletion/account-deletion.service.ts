import { Injectable, NotFoundException } from '@nestjs/common';
import { DeletionRequestStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { CreateDeletionRequestDto } from './dto/create-deletion-request.dto';

export type DeletionRequestOutcome = 'received' | 'invalid' | 'unconfirmed';

@Injectable()
export class AccountDeletionService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Records a deletion request from the public web page. The answer never
   * says whether an account was found - otherwise the form would tell
   * strangers which phone numbers/emails are registered.
   */
  async create(dto: CreateDeletionRequestDto): Promise<DeletionRequestOutcome> {
    // Bots fill in every field, including the hidden one: pretend success.
    if (typeof dto.website === 'string' && dto.website.trim())
      return 'received';

    const contact = (dto.contact ?? '').trim();
    if (contact.length < 3) return 'invalid';
    if (!['on', 'true', true].includes(dto.confirm as string | boolean))
      return 'unconfirmed';

    const userIdText = dto.userId?.trim() || null;
    const reason = dto.reason?.trim() || null;
    const matchedUserId = await this.findAccount(contact, userIdText);

    // Submitting twice (or refreshing) shouldn't pile up duplicates.
    const recent = await this.prisma.accountDeletionRequest.findFirst({
      where: {
        status: {
          in: [DeletionRequestStatus.PENDING, DeletionRequestStatus.VERIFYING],
        },
        createdAt: { gte: new Date(Date.now() - 24 * 60 * 60 * 1000) },
        OR: [{ contact }, ...(matchedUserId ? [{ matchedUserId }] : [])],
      },
      select: { id: true },
    });
    if (!recent) {
      await this.prisma.accountDeletionRequest.create({
        data: { contact, userIdText, reason, matchedUserId },
      });
    }
    return 'received';
  }

  private async findAccount(
    contact: string,
    userIdText: string | null,
  ): Promise<string | null> {
    const select = { select: { id: true } } as const;
    if (userIdText) {
      const byId = await this.prisma.user.findUnique({
        where: { id: userIdText },
        ...select,
      });
      if (byId) return byId.id;
    }
    if (contact.includes('@') && !contact.startsWith('@')) {
      const byEmail = await this.prisma.user.findFirst({
        where: { email: { equals: contact, mode: 'insensitive' } },
        ...select,
      });
      if (byEmail) return byEmail.id;
    }
    const phone = normalizeIndianPhone(contact);
    if (phone) {
      const byPhone = await this.prisma.user.findUnique({
        where: { phone },
        ...select,
      });
      if (byPhone) return byPhone.id;
    }
    const username = contact.replace(/^@/, '').toLowerCase();
    if (/^[a-z0-9_.]{3,40}$/.test(username)) {
      const byUsername = await this.prisma.user.findUnique({
        where: { username },
        ...select,
      });
      if (byUsername) return byUsername.id;
    }
    return null;
  }

  async list(
    status: DeletionRequestStatus | undefined,
    page: number,
    pageSize: number,
  ) {
    const where = status ? { status } : undefined;
    const [items, total] = await Promise.all([
      this.prisma.accountDeletionRequest.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip: (page - 1) * pageSize,
        take: pageSize,
      }),
      this.prisma.accountDeletionRequest.count({ where }),
    ]);
    // Admins need to see who the request points at to verify it.
    const ids = [
      ...new Set(
        items.map((i) => i.matchedUserId).filter((x): x is string => !!x),
      ),
    ];
    const users = await this.prisma.user.findMany({
      where: { id: { in: ids } },
      select: {
        id: true,
        name: true,
        username: true,
        phone: true,
        email: true,
        createdAt: true,
      },
    });
    const byId = new Map(users.map((u) => [u.id, u]));
    return {
      items: items.map((i) => ({
        ...i,
        matchedUser: i.matchedUserId
          ? (byId.get(i.matchedUserId) ?? null)
          : null,
      })),
      total,
      page,
      pageSize,
    };
  }

  async setStatus(
    id: string,
    status: DeletionRequestStatus,
    adminNote?: string,
  ) {
    const existing = await this.prisma.accountDeletionRequest.findUnique({
      where: { id },
      select: { id: true },
    });
    if (!existing) throw new NotFoundException('Request not found');
    return this.prisma.accountDeletionRequest.update({
      where: { id },
      data: { status, ...(adminNote !== undefined ? { adminNote } : {}) },
    });
  }
}

/** "98765 43210", "+91-98765-43210", "919876543210" -> "+919876543210". */
export function normalizeIndianPhone(input: string): string | null {
  const plus = input.trim().startsWith('+');
  const digits = input.replace(/\D/g, '');
  if (digits.length === 10) return `+91${digits}`;
  if (digits.length === 12 && digits.startsWith('91')) return `+${digits}`;
  if (plus && digits.length >= 8 && digits.length <= 15) return `+${digits}`;
  return null;
}
