import {
  IsEnum,
  IsInt,
  IsNotEmpty,
  IsUUID,
  IsOptional,
  IsString,
  NotEquals,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { InventoryReasonCode } from '@prisma/client';

export class AdjustStockDto {
  @IsOptional() @IsUUID('4') requestId?: string;
  @ApiProperty({
    example: 10,
    description: 'Quantity delta to apply: positive to add stock, negative to deduct stock',
  })
  @IsInt()
  @NotEquals(0, { message: 'Stock delta must be a non-zero integer' })
  delta: number;

  @ApiProperty({
    enum: InventoryReasonCode,
    example: InventoryReasonCode.PURCHASE_RECEIPT,
    description: 'Mandatory reason code for stock adjustment (D-017)',
  })
  @IsEnum(InventoryReasonCode, { message: 'Valid reasonCode is mandatory' })
  @IsNotEmpty()
  reasonCode: InventoryReasonCode;

  @ApiPropertyOptional({ example: 'Invoice #PR-2026-104 from wholesale distributor' })
  @IsOptional()
  @IsString()
  notes?: string;
}
