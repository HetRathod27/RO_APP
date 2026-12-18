import { Max, IsInt, IsNotEmpty, IsOptional, IsString, Min } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateInventoryItemDto {
  @IsOptional() @IsInt() @Min(0) @Max(Number.MAX_SAFE_INTEGER) unitPricePaise?: number;
  @ApiProperty({ example: 'Sediment Filter 5 Micron' })
  @IsString()
  @IsNotEmpty({ message: 'Item name is required' })
  name: string;

  @ApiPropertyOptional({ example: 'FLT-SED-05' })
  @IsOptional()
  @IsString()
  sku?: string;

  @ApiPropertyOptional({ example: 'Filters' })
  @IsOptional()
  @IsString()
  category?: string;

  @ApiPropertyOptional({ example: 'piece', default: 'piece' })
  @IsOptional()
  @IsString()
  unit?: string;

  @ApiPropertyOptional({ example: 10, default: 0 })
  @IsOptional()
  @IsInt()
  @Min(0)
  reorderThreshold?: number = 0;

  @ApiPropertyOptional({ example: 25, default: 0, description: 'Initial stock on hand' })
  @IsOptional()
  @IsInt()
  @Min(0)
  initialStock?: number = 0;
}
