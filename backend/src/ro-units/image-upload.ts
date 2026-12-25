import { BadRequestException } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import sharp from 'sharp';

export const photoUpload = (fields = 0) =>
  FileInterceptor('photo', { limits: { fileSize: 8000000, files: 1, fields } });

export async function normalizedPhoto(buffer: Buffer, maxSide: number) {
  try {
    const image = sharp(buffer, { limitInputPixels: 25000000, failOn: 'warning' });
    if (!['jpeg', 'png', 'webp'].includes((await image.metadata()).format)) throw new Error();
    return await image
      .rotate()
      .resize(maxSide, maxSide, { fit: 'inside', withoutEnlargement: true })
      .jpeg({ quality: 80 })
      .toBuffer();
  } catch {
    throw new BadRequestException('Invalid image');
  }
}
