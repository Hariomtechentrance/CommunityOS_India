import { ApiPropertyOptional, ApiProperty } from '@nestjs/swagger';
import { IsOptional, IsString, IsUrl, MinLength } from 'class-validator';
import { IsMediaUrl } from '../../common/validators/is-media-url';

export class UpsertBusinessProfileDto {
  @ApiProperty({ example: 'Satpur Fresh Mart' })
  @IsString()
  @MinLength(2)
  businessName: string;

  @ApiProperty({ example: 'Grocery' })
  @IsString()
  @MinLength(2)
  category: string;

  @ApiPropertyOptional({
    example: 'Fresh vegetables and daily essentials, home delivery available.',
  })
  @IsOptional()
  @IsString()
  description?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsMediaUrl()
  logoUrl?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsMediaUrl()
  coverImageUrl?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUrl({ protocols: ['http', 'https'], require_protocol: true })
  website?: string;
}
