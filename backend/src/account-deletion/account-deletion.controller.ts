import {
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  Patch,
  Post,
  Query,
  Req,
  Res,
  UseGuards,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { DeletionRequestStatus } from '@prisma/client';
import type { Request, Response } from 'express';
import { PlatformAdminGuard } from '../admin/guards/platform-admin.guard';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { AccountDeletionService } from './account-deletion.service';
import { CreateDeletionRequestDto } from './dto/create-deletion-request.dto';
import { UpdateDeletionRequestDto } from './dto/update-deletion-request.dto';

/**
 * Public endpoint behind niikat.com/delete-account (required by Google Play
 * for apps with accounts). The page is a plain HTML form that posts here
 * directly and gets redirected back with ?status=..., so it works without
 * JavaScript and regardless of CORS settings. JSON clients get JSON.
 */
@ApiTags('public')
@Controller('public/account-deletion-requests')
export class PublicAccountDeletionController {
  constructor(
    private readonly deletions: AccountDeletionService,
    private readonly config: ConfigService,
  ) {}

  // Per IP - a real person submits once; this stops form-spam floods.
  @Throttle({ default: { limit: 5, ttl: 60 * 60_000 } })
  @Post()
  @HttpCode(200)
  async create(
    @Body() dto: CreateDeletionRequestDto,
    @Req() req: Request,
    @Res({ passthrough: true }) res: Response,
  ) {
    const outcome = await this.deletions.create(dto);
    if (req.is('application/x-www-form-urlencoded')) {
      // Fixed target (not taken from the request) so this can't be used as
      // an open redirect.
      const page =
        this.config.get<string>('DELETION_PAGE_URL') ??
        'https://niikat.com/delete-account';
      res.redirect(303, `${page}?status=${outcome}#request`);
      return;
    }
    return { status: outcome };
  }
}

@ApiTags('admin')
@ApiBearerAuth()
@Controller('admin/deletion-requests')
@UseGuards(JwtAuthGuard, PlatformAdminGuard)
export class AdminAccountDeletionController {
  constructor(private readonly deletions: AccountDeletionService) {}

  @Get()
  list(
    @Query('status') status?: DeletionRequestStatus,
    @Query('page') page?: string,
    @Query('pageSize') pageSize?: string,
  ) {
    return this.deletions.list(
      status && Object.values(DeletionRequestStatus).includes(status)
        ? status
        : undefined,
      Math.max(1, Number(page) || 1),
      Math.min(100, Math.max(1, Number(pageSize) || 25)),
    );
  }

  @Patch(':id')
  update(@Param('id') id: string, @Body() dto: UpdateDeletionRequestDto) {
    return this.deletions.setStatus(id, dto.status, dto.adminNote);
  }
}
