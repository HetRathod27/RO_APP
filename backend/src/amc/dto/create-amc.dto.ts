import {
  IsDateString,
  Max,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
  Min,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateAMCContractDto {
  @IsOptional() @IsInt() @Min(0) @Max(Number.MAX_SAFE_INTEGER) amountPaise?: number;
  @ApiProperty({ description: 'ID of the customer for this AMC' })
  @IsUUID('4', { message: 'customerId must be a valid UUID' })
  @IsNotEmpty()
  customerId: string;

  @ApiPropertyOptional({ description: 'Optional RO unit ID covered by this AMC' })
  @IsOptional()
  @IsUUID('4')
  roUnitId?: string;

  @ApiProperty({ example: '2026-11-01T00:00:00.000Z' })
  @IsDateString({}, { message: 'startDate must be a valid ISO-8601 date string' })
  startDate: string;

  @ApiProperty({ example: '2027-10-31T23:59:59.000Z' })
  @IsDateString({}, { message: 'endDate must be a valid ISO-8601 date string' })
  endDate: string;

  @ApiProperty({
    example: 3,
    minimum: 1,
    description: 'Total service visits covered under this contract (D-018)',
  })
  @IsInt()
  @Min(1, { message: 'Total visits allowed must be at least 1' })
  totalVisitsAllowed: number;

  @ApiPropertyOptional({
    example: 'Comprehensive AMC covering 3 routine services and filter replacement',
  })
  @IsOptional()
  @IsString()
  notes?: string;
}
