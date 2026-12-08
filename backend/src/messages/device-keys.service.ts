import { ConflictException, Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { MAX_ACTIVE_DEVICES } from './e2e';

export interface DeviceKeyView {
  deviceId: string;
  userId: string;
  publicKey: string;
}

/**
 * Public halves of each app install's end-to-end encryption key. A device
 * registers on every sign-in/app start; signing out revokes it, so nobody
 * keeps encrypting to a phone that's no longer signed in. Revoked keys are
 * kept (not deleted) so old messages can still be checked against the key
 * that sent them.
 */
@Injectable()
export class DeviceKeysService {
  constructor(private readonly prisma: PrismaService) {}

  async register(
    userId: string,
    deviceId: string,
    publicKey: string,
  ): Promise<DeviceKeyView> {
    const existing = await this.prisma.deviceKey.findUnique({
      where: { id: deviceId },
    });
    if (
      existing &&
      (existing.userId !== userId || existing.publicKey !== publicKey)
    ) {
      // A device id is bound to one account and one key forever - otherwise
      // anyone could swap in their own key under someone else's device id.
      throw new ConflictException({
        statusCode: 409,
        code: 'e2e_device_taken',
        message: 'This device id is already in use. Generate a new one.',
      });
    }

    const now = new Date();
    await this.prisma.deviceKey.upsert({
      where: { id: deviceId },
      create: { id: deviceId, userId, publicKey, lastSeenAt: now },
      update: { lastSeenAt: now, revokedAt: null },
    });

    // Keep only the most recently used devices active.
    const active = await this.prisma.deviceKey.findMany({
      where: { userId, revokedAt: null },
      orderBy: { lastSeenAt: 'desc' },
      select: { id: true },
    });
    const stale = active.slice(MAX_ACTIVE_DEVICES).map((d) => d.id);
    if (stale.length > 0) {
      await this.prisma.deviceKey.updateMany({
        where: { id: { in: stale } },
        data: { revokedAt: now },
      });
    }

    return { deviceId, userId, publicKey };
  }

  /** Devices that should be able to read new messages to this user. */
  async activeDevices(userId: string): Promise<DeviceKeyView[]> {
    const rows = await this.prisma.deviceKey.findMany({
      where: { userId, revokedAt: null },
      orderBy: { createdAt: 'asc' },
      select: { id: true, userId: true, publicKey: true },
    });
    return rows.map((r) => ({
      deviceId: r.id,
      userId: r.userId,
      publicKey: r.publicKey,
    }));
  }

  /** Any device's public key by id, revoked or not (to open old messages). */
  async byIds(deviceIds: string[]): Promise<DeviceKeyView[]> {
    if (deviceIds.length === 0) return [];
    const rows = await this.prisma.deviceKey.findMany({
      where: { id: { in: deviceIds } },
      select: { id: true, userId: true, publicKey: true },
    });
    return rows.map((r) => ({
      deviceId: r.id,
      userId: r.userId,
      publicKey: r.publicKey,
    }));
  }

  async revoke(userId: string, deviceId: string): Promise<void> {
    await this.prisma.deviceKey.updateMany({
      where: { id: deviceId, userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  async revokeAll(userId: string): Promise<void> {
    await this.prisma.deviceKey.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }
}
