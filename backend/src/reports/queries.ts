import { Type } from 'class-transformer';
import {
  IsDateString,
  Matches,
  IsIn,
  IsInt,
  IsNumber,
  Min,
  Max,
  IsOptional,
} from 'class-validator';
export class NearbyDto {
  @Type(() => Number) @IsNumber() @Min(-90) @Max(90) latitude: number;
  @Type(() => Number) @IsNumber() @Min(-180) @Max(180) longitude: number;
  @Type(() => Number) @IsNumber() @Min(0.01) @Max(500) radius: number;
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(100000) page = 1;
  @IsOptional() @IsIn(['all', '3', '6', '12', 'pending', 'amc', 'never']) filter = 'all';
}
export class RangeDto {
  @IsDateString({ strict: true }) @Matches(/^\d{4}-\d{2}-\d{2}$/) from: string;
  @IsDateString({ strict: true }) @Matches(/^\d{4}-\d{2}-\d{2}$/) to: string;
}
