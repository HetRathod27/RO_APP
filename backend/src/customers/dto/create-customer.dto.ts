import { Transform } from 'class-transformer';
import { digits, optionalText, optionalPin } from './contact-fields';
import { IsEmail, MaxLength, IsIn, IsUUID } from 'class-validator';
import { IsNotEmpty, IsOptional, IsString, Matches } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateCustomerDto {
  @IsOptional() @IsUUID('4') requestId?: string;
  @IsOptional()
  @IsIn([
    'Instagram',
    'Facebook',
    'YouTube',
    'Google',
    'Existing customer referral',
    'Friend or relative',
    'Walk-in',
    'Advertisement',
    'Other',
  ])
  referenceSource?: string;
  @optionalText(120) referrerName?: string;
  @optionalText(500) referenceNotes?: string;

  @optionalText(100) city?: string;
  @optionalText(254) @IsEmail() email?: string;
  @optionalPin() pincode?: string;

  @ApiProperty({ example: 'Ramesh Patel' })
  @IsString()
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @MaxLength(120)
  @IsNotEmpty({ message: 'Customer name is required' })
  name: string;

  @ApiProperty({
    example: '9876543210',
    description: '10-digit Indian mobile number (D-022)',
  })
  @IsString()
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string'
      ? digits(value)
          .replace(/[\s-]/g, '')
          .replace(/^(\+91|0)/, '')
      : value,
  )
  @Matches(/^[6-9]\d{9}$/, {
    message: 'Phone must be a valid 10-digit Indian mobile number starting with 6-9',
  })
  phone: string;

  @ApiPropertyOptional({ example: 'B-204, Shanti Heights, Satellite, Ahmedabad' })
  @optionalText(500)
  address?: string;

  @ApiPropertyOptional({ example: 'Prefers morning service visits' })
  @optionalText(1000)
  notes?: string;
}
