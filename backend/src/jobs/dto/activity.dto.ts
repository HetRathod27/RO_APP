import { IsBoolean, IsEnum, IsInt, IsOptional, IsUUID, Matches, MaxLength } from 'class-validator';
import { ProductCategory } from '@prisma/client';
export class ActivityDto {
  @IsOptional() @IsUUID('4') id?: string;
  @IsEnum(ProductCategory) category: ProductCategory;
  @Matches(/\S/) @MaxLength(100) name: string;
  @Matches(/\S/) @MaxLength(100) nameGu: string;
  @IsBoolean() active: boolean;
  @IsInt() sortOrder: number;
}
