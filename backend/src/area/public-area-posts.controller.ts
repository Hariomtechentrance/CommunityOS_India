import { BadRequestException, Controller, Get, Query } from '@nestjs/common';
import { ApiQuery, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { AreaService } from './area.service';

/** Unauthenticated, read-only - see AreaService.listPublic for exactly what
 * a logged-out visitor can see. Throttled per IP since anyone can call it. */
@ApiTags('public')
@Controller('public/area-posts')
export class PublicAreaPostsController {
  constructor(private readonly area: AreaService) {}

  @Throttle({ default: { limit: 30, ttl: 60_000 } })
  @Get()
  @ApiQuery({ name: 'lat', required: false })
  @ApiQuery({ name: 'lng', required: false })
  list(@Query('lat') lat?: string, @Query('lng') lng?: string) {
    if (lat === undefined && lng === undefined) return this.area.listPublic();
    const la = Number(lat);
    const ln = Number(lng);
    if (
      !Number.isFinite(la) ||
      !Number.isFinite(ln) ||
      Math.abs(la) > 90 ||
      Math.abs(ln) > 180
    ) {
      throw new BadRequestException('lat and lng must be valid coordinates');
    }
    return this.area.listPublic(la, ln);
  }
}
