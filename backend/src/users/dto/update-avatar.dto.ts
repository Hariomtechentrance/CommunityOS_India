import { ApiProperty } from '@nestjs/swagger';
import { IsString, MinLength } from 'class-validator';

export class UpdateAvatarDto {
  @ApiProperty({ example: 'https://media.example.com/images/u1/avatar.jpg' })
  @IsString()
  @MinLength(1)
  avatarUrl: string;
}
