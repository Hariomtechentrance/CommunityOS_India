import { Module } from '@nestjs/common';
import { ReelsController } from './reels.controller';
import { ReelsService } from './reels.service';
import { PublicReelsController } from './public-reels.controller';

@Module({
  controllers: [ReelsController, PublicReelsController],
  providers: [ReelsService],
})
export class ReelsModule {}
