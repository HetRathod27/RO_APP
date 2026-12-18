import { IsDateString, IsNotEmpty, IsEnum, IsOptional, IsString } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';
import { ReminderStatus } from '@prisma/client';

export class UpdateReminderDto {
  @IsOptional() @IsDateString() dueDate?: string;
  @IsOptional() @IsString() @IsNotEmpty() title?: string;
  @ApiPropertyOptional({ enum: ReminderStatus, example: ReminderStatus.COMPLETED })
  @IsOptional()
  @IsEnum(ReminderStatus)
  status?: ReminderStatus;

  @ApiPropertyOptional({ example: 'Completed follow-up call, customer confirmed water is sweet' })
  @IsOptional()
  @IsString()
  description?: string;
}
