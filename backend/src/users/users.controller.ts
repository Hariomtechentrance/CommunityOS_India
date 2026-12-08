import {
  Body,
  Controller,
  Delete,
  Get,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { DetectAreaDto } from './dto/detect-area.dto';
import { sanitizeUser } from './sanitize-user';
import { RecordLocationVisitDto } from './dto/record-location-visit.dto';
import { UpdateAvatarDto } from './dto/update-avatar.dto';
import { UpdateFcmTokenDto } from './dto/update-fcm-token.dto';
import { UpdateLocationDto } from './dto/update-location.dto';
import { UpdateNotificationSettingsDto } from './dto/update-notification-settings.dto';
import { UpdateProfessionalProfileDto } from './dto/update-professional-profile.dto';
import { UpdateUsernameDto } from './dto/update-username.dto';
import { CommentThrottle, CreateThrottle } from '../common/throttles';
import { UsersService } from './users.service';

@ApiTags('users')
@ApiBearerAuth()
@Controller('users/me')
@UseGuards(JwtAuthGuard)
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get()
  async me(@CurrentUser() user: { userId: string }) {
    const found = await this.users.findById(user.userId);
    return found ? sanitizeUser(found) : found;
  }

  @Delete()
  deleteAccount(@CurrentUser() user: { userId: string }) {
    return this.users.deleteOwnAccount(user.userId);
  }

  /** Live check while the user types a new username. */
  @CommentThrottle()
  @Get('username-check')
  checkUsername(@CurrentUser() user: { userId: string }, @Query('u') u = '') {
    return this.users.checkUsername(user.userId, u);
  }

  @CreateThrottle()
  @Patch('username')
  changeUsername(
    @CurrentUser() user: { userId: string },
    @Body() dto: UpdateUsernameDto,
  ) {
    return this.users.changeUsername(user.userId, dto.username);
  }

  @Patch('location')
  updateLocation(
    @CurrentUser() user: { userId: string },
    @Body() dto: UpdateLocationDto,
  ) {
    return this.users.updateLocation(user.userId, dto);
  }

  @Post('detect-area')
  detectArea(@Body() dto: DetectAreaDto) {
    return this.users.detectArea(dto.lat, dto.lng);
  }

  /** Best-effort travel-feed signal, sent once per app foreground - never
   * touches the user's home address fields (see updateLocation above). */
  @Post('location-visit')
  recordLocationVisit(
    @CurrentUser() user: { userId: string },
    @Body() dto: RecordLocationVisitDto,
  ) {
    return this.users.recordLocationVisit(user.userId, dto.lat, dto.lng);
  }

  /** Called on app launch when location is on - records the visit and,
   * if the user has moved to a different locality, updates their profile
   * location automatically (see UsersService.syncCurrentLocation). */
  @Post('sync-location')
  syncLocation(
    @CurrentUser() user: { userId: string },
    @Body() dto: RecordLocationVisitDto,
  ) {
    return this.users.syncCurrentLocation(user.userId, dto.lat, dto.lng);
  }

  @Get('neighbours')
  neighbours(
    @CurrentUser() user: { userId: string },
    @Query('area') area: string,
  ) {
    return this.users.listNeighbours(area, user.userId);
  }

  @Patch('fcm-token')
  updateFcmToken(
    @CurrentUser() user: { userId: string },
    @Body() dto: UpdateFcmTokenDto,
  ) {
    return this.users.updateFcmToken(user.userId, dto.token);
  }

  @Patch('avatar')
  updateAvatar(
    @CurrentUser() user: { userId: string },
    @Body() dto: UpdateAvatarDto,
  ) {
    return this.users.updateAvatar(user.userId, dto.avatarUrl);
  }

  @Patch('notification-settings')
  updateNotificationSettings(
    @CurrentUser() user: { userId: string },
    @Body() dto: UpdateNotificationSettingsDto,
  ) {
    return this.users.updateNotificationSettings(user.userId, dto);
  }

  @Patch('professional-profile')
  updateProfessionalProfile(
    @CurrentUser() user: { userId: string },
    @Body() dto: UpdateProfessionalProfileDto,
  ) {
    return this.users.updateProfessionalProfile(user.userId, dto);
  }
}
