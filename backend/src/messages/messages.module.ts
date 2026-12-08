import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { BlocksModule } from '../blocks/blocks.module';
import { DeviceKeysService } from './device-keys.service';
import { E2eController } from './e2e.controller';
import { MessagesController } from './messages.controller';
import { MessagesGateway } from './messages.gateway';
import { MessagesService } from './messages.service';

@Module({
  imports: [AuthModule, BlocksModule],
  controllers: [MessagesController, E2eController],
  providers: [MessagesService, MessagesGateway, DeviceKeysService],
  exports: [DeviceKeysService],
})
export class MessagesModule {}
