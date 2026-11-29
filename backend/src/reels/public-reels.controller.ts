import { Controller, Get, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { ReelsService } from './reels.service';

const PAGE_SIZE = 10;
const MAX_PAGE = 50;

/** Unauthenticated, read-only reels for logged-out visitors. ReelsService
 * already limits authors to public profile fields. */
@ApiTags('public')
@Controller('public/reels')
export class PublicReelsController {
  constructor(private readonly reels: ReelsService) {}

  @Throttle({ default: { limit: 30, ttl: 60_000 } })
  @Get()
  list(@Query('page') page?: string) {
    const p = Math.min(Math.max(Math.floor(Number(page)) || 1, 1), MAX_PAGE);
    return this.reels.list(undefined, p, PAGE_SIZE);
  }
}
