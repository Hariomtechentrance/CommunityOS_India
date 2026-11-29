import { Body, Controller, HttpCode, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { CreateUploadUrlDto } from './dto/create-upload-url.dto';
import { R2StorageService } from './r2-storage.service';

@ApiTags('media')
@ApiBearerAuth()
@Controller('media')
@UseGuards(JwtAuthGuard)
export class MediaController {
  constructor(private readonly storage: R2StorageService) {}

  // One URL is good for one upload - throttled generously since a
  // multi-photo post legitimately needs several in quick succession. The
  // per-user daily byte budget in R2StorageService is the real size ceiling.
  @Throttle({ default: { limit: 60, ttl: 60_000 } })
  @Post('upload-url')
  @HttpCode(200)
  createUploadUrl(
    @CurrentUser() user: { userId: string },
    @Body() dto: CreateUploadUrlDto,
  ) {
    return this.storage.createUploadUrl(user.userId, dto);
  }
}
