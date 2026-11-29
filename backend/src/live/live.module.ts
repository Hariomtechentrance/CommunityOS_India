import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { BlocksModule } from '../blocks/blocks.module';
import { LiveController } from './live.controller';
import { LiveGateway } from './live.gateway';

@Module({
  imports: [AuthModule, BlocksModule],
  controllers: [LiveController],
  providers: [LiveGateway],
})
export class LiveModule {}
