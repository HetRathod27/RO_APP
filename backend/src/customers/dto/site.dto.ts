import { optionalPin, optionalText } from './contact-fields';
import { Transform } from 'class-transformer';
import {
  IsUUID,
  IsString,
  IsOptional,
  MaxLength,
  IsLatitude,
  IsLongitude,
  IsNumber,
  Min,
  Matches,
} from 'class-validator';
export class SiteDto {
  @IsOptional() @IsUUID('4') requestId?: string;
  @Transform(({ value }: { value: unknown }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @Matches(/\S/)
  @MaxLength(500)
  lines: string;
  @optionalText(100) label?: string;
  @optionalText(100) area?: string;
  @optionalText(100) city?: string;
  @optionalPin() pincode?: string;
}
export class CoordinatesDto {
  @IsNumber() @IsLatitude() latitude: number;
  @IsNumber() @IsLongitude() longitude: number;
  @IsOptional() @IsNumber() @Min(0) accuracyMeters?: number;
}
