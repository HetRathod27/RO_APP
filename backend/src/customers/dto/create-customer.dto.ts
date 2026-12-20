import { Transform } from 'class-transformer';
import { MaxLength, IsIn, IsUUID } from 'class-validator';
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
  @IsOptional() @IsString() @MaxLength(120) referrerName?: string;
  @IsOptional() @IsString() @MaxLength(500) referenceNotes?: string;

  @IsOptional() @IsString() city?: string;
  @IsOptional() @IsString() email?: string;
  @IsOptional() @IsString() pincode?: string;

  @ApiProperty({ example: 'Ramesh Patel' })
  @IsString()
  @IsNotEmpty({ message: 'Customer name is required' })
  name: string;

  @ApiProperty({
    example: '9876543210',
    description: '10-digit Indian mobile number (D-022)',
  })
  @IsString()
  @Transform(({ value }: { value: unknown }) =>
    typeof value === 'string' ? value.replace(/[\s-]/g, '').replace(/^(\+91|0)/, '') : value,
  )
  @Matches(/^[6-9]\d{9}$/, {
    message: 'Phone must be a valid 10-digit Indian mobile number starting with 6-9',
  })
  phone: string;

  @ApiPropertyOptional({ example: 'B-204, Shanti Heights, Satellite, Ahmedabad' })
  @IsOptional()
  @IsString()
  address?: string;

  @ApiPropertyOptional({ example: 'Prefers morning service visits' })
  @IsOptional()
  @IsString()
  notes?: string;
}
