import {
  IsEnum,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
  NotEquals,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { PaymentMethod, PaymentType } from '@prisma/client';

export class RecordPaymentDto {
  @IsOptional() @IsUUID('4') requestId?: string;
  @ApiPropertyOptional({ enum: ['RECEIPT', 'REFUND', 'CORRECTION'] })
  @IsOptional()
  @IsEnum(PaymentType)
  type?: PaymentType;
  @ApiProperty({
    example: 180000,
    description:
      'Amount in paise. Positive for payment received; negative for refund/correction (D-020, D-021)',
  })
  @IsInt()
  @NotEquals(0, { message: 'Payment amount must be a non-zero integer in paise' })
  amountPaise: number;

  @ApiProperty({ enum: PaymentMethod, example: PaymentMethod.UPI })
  @IsEnum(PaymentMethod, { message: 'Valid payment method is required' })
  @IsNotEmpty()
  method: PaymentMethod;

  @ApiPropertyOptional({ example: 'UPI-TXN-9988112233' })
  @IsOptional()
  @IsString()
  referenceNumber?: string;

  @ApiPropertyOptional({
    description:
      'ID of original payment being corrected/refunded; mandatory when amountPaise is negative (D-021)',
  })
  @IsOptional()
  @IsUUID('4')
  referencePaymentId?: string;

  @ApiPropertyOptional({ example: 'Received via Google Pay' })
  @IsOptional()
  @IsString()
  notes?: string;
}
