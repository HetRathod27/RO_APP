import {
  ExceptionFilter,
  Catch,
  ArgumentsHost,
  HttpException,
  HttpStatus,
  Logger,
} from '@nestjs/common';
import { Request, Response } from 'express';

/**
 * HttpExceptionFilter
 *
 * Catches all NestJS HttpExceptions and formats them into a
 * consistent JSON error response shape:
 *
 * {
 *   "statusCode": number,
 *   "code": string,       — machine-readable error code
 *   "message": string,    — human-readable summary
 *   "details": any[],     — optional validation detail array
 *   "timestamp": string,  — ISO 8601 UTC
 *   "path": string        — request path (for client debugging only)
 * }
 *
 * Security: stack traces, SQL errors, credentials, and internal
 * implementation details are NEVER included in the response.
 */
@Catch(HttpException)
export class HttpExceptionFilter implements ExceptionFilter {
  private readonly logger = new Logger(HttpExceptionFilter.name);

  catch(exception: HttpException, host: ArgumentsHost): void {
    const ctx = host.switchToHttp();
    const response = ctx.getResponse<Response>();
    const request = ctx.getRequest<Request>();
    const statusCode = exception.getStatus();

    const exceptionResponse = exception.getResponse();
    let message: string;
    let details: unknown[] = [];

    if (typeof exceptionResponse === 'string') {
      message = exceptionResponse;
    } else if (typeof exceptionResponse === 'object' && exceptionResponse !== null) {
      const resp = exceptionResponse as Record<string, unknown>;
      message =
        typeof resp['message'] === 'string'
          ? resp['message']
          : Array.isArray(resp['message'])
            ? 'Validation failed'
            : exception.message;

      if (Array.isArray(resp['message'])) {
        details = resp['message'] as unknown[];
      }
    } else {
      message = exception.message;
    }

    const code = this.resolveCode(statusCode);

    // Log at appropriate level but never log sensitive request bodies
    if (statusCode >= HttpStatus.INTERNAL_SERVER_ERROR) {
      this.logger.error(`[${request.method}] ${request.path} → ${statusCode} ${code}`);
    } else if (statusCode >= HttpStatus.BAD_REQUEST) {
      this.logger.warn(`[${request.method}] ${request.path} → ${statusCode} ${code}`);
    }

    response.status(statusCode).json({
      statusCode,
      code,
      message,
      details,
      timestamp: new Date().toISOString(),
      path: request.path,
    });
  }

  private resolveCode(statusCode: number): string {
    const codes: Record<number, string> = {
      400: 'VALIDATION_ERROR',
      401: 'UNAUTHORIZED',
      403: 'FORBIDDEN',
      404: 'NOT_FOUND',
      409: 'CONFLICT',
      422: 'UNPROCESSABLE_ENTITY',
      429: 'TOO_MANY_REQUESTS',
      500: 'INTERNAL_SERVER_ERROR',
      503: 'SERVICE_UNAVAILABLE',
    };
    return codes[statusCode] ?? `HTTP_${statusCode}`;
  }
}
