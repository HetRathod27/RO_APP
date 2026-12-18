import { IsEnum, IsOptional, IsUUID } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';
import { AMCContractStatus } from '@prisma/client';
import { PaginationQueryDto } from '../../common/dto/pagination.dto';

export class AMCQueryDto extends PaginationQueryDto {
  @ApiPropertyOptional({ enum: AMCContractStatus })
  @IsOptional()
  @IsEnum(AMCContractStatus)
  status?: AMCContractStatus;

  @ApiPropertyOptional({ description: 'Filter by customer ID' })
  @IsOptional()
  @IsUUID('4')
  customerId?: string;
}
