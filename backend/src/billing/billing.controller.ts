import { IncomeDto } from './dto/income.dto';
import { Requires } from '../common/decorators/roles.decorator';

import {
  Body,
  Controller,
  Get,
  Param,
  Post,
  Query,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { BillingService } from './billing.service';
import { CreateInvoiceDto } from './dto/create-invoice.dto';
import { RecordPaymentDto } from './dto/record-payment.dto';
import { InvoiceQueryDto } from './dto/invoice-query.dto';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { TenantGuard } from '../common/guards/tenant.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { AuthenticatedUser, CurrentUser } from '../common/decorators/current-user.decorator';
import { BigIntInterceptor } from '../common/interceptors/bigint.interceptor';

@ApiTags('billing')
@Controller('invoices')
@UseGuards(JwtAuthGuard, TenantGuard, RolesGuard)
@UseInterceptors(BigIntInterceptor)
@Requires('billing.create')
@ApiBearerAuth()
export class BillingController {
  constructor(private readonly billingService: BillingService) {}

  @Requires('finance.record')
  @Get('income')
  @ApiOperation({ summary: 'List unallocated recorded income or advance payments' })
  listUnallocatedIncome(
    @CurrentUser('businessId') businessId: string,
    @Query('customerId') customerId?: string,
    @Query('jobId') jobId?: string,
  ) {
    return this.billingService.listUnallocatedIncome(businessId, customerId, jobId);
  }

  @Requires('finance.record')
  @Post('income')
  income(@CurrentUser() user: AuthenticatedUser, @Body() dto: IncomeDto) {
    return this.billingService.income(user.businessId, user.userId, dto);
  }
  @Post()
  @ApiOperation({ summary: 'Create a new service receipt / invoice (D-019, D-020)' })
  @ApiResponse({ status: 201, description: 'Invoice created with sequential receipt number.' })
  createInvoice(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateInvoiceDto) {
    return this.billingService.createInvoice(user.businessId, user.userId, dto);
  }

  @Get()
  @ApiOperation({ summary: 'List invoices / service receipts with pagination and status filters' })
  @ApiResponse({ status: 200, description: 'Returns paginated invoices.' })
  findInvoices(@CurrentUser('businessId') businessId: string, @Query() query: InvoiceQueryDto) {
    return this.billingService.findInvoices(businessId, query);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Get invoice details, line items, and payment history' })
  @ApiResponse({ status: 200, description: 'Returns invoice details.' })
  @ApiResponse({ status: 404, description: 'Invoice not found.' })
  findOneInvoice(@CurrentUser('businessId') businessId: string, @Param('id') invoiceId: string) {
    return this.billingService.findOneInvoice(businessId, invoiceId);
  }

  @Requires('finance.record')
  @Post(':id/payments')
  @ApiOperation({ summary: 'Record a payment or refund/correction on an invoice (D-021)' })
  @ApiResponse({ status: 201, description: 'Payment recorded and invoice status updated.' })
  @ApiResponse({ status: 400, description: 'Payment exceeds balance or invalid refund reference.' })
  recordPayment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') invoiceId: string,
    @Body() dto: RecordPaymentDto,
  ) {
    return this.billingService.recordPayment(user.businessId, invoiceId, user.userId, dto);
  }

  @Get(':id/payments')
  @ApiOperation({ summary: 'Get all payment and refund records for an invoice' })
  @ApiResponse({ status: 200, description: 'Returns payment ledger.' })
  findPayments(@CurrentUser('businessId') businessId: string, @Param('id') invoiceId: string) {
    return this.billingService.findPayments(businessId, invoiceId);
  }
}
