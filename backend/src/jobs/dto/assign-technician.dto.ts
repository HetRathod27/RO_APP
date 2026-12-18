import { IsNotEmpty, IsUUID } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';

export class AssignTechnicianDto {
  @ApiProperty({ description: 'BusinessMembership ID of the technician to assign' })
  @IsUUID('4', { message: 'Technician membership ID must be a valid UUID' })
  @IsNotEmpty()
  technicianMembershipId: string;
}
