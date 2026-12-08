import { ApiProperty } from '@nestjs/swagger';
import { IsString, Matches } from 'class-validator';
import { DEVICE_ID_PATTERN } from '../e2e';

export class RegisterDeviceDto {
  @ApiProperty({
    example: 'q3Xv0bT9yF2kLmN8pR4sWz',
    description: 'Random id the device chose for its key',
  })
  @IsString()
  @Matches(DEVICE_ID_PATTERN)
  deviceId: string;

  @ApiProperty({ description: 'Base64 of the 32-byte X25519 public key' })
  @IsString()
  publicKey: string;
}
