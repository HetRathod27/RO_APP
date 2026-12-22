import { ExecutionContext } from '@nestjs/common';
import { RequestLimitGuard } from './request-limit.guard';

describe('Request limits', () => {
  afterEach(() => {
    jest.useRealTimers();
  });

  it('isolates login addresses and upload memberships and expires both windows', () => {
    jest.useFakeTimers();
    const guard = new RequestLimitGuard();
    function hit(ip: string, businessId?: string, userId = 'one') {
      const user = businessId ? { businessId, userId } : undefined;
      return guard.canActivate({
        switchToHttp: () => ({ getRequest: () => ({ ip, user }) }),
      } as ExecutionContext);
    }
    for (let i = 0; i < 20; i++) expect(hit('a')).toBe(true);
    expect(() => hit('a')).toThrow(expect.objectContaining({ status: 429 }));
    expect(hit('b')).toBe(true);
    for (let i = 0; i < 30; i++) expect(hit('a', 'shop')).toBe(true);
    expect(() => hit('b', 'shop')).toThrow(expect.objectContaining({ status: 429 }));
    expect(hit('a', 'second')).toBe(true);
    expect(hit('a', 'shop', 'two')).toBe(true);
    jest.advanceTimersByTime(60000);
    expect(hit('a')).toBe(true);
    expect(hit('a', 'shop')).toBe(true);
  });
});
