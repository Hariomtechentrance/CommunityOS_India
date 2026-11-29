import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, MaxLength } from 'class-validator';
import { IsMediaUrl } from '../../common/validators/is-media-url';

export class CreateReelDto {
  @ApiProperty({ example: 'https://media.example.com/videos/u1/reel.mp4' })
  @IsMediaUrl()
  videoUrl: string;

  @ApiPropertyOptional({ example: 'Sunday morning at the park!' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  caption?: string;

  @ApiPropertyOptional({
    description: 'Your own SHOP-kind AreaPost to "shop this reel" to',
  })
  @IsOptional()
  @IsString()
  linkedAreaPostId?: string;
}
