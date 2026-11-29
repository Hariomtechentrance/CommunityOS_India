import { Module } from '@nestjs/common';
import { ReelsController } from './reels.controller';
import { ReelsService } from './reels.service';
import { PublicReelsController } from './public-reels.controller';
import { MediaModule } from '../media/media.module';
import { BlocksModule } from '../blocks/blocks.module';

@Module({
  imports: [MediaModule, BlocksModule],
  controllers: [ReelsController, PublicReelsController],
  providers: [ReelsService],
})
export class ReelsModule {}
