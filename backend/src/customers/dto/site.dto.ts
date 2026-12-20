import {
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
  @IsString() @Matches(/\S/) @MaxLength(500) lines: string;
  @IsOptional() @IsString() @MaxLength(100) label?: string;
  @IsOptional() @IsString() @MaxLength(100) area?: string;
  @IsOptional() @IsString() @MaxLength(100) city?: string;
  @IsOptional() @Matches(/^\d{6}$/) pincode?: string;
}
export class CoordinatesDto {
  @IsNumber() @IsLatitude() latitude: number;
  @IsNumber() @IsLongitude() longitude: number;
  @IsOptional() @IsNumber() @Min(0) accuracyMeters?: number;
}
