import { IsUUID, IsIn, IsEnum, IsInt, Min, Max } from 'class-validator';
import { PaymentMethod } from '@prisma/client';

export class IncomeDto {
  @IsUUID('4') requestId: string;
  @IsUUID('4') customerId: string;
  @IsUUID('4') jobId: string;
  @IsIn(['ADVANCE', 'SERVICE_INCOME']) type: 'ADVANCE' | 'SERVICE_INCOME';
  @IsEnum(PaymentMethod) method: PaymentMethod;
  @IsInt() @Min(1) @Max(Number.MAX_SAFE_INTEGER) amountPaise: number;
}
