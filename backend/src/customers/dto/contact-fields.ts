import { Transform } from 'class-transformer';
import { applyDecorators } from '@nestjs/common';
import { IsOptional, IsString, Matches, MaxLength } from 'class-validator';

export function digits(text: string) {
  return text.replace(/[૦-૯]/g, (d) => String(d.charCodeAt(0) - 0x0ae6));
}

export function optionalText(limit: number) {
  return applyDecorators(
    IsOptional(),
    IsString(),
    MaxLength(limit),
    Transform(({ value }: { value: unknown }) =>
      typeof value === 'string' ? value.trim() || null : value,
    ),
  );
}

export function optionalPin() {
  return applyDecorators(
    IsOptional(),
    Transform(({ value }: { value: unknown }) =>
      typeof value === 'string' ? digits(value.trim()) || null : value,
    ),
    Matches(/^[1-9]\d{5}$/, { message: 'pincode must be a six-digit PIN starting with 1–9' }),
  );
}
