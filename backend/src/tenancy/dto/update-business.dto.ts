import { IsOptional, Matches, MaxLength, ValidateIf, IsString } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';

export class UpdateBusinessDto {
  @IsOptional() @Matches(/^[a-zA-Z0-9._-]{2,128}@[a-zA-Z0-9.-]{2,64}$/) upiId?: string;
  @IsOptional() @IsString() @MaxLength(90) payee?: string;
  @IsOptional()
  @Matches(
    /^https:\/\/(?:www\.)?(?:google\.com|g\.page|maps\.app\.goo\.gl|search\.google\.com|maps\.google\.com)\/[^\s]+$/i,
  )
  @MaxLength(500)
  reviewUrl?: string;
  @IsOptional() @IsString() @MaxLength(350) address?: string;
  @IsOptional() @IsString() @MaxLength(90) phones?: string;
  @IsOptional() @IsString() @MaxLength(90) signature?: string;
  @IsOptional() @IsString() @MaxLength(900) terms?: string;
  @ApiPropertyOptional({ example: 'PureAqua Services Private Limited' })
  @ValidateIf((_, value) => value !== undefined)
  @IsString()
  @Matches(/\S/, { message: 'Business name is required' })
  name?: string;
}
