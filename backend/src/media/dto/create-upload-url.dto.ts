import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';
import {
  MEDIA_KINDS,
  MEDIA_PURPOSES,
  type MediaKind,
  type MediaPurpose,
} from '../r2-storage.service';

export class CreateUploadUrlDto {
  @ApiProperty({ enum: MEDIA_KINDS, example: 'video' })
  @IsIn(MEDIA_KINDS)
  kind: MediaKind;

  @ApiProperty({ example: 'video/mp4' })
  @IsString()
  @MaxLength(100)
  contentType: string;

  @ApiProperty({
    description: 'Exact byte size of the file to upload',
    example: 18_400_000,
  })
  @IsInt()
  @Min(1)
  size: number;

  @ApiPropertyOptional({
    description:
      'Videos only: exact byte size of the JPEG poster frame to upload alongside',
    example: 65_000,
  })
  @IsOptional()
  @IsInt()
  @Min(1)
  thumbnailSize?: number;

  @ApiPropertyOptional({
    enum: MEDIA_PURPOSES,
    description:
      'Set for short-lived media (stories) so it lands under a prefix an R2 lifecycle rule auto-deletes',
  })
  @IsOptional()
  @IsIn(MEDIA_PURPOSES)
  purpose?: MediaPurpose;
}
