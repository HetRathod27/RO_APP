import {
  IsBoolean,
  IsDateString,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Min,
} from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';

export class UpdateROUnitDto {
  @IsOptional() @IsUUID('4') addressId?: string;
  @IsOptional() @IsUUID('4') roModelId?: string;
  @IsOptional() @IsString() color?: string;
  @IsOptional() @IsInt() @Min(1) capacityLitres?: number;
  @IsOptional() @IsIn(['ELECTRIC', 'GAS']) geyserType?: string;
  @IsOptional() @IsIn(['ACTIVE', 'INACTIVE']) status?: 'ACTIVE' | 'INACTIVE';
  @IsOptional() @IsString() address?: string;

  @ApiPropertyOptional({ example: 'Kent' })
  @IsOptional()
  @IsString()
  brand?: string;

  @ApiPropertyOptional({ example: 'Grand Plus RO+UV+UF' })
  @IsOptional()
  @IsString()
  model?: string;

  @ApiPropertyOptional({ example: 'KT-2024-8849' })
  @IsOptional()
  @IsString()
  serialNumber?: string;

  @ApiPropertyOptional({ example: '2024-03-15T00:00:00.000Z' })
  @IsOptional()
  @IsDateString()
  installationDate?: string;

  @ApiPropertyOptional({ example: 'Under-sink with 10L tank' })
  @IsOptional()
  @IsString()
  notes?: string;

  @ApiPropertyOptional({ example: false })
  @IsOptional()
  @IsBoolean()
  isArchived?: boolean;
}
