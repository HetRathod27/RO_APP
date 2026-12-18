import { Module } from '@nestjs/common';
import { AMCService } from './amc.service';
import { AMCController } from './amc.controller';

@Module({
  controllers: [AMCController],
  providers: [AMCService],
  exports: [AMCService],
})
export class AMCModule {}
