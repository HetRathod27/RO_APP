import { IsEnum, IsOptional, IsString } from 'class-validator';
import { ApiPropertyOptional } from '@nestjs/swagger';
import { AMCContractStatus } from '@prisma/client';

export class UpdateAMCContractDto {
  @ApiPropertyOptional({ enum: AMCContractStatus, example: AMCContractStatus.ACTIVE })
  @IsOptional()
  @IsEnum(AMCContractStatus)
  status?: AMCContractStatus;

  @ApiPropertyOptional({ example: 'Contract renewed or updated notes' })
  @IsOptional()
  @IsString()
  notes?: string;
}
