import { AllExceptionsFilter } from './all-exceptions.filter';
import { ArgumentsHost, HttpStatus } from '@nestjs/common';

describe('AllExceptionsFilter', () => {
  let filter: AllExceptionsFilter;
  let mockJson: jest.Mock;
  let mockStatus: jest.Mock;
  let mockGetResponse: jest.Mock;
  let mockGetRequest: jest.Mock;
  let mockHost: ArgumentsHost;

  beforeEach(() => {
    filter = new AllExceptionsFilter();

    mockJson = jest.fn();
    mockStatus = jest.fn().mockReturnValue({ json: mockJson });

    mockGetResponse = jest.fn().mockReturnValue({ status: mockStatus });
    mockGetRequest = jest.fn().mockReturnValue({
      method: 'POST',
      path: '/api/v1/some-resource',
    });

    mockHost = {
      switchToHttp: jest.fn().mockReturnValue({
        getResponse: mockGetResponse,
        getRequest: mockGetRequest,
      }),
    } as unknown as ArgumentsHost;
  });

  it('should always return HTTP 500 for unexpected errors', () => {
    filter.catch(new Error('Unexpected database crash'), mockHost);

    expect(mockStatus).toHaveBeenCalledWith(HttpStatus.INTERNAL_SERVER_ERROR);
    const responseBody = mockJson.mock.calls[0][0];
    expect(responseBody.statusCode).toBe(500);
    expect(responseBody.code).toBe('INTERNAL_SERVER_ERROR');
  });

  it('should return a safe generic message — not the actual error message', () => {
    const internalError = new Error('connection to 10.0.0.5:5432 refused for user postgres');
    filter.catch(internalError, mockHost);

    const responseBody = mockJson.mock.calls[0][0];
    // Must not expose the raw internal error message
    expect(responseBody.message).not.toContain('10.0.0.5');
    expect(responseBody.message).not.toContain('postgres');
    expect(responseBody.message).not.toContain('connection');
    // Must contain a safe generic message
    expect(responseBody.message).toBe('An unexpected error occurred. Please try again later.');
  });

  it('should not include a stack trace in the response', () => {
    const error = new Error('Something broke internally');
    filter.catch(error, mockHost);

    const responseBody = mockJson.mock.calls[0][0];
    const bodyString = JSON.stringify(responseBody);
    expect(bodyString).not.toContain('stack');
    expect(bodyString).not.toContain('at ');
  });

  it('should handle non-Error exceptions gracefully', () => {
    // Thrown primitives are valid in JavaScript
    filter.catch('Something went wrong as a string', mockHost);

    expect(mockStatus).toHaveBeenCalledWith(500);
    const responseBody = mockJson.mock.calls[0][0];
    expect(responseBody.statusCode).toBe(500);
  });
});
