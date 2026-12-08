import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsEnum,
  IsObject,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';

const MESSAGE_KINDS = ['TEXT', 'STICKER'] as const;

export class SendMessageDto {
  @ApiProperty({ example: 'cmr7i089c0003g1mpcqqdhivx' })
  @IsString()
  toUserId: string;

  @ApiPropertyOptional({
    example: 'Hi, is the maid position still open?',
    description:
      'Plain text - only accepted while the recipient has no encryption key yet. Leave out when sending `e2e`.',
  })
  @IsOptional()
  @IsString()
  @MaxLength(4000)
  body?: string;

  @ApiPropertyOptional({
    description:
      'End-to-end encrypted message (see messages/e2e.ts). The server stores it as-is and cannot read it.',
  })
  @IsOptional()
  @IsObject()
  e2e?: Record<string, unknown>;

  @ApiPropertyOptional({ enum: MESSAGE_KINDS, default: 'TEXT' })
  @IsOptional()
  @IsEnum(MESSAGE_KINDS)
  kind?: (typeof MESSAGE_KINDS)[number];
}
