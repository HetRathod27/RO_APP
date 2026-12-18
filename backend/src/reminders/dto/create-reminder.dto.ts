import { IsDateString, IsNotEmpty, IsOptional, IsString, IsUUID } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateReminderDto {
  @ApiProperty({ example: 'Follow up on membrane TDS inspection' })
  @IsString()
  @IsNotEmpty({ message: 'Reminder title is required' })
  title: string;

  @ApiPropertyOptional({ example: 'Customer reported slight taste change after filter change' })
  @IsOptional()
  @IsString()
  description?: string;

  @ApiProperty({ example: '2026-11-05T09:00:00.000Z' })
  @IsDateString({}, { message: 'dueDate must be a valid ISO-8601 date string' })
  dueDate: string;

  @ApiPropertyOptional({ description: 'Optional Customer ID' })
  @IsOptional()
  @IsUUID('4')
  customerId?: string;

  @ApiPropertyOptional({ description: 'Optional Service Job ID' })
  @IsOptional()
  @IsUUID('4')
  serviceJobId?: string;
}
