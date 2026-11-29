import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { BlocksModule } from '../blocks/blocks.module';
import { CallsGateway } from './calls.gateway';

@Module({
  imports: [AuthModule, BlocksModule],
  providers: [CallsGateway],
})
export class CallsModule {}
