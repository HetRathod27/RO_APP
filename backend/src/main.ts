import 'dotenv/config';
import { NestFactory } from '@nestjs/core';
import { ValidationPipe } from '@nestjs/common';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import { AppModule } from './app.module';
import { HttpExceptionFilter } from './common/filters/http-exception.filter';
import { AllExceptionsFilter } from './common/filters/all-exceptions.filter';

async function bootstrap() {
  const app = await NestFactory.create(AppModule, {
    // Suppress verbose logs in test to keep output clean
    logger: process.env.NODE_ENV === 'test' ? false : ['log', 'warn', 'error'],
  });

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

  // ─── Global exception filters ──────────────────────────────────────────────
  // AllExceptionsFilter catches anything not caught by HttpExceptionFilter,
  // ensures no stack traces or internal details leak to the client.
  app.useGlobalFilters(new AllExceptionsFilter(), new HttpExceptionFilter());

  // ─── OpenAPI / Swagger ─────────────────────────────────────────────────────
  if (process.env.NODE_ENV !== 'production') {
    const config = new DocumentBuilder()
      .setTitle('RO Service Management API')
      .setDescription('Backend REST API for RO Service Management SaaS (Version 1)')
      .setVersion('1.0')
      .addTag('health', 'System health and readiness')
      .build();

    const document = SwaggerModule.createDocument(app, config);
    SwaggerModule.setup(`${apiPrefix}/docs`, app, document);
  }

  // ─── Start server ──────────────────────────────────────────────────────────
  const port = parseInt(process.env.PORT ?? '3000', 10);
  await app.listen(port);
}

bootstrap();
