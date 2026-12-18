import { Roles } from '../common/decorators/roles.decorator';
import { Role } from '@prisma/client';
import { Body, Controller, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiQuery, ApiResponse, ApiTags } from '@nestjs/swagger';
import { RemindersService } from './reminders.service';
import { CreateReminderDto } from './dto/create-reminder.dto';
import { UpdateReminderDto } from './dto/update-reminder.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { ReminderStatus } from '@prisma/client';

@ApiTags('reminders')
@Controller('reminders')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@Roles(Role.OWNER)
@ApiBearerAuth()
export class RemindersController {
  constructor(private readonly remindersService: RemindersService) {}

  @Post()
  @ApiOperation({ summary: 'Create an operational reminder' })
  @ApiResponse({ status: 201, description: 'Reminder created.' })
  create(@CurrentUser('businessId') businessId: string, @Body() dto: CreateReminderDto) {
    return this.remindersService.create(businessId, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List reminders ordered by due date' })
  @ApiQuery({ name: 'status', enum: ReminderStatus, required: false })
  findAll(@CurrentUser('businessId') businessId: string, @Query('status') status?: ReminderStatus) {
    return this.remindersService.findAll(businessId, status);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get reminder details' })
  @ApiResponse({ status: 200, description: 'Returns reminder details.' })
  @ApiResponse({ status: 404, description: 'Reminder not found.' })
  findOne(@CurrentUser('businessId') businessId: string, @Param('id') reminderId: string) {
    return this.remindersService.findOne(businessId, reminderId);
  }

  @Patch(':id')
  @ApiOperation({ summary: 'Update reminder status (COMPLETED / DISMISSED)' })
  @ApiResponse({ status: 200, description: 'Reminder updated.' })
  @ApiResponse({ status: 404, description: 'Reminder not found.' })
  update(
    @CurrentUser('businessId') businessId: string,
    @Param('id') reminderId: string,
    @Body() dto: UpdateReminderDto,
  ) {
    return this.remindersService.update(businessId, reminderId, dto);
  }
}
