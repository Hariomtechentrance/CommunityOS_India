import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { DeviceKeysService } from './device-keys.service';
import { RegisterDeviceDto } from './dto/register-device.dto';
import { DEVICE_ID_PATTERN, isPublicKey } from './e2e';

/** Public-key directory for end-to-end encrypted chat (see e2e.ts). */
@ApiTags('e2e')
@ApiBearerAuth()
@Controller('e2e')
@UseGuards(JwtAuthGuard)
export class E2eController {
  constructor(private readonly deviceKeys: DeviceKeysService) {}

  /** Called by the app on every sign-in/start: "this phone can read my chats". */
  @Post('devices')
  register(
    @CurrentUser() user: { userId: string },
    @Body() dto: RegisterDeviceDto,
  ) {
    if (!isPublicKey(dto.publicKey)) {
      throw new BadRequestException(
        'publicKey must be a base64 32-byte X25519 key',
      );
    }
    return this.deviceKeys.register(user.userId, dto.deviceId, dto.publicKey);
  }

  /** Called on sign-out: stop encrypting new messages to this phone. */
  @Delete('devices/:deviceId')
  async revoke(
    @CurrentUser() user: { userId: string },
    @Param('deviceId') deviceId: string,
  ) {
    await this.deviceKeys.revoke(user.userId, deviceId);
    return { ok: true };
  }

  /** The devices a message to this user must be encrypted for. */
  @Get('users/:userId/devices')
  devicesOf(@Param('userId') userId: string) {
    return this.deviceKeys.activeDevices(userId);
  }

  /** Public keys by device id (including signed-out devices), to open old messages. */
  @Get('devices')
  byIds(@Query('ids') ids = '') {
    const list = ids
      .split(',')
      .map((s) => s.trim())
      .filter((s) => DEVICE_ID_PATTERN.test(s))
      .slice(0, 100);
    return this.deviceKeys.byIds([...new Set(list)]);
  }
}
