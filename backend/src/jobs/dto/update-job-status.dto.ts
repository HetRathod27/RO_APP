import { IsEnum, IsOptional, IsString } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { JobStatus } from '@prisma/client';

export class UpdateJobStatusDto {
  @ApiProperty({ enum: JobStatus, example: JobStatus.IN_PROGRESS })
  @IsEnum(JobStatus, { message: 'Invalid target job status' })
  status: JobStatus;

  @ApiPropertyOptional({
    description: 'Mandatory reason when status is CANCELLED or RESCHEDULE_REQUIRED (D-015, D-016)',
  })
  @IsOptional()
  @IsString()
  reason?: string;

  @ApiPropertyOptional({
    example: 'Replaced sediment filter and carbon block. TDS restored to 45 ppm.',
  })
  @IsOptional()
  @IsString()
  completionNotes?: string;
}
