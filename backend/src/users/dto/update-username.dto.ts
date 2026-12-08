import { ApiProperty } from '@nestjs/swagger';
import { IsString, MaxLength } from 'class-validator';

export class UpdateUsernameDto {
  @ApiProperty({
    example: 'rahul_vlogs',
    description: 'The new username, with or without a leading @',
  })
  @IsString()
  @MaxLength(40)
  username: string;
}
