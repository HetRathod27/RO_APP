import {
  IsIn,
  IsInt,
  Min,
  IsDateString,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateROUnitDto {
  @IsOptional() @IsUUID('4') roModelId?: string;
  @IsOptional() @IsUUID('4') addressId?: string;
  @IsOptional() @IsUUID('4') replacesId?: string;
  @IsOptional() @IsIn(['RO', 'SOLAR', 'GEYSER']) category?: 'RO' | 'SOLAR' | 'GEYSER';
  @IsOptional() @IsString() color?: string;
  @IsOptional() @IsInt() @Min(1) capacityLitres?: number;
  @IsOptional() @IsIn(['ELECTRIC', 'GAS']) geyserType?: string;

  @IsOptional() @IsString() address?: string;

  @ApiProperty({ description: 'ID of the customer who owns this purifier' })
  @IsUUID('4', { message: 'Customer ID must be a valid UUID' })
  @IsNotEmpty()
  customerId: string;

  @ApiPropertyOptional({ example: 'Kent' })
  @IsOptional()
  @IsString()
  brand?: string;

  @ApiPropertyOptional({ example: 'Grand Plus RO+UV+UF' })
  @IsOptional()
  @IsString()
  model?: string;

  @ApiPropertyOptional({
    example: 'KT-2024-8849',
    description: 'Optional serial number; unique within business when provided (D-022)',
  })
  @IsOptional()
  @IsString()
  serialNumber?: string;

  @ApiPropertyOptional({ example: '2024-03-15T00:00:00.000Z' })
  @IsOptional()
  @IsDateString()
  installationDate?: string;

  @ApiPropertyOptional({ example: 'Installed under kitchen sink' })
  @IsOptional()
  @IsString()
  notes?: string;
}
