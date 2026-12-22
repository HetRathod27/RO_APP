import {
  BadRequestException,
  ConflictException,
  Controller,
  Get,
  Header,
  NotFoundException,
  Param,
  ParseUUIDPipe,
  Post,
  Delete,
  StreamableFile,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import sharp from 'sharp';
import { randomUUID, createHash } from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Requires } from '../common/decorators/roles.decorator';
import { AuthenticatedUser, CurrentUser } from '../common/decorators/current-user.decorator';
import { StorageService } from './storage.service';
import { RequestLimitGuard } from '../common/guards/request-limit.guard';

@Controller('products/:productId/photos')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@Requires('photos.upload')
export class PhotosController {
  constructor(
    private db: PrismaService,
    private storage: StorageService,
  ) {}
  private async scope(user: AuthenticatedUser, productId: string) {
    const businessId = user.businessId;
    const product = await this.db.rOUnit.findFirst({
      where: {
        id: productId,
        businessId,
        ...(user.role === 'TECHNICIAN'
          ? { serviceJobs: { some: { businessId, assignedTechnician: { userId: user.userId } } } }
          : {}),
      },
    });
    if (!product) throw new NotFoundException();
    return { businessId, productId };
  }
  @Get()
  async list(@CurrentUser() user: AuthenticatedUser, @Param('productId') productId: string) {
    const scope = await this.scope(user, productId);
    return this.db.productPhoto.findMany({
      where: { ...scope, status: 'READY' },
      select: { id: true, isPrimary: true, sizeBytes: true },
      orderBy: { createdAt: 'asc' },
    });
  }
  @Post(':uploadId')
  @UseGuards(RequestLimitGuard)
  @UseInterceptors(FileInterceptor('photo', { limits: { fileSize: 8000000, files: 1, fields: 0 } }))
  async upload(
    @CurrentUser() user: AuthenticatedUser,
    @Param('productId') productId: string,
    @Param('uploadId', new ParseUUIDPipe({ version: '4' })) id: string,
    @UploadedFile() file?: { buffer: Buffer },
  ) {
    const scope = await this.scope(user, productId);
    if (!file) throw new BadRequestException();
    let full: Buffer, thumb: Buffer;
    try {
      const image = sharp(file.buffer, { limitInputPixels: 25000000, failOn: 'warning' });
      if (!['jpeg', 'png', 'webp'].includes((await image.metadata()).format)) throw new Error();
      full = await image
        .rotate()
        .resize(1600, 1600, { fit: 'inside', withoutEnlargement: true })
        .jpeg({ quality: 80 })
        .toBuffer();
      thumb = await sharp(full)
        .resize(320, 320, { fit: 'inside', withoutEnlargement: true })
        .jpeg()
        .toBuffer();
    } catch {
      throw new BadRequestException('Invalid image');
    }
    const checksum = createHash('sha256').update(full).digest('hex');
    const key = randomUUID();
    const row = await this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM ro_units WHERE business_id=${scope.businessId} AND id=${productId} FOR UPDATE`;
      const exists = await tx.productPhoto.findFirst({
        where: { ...scope, OR: [{ id }, { checksum }] },
      });
      if (exists) {
        if (!['PENDING', 'READY'].includes(exists.status) || exists.checksum !== checksum)
          throw new ConflictException();
        return exists;
      }
      const count = await tx.productPhoto.count({
        where: { ...scope, status: { in: ['PENDING', 'READY'] } },
      });
      if (count >= 12) throw new BadRequestException('Photo limit reached');
      return tx.productPhoto.create({
        data: {
          ...scope,
          id,
          checksum,
          status: 'PENDING',
          isPrimary: count === 0,
          storageKey: key + '.jpg',
          thumbKey: key + '-thumb.jpg',
          sizeBytes: full.length,
          uploadedBy: user.userId,
        },
      });
    });
    if (row.status === 'READY') return { id: row.id };
    // Retry the same reserved pair, including an interruption between the two writes.
    await this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM ro_units WHERE business_id=${scope.businessId} AND id=${productId} FOR UPDATE`;
      const current = await tx.productPhoto.findFirst({ where: { ...scope, id: row.id } });
      if (current?.status === 'READY') return;
      if (current?.status !== 'PENDING') throw new ConflictException();
      await this.storage.put(scope.businessId, row.storageKey, full);
      await this.storage.put(scope.businessId, row.thumbKey, thumb);
      await tx.productPhoto.update({
        where: { ...scope, id: row.id, status: 'PENDING' },
        data: { status: 'READY' },
      });
    });
    return { id: row.id };
  }
  @Post(':id/primary')
  @Requires('photos.delete')
  async primary(
    @CurrentUser() user: AuthenticatedUser,
    @Param('productId') productId: string,
    @Param('id') id: string,
  ) {
    const scope = await this.scope(user, productId);
    return this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM ro_units WHERE business_id=${scope.businessId} AND id=${productId} FOR UPDATE`;
      await tx.productPhoto.updateMany({
        where: { ...scope, isPrimary: true },
        data: { isPrimary: false },
      });
      const result = await tx.productPhoto.updateMany({
        where: { ...scope, id, status: 'READY' },
        data: { isPrimary: true },
      });
      if (!result.count) throw new NotFoundException();
      return { id };
    });
  }
  @Get(':id/:size')
  @Header('Cache-Control', 'private, no-store')
  async download(
    @CurrentUser() user: AuthenticatedUser,
    @Param('productId') productId: string,
    @Param('id') id: string,
    @Param('size') size: string,
  ) {
    const scope = await this.scope(user, productId);
    const row = await this.db.productPhoto.findFirst({ where: { ...scope, id, status: 'READY' } });
    if (!row || !['thumb', 'full'].includes(size)) throw new NotFoundException();
    return new StreamableFile(
      await this.storage.get(scope.businessId, size === 'thumb' ? row.thumbKey : row.storageKey),
      { type: 'image/jpeg' },
    );
  }
  @Delete(':id')
  @Requires('photos.delete')
  async remove(
    @CurrentUser() user: AuthenticatedUser,
    @Param('productId') productId: string,
    @Param('id') id: string,
  ) {
    const scope = await this.scope(user, productId);
    const result = await this.db.productPhoto.updateMany({
      where: { ...scope, id, status: 'READY' },
      data: { status: 'REMOVED', isPrimary: false, checksum: 'removed:' + id },
    });
    if (!result.count) throw new NotFoundException();
    return result;
  }
}
