import {
  ArrayMinSize,
  IsArray,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
  Min,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class InvoiceLineItemDto {
  @ApiProperty({ example: 'Complete RO Membrane Replacement (75 GPD)' })
  @IsString()
  @IsNotEmpty({ message: 'Line item description is required' })
  description: string;

  @ApiProperty({ example: 1, minimum: 1 })
  @IsInt()
  @Min(1, { message: 'Quantity must be at least 1' })
  quantity: number;

  @ApiProperty({
    example: 180000,
    description: 'Unit rate in integer paise (1 INR = 100 paise; e.g. 180000 = ₹1800.00) (D-020)',
  })
  @IsInt()
  @Min(0, { message: 'Unit rate in paise must be non-negative' })
  unitRatePaise: number;

  @ApiPropertyOptional({ example: '842121', description: 'Reserved HSN/SAC code for future GST' })
  @IsOptional()
  @IsString()
  hsnSacCode?: string;
}

export class CreateInvoiceDto {
  @IsOptional() @IsInt() @Min(0) discountPaise?: number;
  @IsOptional() @IsUUID('4') requestId?: string;
  @ApiProperty({ description: 'Customer ID for this service receipt' })
  @IsUUID('4', { message: 'customerId must be a valid UUID' })
  @IsNotEmpty()
  customerId: string;

  @ApiPropertyOptional({ description: 'Optional Service Job ID to link this receipt with' })
  @IsOptional()
  @IsUUID('4')
  serviceJobId?: string;

  @ApiPropertyOptional({
    example: 0,
    description: 'Optional flat tax amount in integer paise (D-019)',
    default: 0,
  })
  @IsOptional()
  @IsInt()
  @Min(0)
  taxAmountPaise?: number = 0;

  @ApiPropertyOptional({
    example: 0,
    description: 'Optional tax rate in basis points (e.g. 1800 = 18.00%)',
  })
  @IsOptional()
  @IsInt()
  @Min(0)
  taxPercentBps?: number;

  @ApiProperty({ type: [InvoiceLineItemDto] })
  @IsArray()
  @ArrayMinSize(1, { message: 'Invoice must contain at least one line item' })
  @ValidateNested({ each: true })
  @Type(() => InvoiceLineItemDto)
  lineItems: InvoiceLineItemDto[];

  @ApiPropertyOptional({ description: 'Reserved GSTIN for future statutory GST' })
  @IsOptional()
  @IsString()
  gstin?: string;
}
