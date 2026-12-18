import { IsDateString, IsNotEmpty, IsString } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';

export class RescheduleJobDto {
  @ApiProperty({ example: '2026-10-30T14:30:00.000Z' })
  @IsDateString({}, { message: 'New scheduled date/time must be a valid ISO-8601 date string' })
  newScheduledAt: string;

  @ApiProperty({ example: 'Customer requested afternoon slot due to personal schedule conflict' })
  @IsString()
  @IsNotEmpty({ message: 'Rescheduling reason is mandatory (D-016)' })
  reason: string;
}
