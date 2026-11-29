import { ApiProperty } from '@nestjs/swagger';
import { ReportReason } from '@prisma/client';
import { IsEnum, IsOptional, IsString, MaxLength } from 'class-validator';

/** Exactly one target must be set - checked in ReportsService.create. */
export class CreateReportDto {
  @ApiProperty({ required: false, description: 'Report an account' })
  @IsOptional()
  @IsString()
  userId?: string;

  @ApiProperty({ required: false, description: 'Report a post' })
  @IsOptional()
  @IsString()
  postId?: string;

  @ApiProperty({ required: false, description: 'Report a reel' })
  @IsOptional()
  @IsString()
  reelId?: string;

  @ApiProperty({ required: false, description: 'Report a story' })
  @IsOptional()
  @IsString()
  storyId?: string;

  @ApiProperty({ required: false, description: 'Report a comment on a post' })
  @IsOptional()
  @IsString()
  commentId?: string;

  @ApiProperty({ required: false, description: 'Report a comment on a reel' })
  @IsOptional()
  @IsString()
  reelCommentId?: string;

  @ApiProperty({ enum: ReportReason })
  @IsEnum(ReportReason)
  reason: ReportReason;

  @ApiProperty({ required: false })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  details?: string;
}
