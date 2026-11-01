import { Test, TestingModule } from '@nestjs/testing';
import { INestApplication, ValidationPipe } from '@nestjs/common';
import * as request from 'supertest';
import { AppModule } from './../src/app.module';
import { PrismaService } from './../src/prisma/prisma.service';
import { HttpExceptionFilter } from './../src/common/filters/http-exception.filter';
import { AllExceptionsFilter } from './../src/common/filters/all-exceptions.filter';

describe('RO Service Backend (e2e)', () => {
  let app: INestApplication;

  const mockPrismaService = {
    $connect: jest.fn().mockResolvedValue(undefined),
    $disconnect: jest.fn().mockResolvedValue(undefined),
    $queryRaw: jest.fn().mockResolvedValue([{ '?column?': 1 }]),
  };

  beforeAll(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideProvider(PrismaService)
      .useValue(mockPrismaService)
      .compile();

    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    app.useGlobalFilters(new AllExceptionsFilter(), new HttpExceptionFilter());
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  describe('Health & Error Handling', () => {
    it('/api/v1/health (GET) should return 200 and ok status', () => {
      return request(app.getHttpServer())
        .get('/api/v1/health')
        .expect(200)
        .expect((res) => {
          expect(res.body.status).toBe('ok');
          expect(res.body.info.database.status).toBe('up');
        });
    });

    it('/api/v1/non-existent (GET) should return 404 with standardized error response', () => {
      return request(app.getHttpServer())
        .get('/api/v1/non-existent')
        .expect(404)
        .expect((res) => {
          expect(res.body.statusCode).toBe(404);
          expect(res.body.code).toBe('NOT_FOUND');
          expect(res.body.timestamp).toBeDefined();
          expect(res.body.path).toBe('/api/v1/non-existent');
        });
    });
  });

  describe('Authentication & Tenant Guard (e2e)', () => {
    it('/api/v1/customers (GET) should reject unauthenticated requests with 401', () => {
      return request(app.getHttpServer())
        .get('/api/v1/customers')
        .expect(401)
        .expect((res) => {
          expect(res.body.statusCode).toBe(401);
          expect(res.body.code).toBe('UNAUTHORIZED');
        });
    });

    it('/api/v1/jobs (GET) should reject unauthenticated requests with 401', () => {
      return request(app.getHttpServer())
        .get('/api/v1/jobs')
        .expect(401)
        .expect((res) => {
          expect(res.body.statusCode).toBe(401);
          expect(res.body.code).toBe('UNAUTHORIZED');
        });
    });

    it('/api/v1/inventory (GET) should reject unauthenticated requests with 401', () => {
      return request(app.getHttpServer())
        .get('/api/v1/inventory')
        .expect(401)
        .expect((res) => {
          expect(res.body.statusCode).toBe(401);
          expect(res.body.code).toBe('UNAUTHORIZED');
        });
    });

    it('/api/v1/auth/register (POST) should reject invalid payload with 400 VALIDATION_ERROR', () => {
      return request(app.getHttpServer())
        .post('/api/v1/auth/register')
        .send({
          email: 'not-an-email',
          password: 'short',
        })
        .expect(400)
        .expect((res) => {
          expect(res.body.statusCode).toBe(400);
          expect(res.body.code).toBe('VALIDATION_ERROR');
          expect(Array.isArray(res.body.details)).toBe(true);
        });
    });
  });
});
