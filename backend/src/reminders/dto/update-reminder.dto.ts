import { IsEnum, IsOptional, IsString } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';
import { ReminderStatus } from '@prisma/client';

export class UpdateReminderDto {
  @ApiPropertyOptional({ enum: ReminderStatus, example: ReminderStatus.COMPLETED })
  @IsOptional()
  @IsEnum(ReminderStatus)
  status?: ReminderStatus;

  @ApiPropertyOptional({ example: 'Completed follow-up call, customer confirmed water is sweet' })
  @IsOptional()
  @IsString()
  description?: string;
}
