import {
  IsIn,
  Matches,
  IsDateString,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export const reminderCategories = [
  'SERVICE',
  'FILTER',
  'AMC',
  'PAYMENT',
  'INSTALLATION',
  'GENERAL',
];
export class CreateReminderDto {
  @IsOptional() @IsIn(reminderCategories) category?: string;
  @IsOptional() @IsUUID('4') productId?: string;
  @IsOptional() @IsUUID('4') addressId?: string;
  @ApiProperty({ example: 'Follow up on membrane TDS inspection' })
  @IsString()
  @IsNotEmpty({ message: 'Reminder title is required' })
  @Matches(/\S/)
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
