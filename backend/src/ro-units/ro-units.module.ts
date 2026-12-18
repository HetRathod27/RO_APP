import { Module } from '@nestjs/common';
import { ROUnitsService } from './ro-units.service';
import { ROUnitsController } from './ro-units.controller';

@Module({
  controllers: [ROUnitsController],
  providers: [ROUnitsService],
  exports: [ROUnitsService],
})
export class ROUnitsModule {}
