import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { SendMessageDto } from './dto/send-message.dto';
import { MessagesGateway } from './messages.gateway';
import { MessagesService } from './messages.service';
import { MessageThrottle } from '../common/throttles';

@ApiTags('messages')
@ApiBearerAuth()
@Controller('messages')
@UseGuards(JwtAuthGuard)
export class MessagesController {
  constructor(
    private readonly messages: MessagesService,
    private readonly gateway: MessagesGateway,
  ) {}

  @Get('threads')
  threads(@CurrentUser() user: { userId: string }) {
    return this.messages.listThreads(user.userId);
  }

  @Get('with/:userId')
  thread(
    @CurrentUser() user: { userId: string },
    @Param('userId') otherUserId: string,
  ) {
    return this.messages.getThread(user.userId, otherUserId);
  }

  @MessageThrottle()
  @Post()
  async send(
    @CurrentUser() user: { userId: string },
    @Body() dto: SendMessageDto,
  ) {
    const message = await this.messages.send(user.userId, dto.toUserId, {
      body: dto.body,
      e2e: dto.e2e,
      kind: dto.kind,
    });
    this.gateway.pushToUser(dto.toUserId, message);
    // The sender's other signed-in phones get it too (they hold a key for it).
    this.gateway.pushToUser(user.userId, message);
    return message;
  }
}
