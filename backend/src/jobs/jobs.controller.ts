import { Body, Controller, Get, Param, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { JobsService } from './jobs.service';
import { CreateJobDto } from './dto/create-job.dto';
import { UpdateJobStatusDto } from './dto/update-job-status.dto';
import { RescheduleJobDto } from './dto/reschedule-job.dto';
import { AssignTechnicianDto } from './dto/assign-technician.dto';
import { JobQueryDto } from './dto/job-query.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { CurrentUser, AuthenticatedUser } from '../common/decorators/current-user.decorator';

@ApiTags('jobs')
@Controller('jobs')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@ApiBearerAuth()
export class JobsController {
  constructor(private readonly jobsService: JobsService) {}

  @Post()
  @ApiOperation({ summary: 'Create and schedule a new service job' })
  @ApiResponse({ status: 201, description: 'Service job created.' })
  create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateJobDto) {
    return this.jobsService.create(user.businessId, user.userId, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List and filter service jobs with pagination' })
  @ApiResponse({ status: 200, description: 'Returns paginated service jobs.' })
  findAll(@CurrentUser('businessId') businessId: string, @Query() query: JobQueryDto) {
    return this.jobsService.findAll(businessId, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get service job details, status history, and schedule history' })
  @ApiResponse({ status: 200, description: 'Returns complete job details.' })
  @ApiResponse({ status: 404, description: 'Job not found.' })
  findOne(@CurrentUser('businessId') businessId: string, @Param('id') jobId: string) {
    return this.jobsService.findOne(businessId, jobId);
  }

  @Patch(':id/status')
  @ApiOperation({ summary: 'Transition job status (D-015, D-016)' })
  @ApiResponse({ status: 200, description: 'Status updated.' })
  @ApiResponse({ status: 400, description: 'Invalid transition or missing mandatory reason.' })
  @ApiResponse({ status: 403, description: 'Forbidden: Owner required for cancellation.' })
  updateStatus(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') jobId: string,
    @Body() dto: UpdateJobStatusDto,
  ) {
    return this.jobsService.updateStatus(user.businessId, jobId, user.userId, user.role, dto);
  }

  @Patch(':id/reschedule')
  @ApiOperation({ summary: 'Set new schedule for a job (Owner only, D-016)' })
  @ApiResponse({ status: 200, description: 'Job rescheduled and returned to SCHEDULED status.' })
  @ApiResponse({ status: 403, description: 'Forbidden: Owner required.' })
  reschedule(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') jobId: string,
    @Body() dto: RescheduleJobDto,
  ) {
    return this.jobsService.reschedule(user.businessId, jobId, user.userId, user.role, dto);
  }

  @Patch(':id/assign')
  @ApiOperation({ summary: 'Assign technician to job (Owner only)' })
  @ApiResponse({ status: 200, description: 'Technician assigned.' })
  @ApiResponse({ status: 403, description: 'Forbidden: Owner required.' })
  assignTechnician(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') jobId: string,
    @Body() dto: AssignTechnicianDto,
  ) {
    return this.jobsService.assignTechnician(user.businessId, jobId, user.userId, user.role, dto);
  }
}
