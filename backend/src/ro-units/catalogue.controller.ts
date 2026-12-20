import { Body, Controller, Get, NotFoundException, Post, UseGuards } from '@nestjs/common';
import { IsBoolean, IsOptional, IsUUID, Matches, MaxLength } from 'class-validator';
import { PrismaService } from '../prisma/prisma.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Requires } from '../common/decorators/roles.decorator';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { ProductCategory } from '@prisma/client';

class ModelDto {
  @IsOptional() @IsUUID('4') id?: string;
  @Matches(/\S/) @MaxLength(100) name: string;
  @IsBoolean() active: boolean;
}
const defaults: Record<ProductCategory, string[][]> = {
  RO: [
    ['General cleaning', 'સામાન્ય સફાઈ'],
    ['Tank cleaning', 'ટાંકીની સફાઈ'],
    ['Sediment filter replacement', 'સેડિમેન્ટ ફિલ્ટર બદલ્યું'],
    ['Carbon filter replacement', 'કાર્બન ફિલ્ટર બદલ્યું'],
    ['Membrane replacement', 'મેમ્બ્રેન બદલ્યું'],
    ['Pump replacement', 'પંપ બદલ્યો'],
    ['SMPS replacement', 'એસએમપીએસ બદલ્યું'],
    ['TDS adjustment', 'ટીડીએસ ગોઠવ્યું'],
    ['Leakage repair', 'લીકેજ રિપેર'],
    ['Pipe replacement', 'પાઇપ બદલ્યો'],
  ],
  SOLAR: [
    ['Tube replacement', 'ટ્યુબ બદલી'],
    ['Tank cleaning', 'ટાંકીની સફાઈ'],
    ['Leakage repair', 'લીકેજ રિપેર'],
    ['Pipe replacement', 'પાઇપ બદલ્યો'],
    ['General maintenance', 'સામાન્ય જાળવણી'],
  ],
  GEYSER: [
    ['Heating element replacement', 'હીટિંગ એલિમેન્ટ બદલ્યું'],
    ['Thermostat repair', 'થર્મોસ્ટેટ રિપેર'],
    ['Gas burner servicing', 'ગેસ બર્નર સર્વિસ'],
    ['Leakage repair', 'લીકેજ રિપેર'],
    ['General maintenance', 'સામાન્ય જાળવણી'],
  ],
};
@Controller('catalogue')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@Requires('settings.manage')
export class CatalogueController {
  constructor(private db: PrismaService) {}
  @Get('models')
  models(@CurrentUser('businessId') businessId: string) {
    return this.db.roModel.findMany({ where: { businessId }, orderBy: { name: 'asc' } });
  }
  @Post('models')
  async model(@CurrentUser('businessId') businessId: string, @Body() dto: ModelDto) {
    const data = { name: dto.name.trim(), active: dto.active };
    if (!dto.id) return this.db.roModel.create({ data: { ...data, businessId } });
    const result = await this.db.roModel.updateMany({ where: { businessId, id: dto.id }, data });
    if (!result.count) throw new NotFoundException();
    return result;
  }
  @Get('activities')
  activities(@CurrentUser('businessId') businessId: string) {
    return this.db.serviceActivity.findMany({
      where: { businessId },
      orderBy: [{ category: 'asc' }, { sortOrder: 'asc' }, { name: 'asc' }],
    });
  }
  @Post('defaults')
  preset(@CurrentUser('businessId') businessId: string) {
    return this.db.serviceActivity.createMany({
      data: Object.values(ProductCategory).flatMap((category) =>
        defaults[category].map(([name, nameGu], sortOrder) => ({
          businessId,
          category,
          name,
          nameGu,
          sortOrder,
        })),
      ),
      skipDuplicates: true,
    });
  }
}
