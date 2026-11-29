import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsOptional } from 'class-validator';
import { IsMediaUrl } from '../../common/validators/is-media-url';

const STORY_MEDIA_TYPES = ['IMAGE', 'VIDEO'] as const;

export class CreateStoryDto {
  @ApiProperty({ example: 'https://media.example.com/images/u1/story.jpg' })
  @IsMediaUrl()
  mediaUrl: string;

  @ApiProperty({ enum: STORY_MEDIA_TYPES })
  @IsEnum(STORY_MEDIA_TYPES)
  mediaType: (typeof STORY_MEDIA_TYPES)[number];

  @ApiPropertyOptional({
    example: 'https://media.example.com/audio/u1/voice-note.m4a',
    description:
      'Optional background audio clip - only meaningful for IMAGE stories.',
  })
  @IsOptional()
  @IsMediaUrl()
  audioUrl?: string;
}
