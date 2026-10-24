import { ExceptionFilter, Catch, ArgumentsHost, HttpStatus, Logger } from '@nestjs/common';
import { Request, Response } from 'express';

/**
 * AllExceptionsFilter
 *
 * Catch-all filter for any exception NOT already handled by HttpExceptionFilter.
 * This ensures that unexpected runtime errors (database failures, programming
 * errors, third-party library panics) do not leak internal details.
 *
 * Security contract:
 * - Always returns HTTP 500 with a generic message.
 * - Never includes stack trace, error message, or any internal detail
 *   in the client response.
 * - Logs the full error server-side for operator diagnosis.
 *
 * Register BEFORE HttpExceptionFilter in main.ts so that
 * HttpExceptionFilter takes precedence for HttpExceptions.
 */
@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  private readonly logger = new Logger(AllExceptionsFilter.name);

  catch(exception: unknown, host: ArgumentsHost): void {
    const ctx = host.switchToHttp();
    const response = ctx.getResponse<Response>();
    const request = ctx.getRequest<Request>();

    // Log the real error server-side (never returned to client)
    this.logger.error(
      `Unhandled exception on [${request.method}] ${request.path}`,
      exception instanceof Error ? exception.stack : String(exception),
    );

    response.status(HttpStatus.INTERNAL_SERVER_ERROR).json({
      statusCode: HttpStatus.INTERNAL_SERVER_ERROR,
      code: 'INTERNAL_SERVER_ERROR',
      message: 'An unexpected error occurred. Please try again later.',
      details: [],
      timestamp: new Date().toISOString(),
      path: request.path,
    });
  }
}
