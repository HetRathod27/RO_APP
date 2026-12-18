import { HttpExceptionFilter } from './http-exception.filter';
import { HttpException, HttpStatus } from '@nestjs/common';
import { ArgumentsHost } from '@nestjs/common';

/**
 * Unit tests for HttpExceptionFilter.
 * Verifies that the correct response shape is produced and that
 * no sensitive details are leaked.
 */
describe('HttpExceptionFilter', () => {
  let filter: HttpExceptionFilter;
  let mockJson: jest.Mock;
  let mockStatus: jest.Mock;
  let mockGetResponse: jest.Mock;
  let mockGetRequest: jest.Mock;
  let mockHost: ArgumentsHost;

  beforeEach(() => {
    filter = new HttpExceptionFilter();

    mockJson = jest.fn();
    mockStatus = jest.fn().mockReturnValue({ json: mockJson });

    mockGetResponse = jest.fn().mockReturnValue({ status: mockStatus });
    mockGetRequest = jest.fn().mockReturnValue({
      method: 'GET',
      path: '/api/v1/test',
    });

    mockHost = {
      switchToHttp: jest.fn().mockReturnValue({
        getResponse: mockGetResponse,
        getRequest: mockGetRequest,
      }),
    } as unknown as ArgumentsHost;
  });

  it('should format a 400 BadRequest with the correct shape', () => {
    const exception = new HttpException('Bad input', HttpStatus.BAD_REQUEST);
    filter.catch(exception, mockHost);

    expect(mockStatus).toHaveBeenCalledWith(400);
    const responseBody = mockJson.mock.calls[0][0];

    expect(responseBody.statusCode).toBe(400);
    expect(responseBody.code).toBe('VALIDATION_ERROR');
    expect(responseBody.message).toBe('Bad input');
    expect(Array.isArray(responseBody.details)).toBe(true);
    expect(responseBody.timestamp).toBeDefined();
    expect(responseBody.path).toBe('/api/v1/test');
  });

  it('should format a 404 NotFound with code NOT_FOUND', () => {
    const exception = new HttpException('Not found', HttpStatus.NOT_FOUND);
    filter.catch(exception, mockHost);

    const responseBody = mockJson.mock.calls[0][0];
    expect(responseBody.statusCode).toBe(404);
    expect(responseBody.code).toBe('NOT_FOUND');
  });

  it('should format a 401 Unauthorized with code UNAUTHORIZED', () => {
    const exception = new HttpException('Unauthorized', HttpStatus.UNAUTHORIZED);
    filter.catch(exception, mockHost);

    const responseBody = mockJson.mock.calls[0][0];
    expect(responseBody.statusCode).toBe(401);
    expect(responseBody.code).toBe('UNAUTHORIZED');
  });

  it('should not leak stack traces or internal details', () => {
    const exception = new HttpException('Server error', HttpStatus.INTERNAL_SERVER_ERROR);
    filter.catch(exception, mockHost);

    const responseBody = mockJson.mock.calls[0][0];
    const bodyString = JSON.stringify(responseBody);

    expect(bodyString).not.toContain('stack');
    expect(bodyString).not.toContain('Error:');
    expect(bodyString).not.toContain('at ');
  });

  it('should extract validation detail array from class-validator responses', () => {
    const validationMessages = ['name must not be empty', 'phone must be a valid phone number'];
    const exception = new HttpException(
      { statusCode: 400, message: validationMessages, error: 'Bad Request' },
      HttpStatus.BAD_REQUEST,
    );
    filter.catch(exception, mockHost);

    const responseBody = mockJson.mock.calls[0][0];
    expect(responseBody.message).toBe('Validation failed');
    expect(responseBody.details).toEqual(validationMessages);
  });
});
