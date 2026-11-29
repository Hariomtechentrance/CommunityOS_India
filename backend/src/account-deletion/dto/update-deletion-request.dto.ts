import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { DeletionRequestStatus } from '@prisma/client';
import { IsEnum, IsOptional, IsString, MaxLength } from 'class-validator';

export class UpdateDeletionRequestDto {
  @ApiProperty({ enum: DeletionRequestStatus })
  @IsEnum(DeletionRequestStatus)
  status: DeletionRequestStatus;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  adminNote?: string;
}
