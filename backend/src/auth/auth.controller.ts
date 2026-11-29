import {
  Body,
  Controller,
  Get,
  NotFoundException,
  Param,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { flagEnabled } from '../common/environment';
import { AuthService } from './auth.service';
import { CurrentUser } from './decorators/current-user.decorator';
import { JwtAuthGuard } from './guards/jwt-auth.guard';
import { VerifyFirebaseTokenDto } from './dto/verify-firebase-token.dto';

@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  // Tighter than the global default - this calls Firebase Admin SDK, which
  // has its own quotas, and is the real login path so it's worth guarding
  // against credential-stuffing-style hammering.
  @Throttle({ default: { limit: 20, ttl: 60_000 } })
  @Post('firebase/verify')
  verify(@Body() dto: VerifyFirebaseTokenDto) {
    return this.auth.verifyFirebaseToken(dto.idToken);
  }

  // Called once per app launch to slide the session forward (see
  // AuthService.refreshToken) - well under one per minute in practice.
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Post('refresh')
  refresh(@CurrentUser() user: { userId: string }) {
    return this.auth.refreshToken(user.userId);
  }

  @Throttle({ default: { limit: 5, ttl: 60_000 } })
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @Post('logout-all')
  logoutAll(@CurrentUser() user: { userId: string }) {
    return this.auth.logoutEverywhere(user.userId);
  }

  // Unauthenticated by design (public "try it" flow) - throttled hard so it
  // can't be used to mass-create demo users.
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @Post('demo')
  demo() {
    requireDemoLogin();
    return this.auth.loginAsDemo();
  }

  @Throttle({ default: { limit: 30, ttl: 60_000 } })
  @Get('demo-users')
  demoUsers() {
    requireDemoLogin();
    return this.auth.listDemoUsers();
  }

  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @Post('demo-login/:userId')
  demoLogin(@Param('userId') userId: string) {
    requireDemoLogin();
    return this.auth.demoLoginAs(userId);
  }
}

/** The demo-account endpoints hand out working accounts with no phone or
 * Google verification - fine for local testing, an open door on the live
 * server (anyone could post, message real users or send SOS alerts).
 * Off in production unless ENABLE_DEMO_LOGIN=true. */
function requireDemoLogin() {
  if (!flagEnabled('ENABLE_DEMO_LOGIN')) throw new NotFoundException();
}
