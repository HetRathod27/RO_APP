import { randomUUID } from 'node:crypto';
import { StorageService } from './storage.service';
import { Transform } from 'class-transformer';
import { RequestLimitGuard } from '../common/guards/request-limit.guard';
import { normalizedPhoto, photoUpload } from './image-upload';
import {
  UploadedFile,
  UseInterceptors,
  BadRequestException,
  Body,
  Controller,
  Get,
  NotFoundException,
  Post,
  UseGuards,
} from '@nestjs/common';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsEnum,
  IsBoolean,
  IsOptional,
  IsUUID,
  Matches,
  MaxLength,
} from 'class-validator';
import { PrismaService } from '../prisma/prisma.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Requires } from '../common/decorators/roles.decorator';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { ProductCategory } from '@prisma/client';

class ActivityOrderDto {
  @IsEnum(ProductCategory) category: ProductCategory;
  @IsArray()
  @ArrayUnique()
  @ArrayMinSize(2)
  @ArrayMaxSize(500)
  @IsUUID('4', { each: true })
  ids: string[];
}
class ModelDto {
  @IsOptional() @IsUUID('4') id?: string;
  @Matches(/\S/) @MaxLength(100) name: string;
  @Transform(({ value }: { value: unknown }) =>
    value === 'true' ? true : value === 'false' ? false : value,
  )
  @IsBoolean()
  active: boolean;
  @IsOptional() @IsBoolean() removeImage?: boolean;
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
  constructor(
    private db: PrismaService,
    private storage: StorageService,
  ) {}
  @Get('models')
  async models(@CurrentUser('businessId') businessId: string) {
    return this.storage.withPreviews(
      businessId,
      await this.db.roModel.findMany({ where: { businessId }, orderBy: { name: 'asc' } }),
    );
  }
  @Post('models')
  @UseGuards(RequestLimitGuard)
  @UseInterceptors(photoUpload(3))
  async model(
    @CurrentUser('businessId') businessId: string,
    @Body() dto: ModelDto,
    @UploadedFile() file?: { buffer: Buffer },
  ) {
    if (dto.removeImage && (!dto.id || file)) throw new BadRequestException('Invalid image change');
    // Store only a bounded, metadata-free preview with the model, never a ProductPhoto.
    const bytes = file ? await normalizedPhoto(file.buffer, 192) : null;
    const referenceThumbnail = bytes
      ? 'feed-' + randomUUID() + '-thumb.jpg'
      : dto.removeImage
        ? null
        : undefined;
    if (bytes && referenceThumbnail) await this.storage.put(businessId, referenceThumbnail, bytes);
    const data = { name: dto.name.trim(), active: dto.active, referenceThumbnail };
    if (!dto.id) {
      const row = await this.db.roModel.create({ data: { ...data, businessId } });
      return { ...row, referenceThumbnail: bytes?.toString('base64') ?? null };
    }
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
  @Post('activities/order')
  async reorder(@CurrentUser('businessId') businessId: string, @Body() dto: ActivityOrderDto) {
    return this.db.$transaction(async (tx) => {
      const rows = await tx.serviceActivity.findMany({
        where: { businessId, category: dto.category },
        select: { id: true },
      });
      const positions = new Map(dto.ids.map((id, i) => [id, i]));
      if (rows.length !== dto.ids.length || rows.some((row) => !positions.has(row.id)))
        throw new NotFoundException('Refresh activities');
      for (const id of [...dto.ids].sort()) {
        await tx.serviceActivity.update({
          where: { id, businessId, category: dto.category },
          data: { sortOrder: positions.get(id) },
        });
      }
      return { count: rows.length };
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
