import { JwtService } from '@nestjs/jwt';
import {
  OnGatewayConnection,
  OnGatewayDisconnect,
  WebSocketGateway,
  WebSocketServer,
} from '@nestjs/websockets';
import { Server, Socket } from 'socket.io';
import { authenticateSocket } from '../common/socket-auth';
import { corsOptions } from '../common/socket-cors';
import { PrismaService } from '../prisma/prisma.service';

/**
 * Real-time delivery for private 1:1 chat messages, keyed by the
 * authenticated `userId` - deliberately mirrors calls.gateway.ts's own
 * register/relay pattern instead of sharing code with it, so chat changes
 * can't destabilize the working call feature. Message *persistence* happens
 * over REST (see messages.controller.ts); this only pushes already-saved
 * messages to the recipient if they're currently connected. Identity comes
 * from a JWT verified at connection time - otherwise anyone could register
 * as another user's id and read their private messages.
 */
@WebSocketGateway({ cors: corsOptions })
export class MessagesGateway
  implements OnGatewayConnection, OnGatewayDisconnect
{
  @WebSocketServer()
  server: Server;

  // A user can be signed in on several phones at once; each gets the push.
  private readonly userToSockets = new Map<string, Set<string>>();
  private readonly socketToUser = new Map<string, string>();

  constructor(
    private readonly jwt: JwtService,
    private readonly prisma: PrismaService,
  ) {}

  async handleConnection(client: Socket) {
    const userId = await authenticateSocket(client, this.jwt, this.prisma);
    if (!userId) {
      client.disconnect(true);
      return;
    }
    const sockets = this.userToSockets.get(userId) ?? new Set<string>();
    sockets.add(client.id);
    this.userToSockets.set(userId, sockets);
    this.socketToUser.set(client.id, userId);
  }

  handleDisconnect(client: Socket) {
    const userId = this.socketToUser.get(client.id);
    if (!userId) return;
    this.socketToUser.delete(client.id);
    const sockets = this.userToSockets.get(userId);
    sockets?.delete(client.id);
    if (sockets && sockets.size === 0) this.userToSockets.delete(userId);
  }

  pushToUser(userId: string, message: unknown) {
    for (const socketId of this.userToSockets.get(userId) ?? []) {
      this.server.to(socketId).emit('message:new', message);
    }
  }
}
