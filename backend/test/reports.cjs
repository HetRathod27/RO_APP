// Called only by the isolated PostgreSQL runner, with a fresh tenant.
const assert = require('node:assert/strict');
module.exports = async function reports(db, client, anon, account) {
  const auth = await anon('auth/register', { ...account(), businessName: 'Analytics QA' });
  const api = client(auth.accessToken);
  const { businessId } = await api('customers', { name: 'No GPS', phone: '9876543200' });
  const { userId: recordedByUserId } = await db.businessMembership.findFirstOrThrow({
    where: { businessId },
  });
  const start = new Date('2025-01-01T00:00:00+05:30');
  const march = new Date('2025-03-31T23:59:59.999+05:30');
  const { id: customerId } = await db.customer.create({
    data: {
      businessId,
      name: 'Sites',
      phone: '9876543201',
      createdAt: start,
      referenceSource: 'Referral',
    },
  });
  const ids = { businessId, customerId };
  const address = async (longitude, area = 'Central') =>
    (await db.customerAddress.create({ data: { ...ids, area, latitude: 0, longitude } })).id;
  const degreePerKm = 180 / Math.PI / 6371;
  const addressId = await address(0);
  const edge = await address(degreePerKm);
  await address(1.001 * degreePerKm, 'East');
  const unit = async (data) =>
    (await db.rOUnit.create({ data: { ...ids, addressId, installationDate: start, ...data } })).id;
  const roUnitId = await unit({ model: 'Aqua', color: 'Blue' });
  const solar = await unit({ category: 'SOLAR', capacityLitres: 150 });
  await unit({ category: 'GEYSER', geyserType: 'GAS', addressId: edge });
  await unit({ category: 'GEYSER', geyserType: 'ELECTRIC', addressId: null });
  const job = async (kind, when, extra = {}) =>
    (
      await db.serviceJob.create({
        data: {
          ...ids,
          roUnitId,
          issueDescription: 'QA',
          kind,
          status: 'COMPLETED',
          scheduledAt: when,
          updatedAt: when,
          ...extra,
        },
      })
    ).id;
  const installation = await job('INSTALLATION', start);
  const service = await job('SERVICE', new Date('2025-01-10'), { amcCovered: true });
  const repair = await job('REPAIR', march);
  await job('SERVICE', march, { status: 'SCHEDULED' });
  await job('SERVICE', march, { status: 'CANCELLED', roUnitId: solar });
  await db.jobActivity.create({ data: { businessId, jobId: repair, nameSnapshot: 'Leak' } });
  for (const [machine, visitsUsed] of [
    [roUnitId, 1],
    [solar, 2],
  ])
    await db.aMCContract.create({
      data: {
        ...ids,
        roUnitId: machine,
        startDate: start,
        endDate: new Date('2099-01-01'),
        totalVisitsAllowed: 2,
        visitsUsed,
      },
    });
  const nearby = (radius, opts = '') =>
    api('reports/nearby?latitude=0&longitude=0&radius=' + radius + opts);
  const result = await nearby(1);
  assert.equal(result.missing, 1);
  assert.deepEqual(
    result.items.map((x) => x.id),
    [addressId, addressId, edge],
  );
  // Equator, spherical Earth with radius 6371 km. Allow 1 mm numerical error.
  assert.ok(Math.abs(result.items[2].km - 1) < 1e-6);
  assert.equal((await nearby(0.999)).items.length, 2);
  assert.equal((await nearby(1.002)).items.length, 4);
  const product = result.items.find((x) => x.productId === roUnitId);
  assert.equal(product.lastService, '2025-01-10T00:00:00.000Z');
  assert.equal(product.pendingCount, 1);
  assert.equal(product.nextVisit, march.toISOString());
  assert.equal(
    product.daysSinceService,
    Math.floor((Date.now() + 19800000 - Date.parse('2025-01-10')) / 86400000),
  );
  for (const filter of ['3', '6', '12', 'pending', 'amc'])
    assert.deepEqual(
      (await nearby(1, '&filter=' + filter)).items.map((x) => x.productId),
      [roUnitId],
    );
  assert.equal((await nearby(1, '&filter=never')).items.length, 2);
  const bill = async (
    serviceJobId,
    issueDate,
    totalPaise,
    discountPaise = 0,
    paidAmountPaise = 0,
  ) =>
    (
      await db.invoice.create({
        data: {
          ...ids,
          serviceJobId,
          issueDate,
          receiptNumber: String(+issueDate) + totalPaise,
          totalPaise,
          subtotalPaise: totalPaise + discountPaise,
          discountPaise,
          paidAmountPaise,
        },
      })
    ).id;
  const invoiceId = await bill(installation, start, 10001, 500, 8000);
  await bill(service, start, 2000);
  await bill(repair, march, 3000);
  await bill(null, new Date(+start - 1), 1);
  await bill(null, new Date(+march + 1), 1);
  for (const [type, amountPaise, paidAt] of [
    ['RECEIPT', 9000, start],
    ['REFUND', -1000, march],
    ['SERVICE_INCOME', 1234, start],
    ['SERVICE_INCOME', 1, new Date(+march + 1)],
  ]) {
    const free = type === 'SERVICE_INCOME';
    await db.payment.create({
      data: {
        ...ids,
        recordedByUserId,
        type,
        amountPaise,
        paidAt,
        invoiceId: free ? null : invoiceId,
        method: free ? 'UPI' : 'CASH',
      },
    });
  }
  const { groups, ...finance } = await api('reports/finance?from=2025-01-01&to=2025-03-31');
  assert.deepEqual(finance, {
    billed: '15001',
    collections: '9234',
    unbilled: '1234',
    discounts: '500',
    refunds: '1000',
    outstanding: '7001',
    methods: { CASH: '8000', UPI: '1234' },
  });
  const expected = {
    installed: { RO: 1, SOLAR: 1, GEYSER: 2 },
    base: { RO: 1, SOLAR: 1, GEYSER: 2 },
    models: { Aqua: 1 },
    colors: { Blue: 1 },
    solar: { '150 L': 1 },
    geyser: { GAS: 1, ELECTRIC: 1 },
    revenue: { RO: 15001 },
    incomeType: { INSTALLATION: 10001, SERVICE: 2000, REPAIR: 3000 },
    sales: { PRODUCT: 10001, SERVICE: 5000 },
    months: { '2025-01': 12001, '2025-02': 0, '2025-03': 3000 },
    jobs: { COMPLETED: 3, SCHEDULED: 1, CANCELLED: 1 },
    summary: { PENDING: 1, AMC: 1, REPEAT: 2 },
    workload: { '—': 5 },
    completed: { '—': 3 },
    activities: { Leak: 1 },
    repairs: { Leak: 1 },
    sources: { Referral: 1 },
    areas: { Central: 1, East: 1 },
    customers: { NEW: 1, RETURNING: 0, GAP: 0 },
  };
  for (const { section, label, value } of groups) {
    assert.equal(String(expected[section]?.[label]), value, section + '/' + label);
    delete expected[section][label];
  }
  assert.deepEqual(Object.values(expected).flatMap(Object.keys), []);
  await db.customerAddress.createMany({
    data: Array.from({ length: 23 }, () => ({ ...ids, latitude: 0, longitude: 0 })),
  });
  assert.equal((await nearby(1)).hasMore, true);
  const last = await nearby(1, '&page=2');
  assert.equal(last.hasMore, false);
  assert.deepEqual(
    last.items.map((x) => x.id),
    [edge],
  );
};
