import { Logger } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import type { Socket } from 'socket.io';
import { PrismaService } from '../prisma/prisma.service';

const logger = new Logger('SocketAuth');

/**
 * Identity for a socket connection: the user id from a valid login token
 * (`handshake.auth.token`) - never anything the client claims in a message.
 * Like JwtStrategy for HTTP, a suspended or deleted account is refused, so
 * suspending someone also cuts off their calls, live streams and alerts.
 * Returns null when the connection must be dropped.
 */
export async function authenticateSocket(
  client: Socket,
  jwt: JwtService,
  prisma: PrismaService,
): Promise<string | null> {
  const token: unknown = client.handshake.auth?.token;
  if (typeof token !== 'string' || !token) return null;
  let userId: string;
  let tokenVersion: number;
  try {
    const payload = jwt.verify<{ sub: string; tv?: number }>(token);
    userId = payload.sub;
    tokenVersion = payload.tv ?? 0;
  } catch {
    return null;
  }
  try {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { isSuspended: true, tokenVersion: true },
    });
    if (!user || user.isSuspended || user.tokenVersion !== tokenVersion)
      return null;
  } catch (error) {
    // Same trade-off as JwtStrategy: a database blip mustn't disconnect everyone.
    logger.warn(`Suspension check failed, allowing socket through: ${error}`);
  }
  return userId;
}
