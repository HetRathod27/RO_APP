import { IsOptional, IsInt, IsNotEmpty, IsUUID, Min } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';

export class UseJobPartDto {
  @IsOptional() @IsUUID('4') requestId?: string;
  @ApiProperty({ description: 'ID of the inventory item consumed' })
  @IsUUID('4', { message: 'inventoryItemId must be a valid UUID' })
  @IsNotEmpty()
  inventoryItemId: string;

  @ApiProperty({ example: 1, minimum: 1, description: 'Quantity of parts consumed' })
  @IsInt()
  @Min(1, { message: 'Quantity used must be at least 1' })
  quantityUsed: number;
}
