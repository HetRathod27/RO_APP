import { IsEmail, IsNotEmpty, IsOptional, IsString, MinLength } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateTechnicianDto {
  @ApiProperty({ example: 'technician@example.com' })
  @IsEmail({}, { message: 'Must be a valid email address' })
  email: string;

  @ApiProperty({ example: 'Suresh Kumar' })
  @IsString()
  @IsNotEmpty({ message: 'Technician name is required' })
  name: string;

  @ApiProperty({ example: 'TechSecurePass123!', minLength: 8 })
  @IsString()
  @MinLength(8, { message: 'Password must be at least 8 characters long' })
  password: string;

  @ApiPropertyOptional({ example: '9825012345' })
  @IsOptional()
  @IsString()
  phone?: string;
}
