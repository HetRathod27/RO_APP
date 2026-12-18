import { IsNotEmpty, IsString } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';

export class UpdateBusinessDto {
  @ApiProperty({ example: 'PureAqua Services Private Limited' })
  @IsString()
  @IsNotEmpty({ message: 'Business name is required' })
  name: string;
}
