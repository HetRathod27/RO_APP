import { ConflictException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
// The key commits with its ledger entry. Failed transactions leave no key.
export async function claim(
  tx: Prisma.TransactionClient,
  businessId: string,
  operation: string,
  requestId?: string,
) {
  if (!requestId) return;
  const inserted =
    await tx.$executeRaw`INSERT INTO mutation_keys (business_id,operation,request_id) VALUES (${businessId},${operation},${requestId}) ON CONFLICT DO NOTHING`;
  if (!inserted) throw new ConflictException('Already recorded. Refresh before continuing.');
}
