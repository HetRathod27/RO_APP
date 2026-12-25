import { CatalogueController } from './catalogue.controller';
import { StorageService } from './storage.service';
import { PhotosController } from './photos.controller';
import { Module } from '@nestjs/common';
import { ROUnitsService } from './ro-units.service';
import { ROUnitsController } from './ro-units.controller';

@Module({
  controllers: [CatalogueController, ROUnitsController, PhotosController],
  providers: [ROUnitsService, StorageService],
  exports: [ROUnitsService, StorageService],
})
export class ROUnitsModule {}
