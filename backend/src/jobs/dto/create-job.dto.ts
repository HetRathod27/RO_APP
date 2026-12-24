import { IsBoolean, IsDateString, IsNotEmpty, IsOptional, IsString, IsUUID } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateJobDto {
  @ApiProperty({ description: 'ID of the customer requesting the service' })
  @IsUUID('4', { message: 'Customer ID must be a valid UUID' })
  @IsNotEmpty()
  customerId: string;

  @IsOptional()
  @IsUUID('4')
  installationAddressId?: string;

  @ApiPropertyOptional({ description: 'Optional RO unit ID' })
  @IsOptional()
  @IsUUID('4')
  roUnitId?: string;

  @ApiPropertyOptional({ example: 'FILTER_REPLACEMENT', default: 'SERVICE' })
  @IsOptional()
  @IsString()
  serviceType?: string;

  @ApiProperty({ example: 'Low water flow and TDS reading is above 350 ppm' })
  @IsString()
  @IsNotEmpty({ message: 'Issue description is required' })
  issueDescription: string;

  @ApiPropertyOptional({ example: '2026-10-28T10:00:00.000Z' })
  @IsOptional()
  @IsDateString()
  scheduledAt?: string;

  @ApiPropertyOptional({ description: 'Technician BusinessMembership ID' })
  @IsOptional()
  @IsUUID('4')
  assignedTechnicianId?: string;

  @ApiPropertyOptional({ default: false, description: 'Mark job as AMC covered (D-018)' })
  @IsOptional()
  @IsBoolean()
  amcCovered?: boolean;

  @ApiPropertyOptional({ description: 'AMC Contract ID if amcCovered is true' })
  @IsOptional()
  @IsUUID('4')
  amcContractId?: string;
}
