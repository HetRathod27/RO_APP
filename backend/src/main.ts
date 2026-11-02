import 'dotenv/config';
import { NestFactory } from '@nestjs/core';
import { ValidationPipe } from '@nestjs/common';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { AppModule } from './app.module';
import { HttpExceptionFilter } from './common/filters/http-exception.filter';
import { AllExceptionsFilter } from './common/filters/all-exceptions.filter';
import { BigIntInterceptor } from './common/interceptors/bigint.interceptor';

declare global {
  interface BigInt {
    toJSON(): string;
  }
}

// Ensure BigInt values serialize cleanly to strings in JSON responses (D-020)
BigInt.prototype.toJSON = function () {
  return this.toString();
};

async function bootstrap() {
  const app = await NestFactory.create(AppModule, {
    // Suppress verbose logs in test to keep output clean
    logger: process.env.NODE_ENV === 'test' ? false : ['log', 'warn', 'error'],
  });

  // Enable CORS for browser clients (including Flutter Web)
  app.enableCors();

  // ─── Global API prefix and versioning ─────────────────────────────────────
  const apiPrefix = process.env.API_PREFIX ?? 'api/v1';
  app.setGlobalPrefix(apiPrefix);

  // ─── Global validation pipe ────────────────────────────────────────────────
  // Validates and transforms incoming request bodies against DTO classes.
  // - whitelist: strips properties not declared in the DTO (prevents over-posting)
  // - forbidNonWhitelisted: rejects requests with undeclared properties
  // - transform: auto-converts primitives to declared types
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
      transformOptions: { enableImplicitConversion: false },
    }),
  );

  // ─── Global interceptors & exception filters ──────────────────────────────
  app.useGlobalInterceptors(new BigIntInterceptor());
  app.useGlobalFilters(new AllExceptionsFilter(), new HttpExceptionFilter());

  // ─── OpenAPI / Swagger ─────────────────────────────────────────────────────
  if (process.env.NODE_ENV !== 'production') {
    const config = new DocumentBuilder()
      .setTitle('RO Service Management API')
      .setDescription('Backend REST API for RO Service Management SaaS (Modular Monolith V1)')
      .setVersion('1.0')
      .addBearerAuth()
      .addTag('health', 'System health and readiness')
      .addTag('auth', 'Authentication, token rotation, and profile')
      .addTag('businesses', 'Business tenant accounts and settings')
      .addTag('customers', 'Customer records and phone uniqueness handling')
      .addTag('ro-units', 'RO purifier units and serial number tracking')
      .addTag('jobs', 'Service job lifecycle, assignment, and rescheduling')
      .addTag('technicians', 'Technician staff management (Owner only)')
      .addTag('inventory', 'Parts inventory, stock adjustments, and job usage')
      .addTag('amc', 'Annual Maintenance Contracts and visit allowances')
      .addTag('billing', 'Service receipts, invoices, and payment ledger')
      .addTag('reports', 'Business summaries, financial and inventory metrics')
      .addTag('reminders', 'Operational follow-ups and service reminders')
      .build();

    const document = SwaggerModule.createDocument(app, config);
    SwaggerModule.setup(`${apiPrefix}/docs`, app, document);
  }

  // ─── Start server ──────────────────────────────────────────────────────────
  const port = parseInt(process.env.PORT ?? '3000', 10);
  await app.listen(port);
}

bootstrap();
