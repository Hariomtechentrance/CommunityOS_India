import { ApiProperty } from '@nestjs/swagger';
import { IsMediaUrl } from '../../common/validators/is-media-url';

export class UpdateAvatarDto {
  @ApiProperty({ example: 'https://media.example.com/images/u1/avatar.jpg' })
  @IsMediaUrl()
  avatarUrl: string;
}
