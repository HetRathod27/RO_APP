import { Type } from 'class-transformer';
import {
  IsIn,
  MaxLength,
  ArrayUnique,
  IsArray,
  ArrayMaxSize,
  ValidateNested,
  IsUUID,
  Matches,
  IsEnum,
  IsOptional,
  IsString,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { JobStatus } from '@prisma/client';

class Replacement {
  @IsIn(['PUMP', 'MEMBRANE', 'ALK_B12', 'SMPS', 'EXTERNAL_FILTER', 'TDS', 'COVER', 'OPENER'])
  type: string;
  @IsString() @MaxLength(90) @Matches(/\S/) identifier: string;
}
export class UpdateJobStatusDto {
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(8)
  @ValidateNested({ each: true })
  @Type(() => Replacement)
  components?: Replacement[];
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(50)
  @ArrayUnique()
  @IsUUID('4', { each: true })
  activityIds?: string[];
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
