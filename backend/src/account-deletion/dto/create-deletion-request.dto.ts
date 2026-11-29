import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Allow, IsOptional, IsString, MaxLength } from 'class-validator';

/**
 * Sent by the plain HTML form on niikat.com/delete-account (urlencoded) or
 * as JSON. Required-ness and the confirmation box are checked in the service
 * rather than here, so a bad form submission redirects back to the page
 * with a readable message instead of showing raw JSON.
 */
export class CreateDeletionRequestDto {
  @ApiProperty({
    example: '+919876543210',
    description: 'Registered mobile number, email or @username',
  })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  contact?: string;

  @ApiPropertyOptional({ description: 'NIKAT user ID, if known' })
  @IsOptional()
  @IsString()
  @MaxLength(100)
  userId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  reason?: string;

  @ApiProperty({
    description: 'The confirmation checkbox ("on" from a form, or true)',
  })
  @Allow()
  confirm?: unknown;

  /** Hidden honeypot field - real people never fill it in. */
  @Allow()
  website?: unknown;
}
