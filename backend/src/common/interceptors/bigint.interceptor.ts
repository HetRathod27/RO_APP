import {
  StreamableFile,
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { Observable } from 'rxjs';
import { map } from 'rxjs/operators';

function serializeBigInt(obj: unknown): unknown {
  if (obj instanceof StreamableFile) return obj;
  if (obj === null || obj === undefined) {
    return obj;
  }
  if (typeof obj === 'bigint') {
    return obj.toString();
  }
  if (Array.isArray(obj)) {
    return obj.map(serializeBigInt);
  }
  if (typeof obj === 'object' && !(obj instanceof Date)) {
    const copy: Record<string, unknown> = {};
    for (const key of Object.keys(obj as Record<string, unknown>)) {
      copy[key] = serializeBigInt((obj as Record<string, unknown>)[key]);
    }
    return copy;
  }
  return obj;
}

@Injectable()
export class BigIntInterceptor implements NestInterceptor {
  intercept(_context: ExecutionContext, next: CallHandler): Observable<unknown> {
    return next.handle().pipe(map((data) => serializeBigInt(data)));
  }
}
