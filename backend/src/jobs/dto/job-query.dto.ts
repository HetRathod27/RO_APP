import { IsIn, IsDateString, IsEnum, IsOptional, IsUUID } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';
import { JobStatus } from '@prisma/client';
import { PaginationQueryDto } from '../../common/dto/pagination.dto';

export class JobQueryDto extends PaginationQueryDto {
  @IsOptional()
  @IsIn(['open'])
  schedule?: 'open';

  @ApiPropertyOptional({ enum: JobStatus })
  @IsOptional()
  @IsEnum(JobStatus)
  status?: JobStatus;

  @ApiPropertyOptional({ description: 'Filter by customer ID' })
  @IsOptional()
  @IsUUID('4')
  customerId?: string;

  @ApiPropertyOptional({ description: 'Filter by assigned technician membership ID' })
  @IsOptional()
  @IsUUID('4')
  technicianId?: string;

  @ApiPropertyOptional({ description: 'Jobs scheduled on or after this ISO date' })
  @IsOptional()
  @IsDateString()
  fromScheduledAt?: string;

  @ApiPropertyOptional({ description: 'Jobs scheduled on or before this ISO date' })
  @IsOptional()
  @IsDateString()
  toScheduledAt?: string;
}
