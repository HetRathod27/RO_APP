// Seed two distinct business tenants and users via the real HTTP API
const API_BASE = 'http://localhost:3000/api/v1';

async function post(path, body, token) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers['Authorization'] = `Bearer ${token}`;
  const res = await fetch(`${API_BASE}${path}`, {
    method: 'POST',
    headers,
    body: JSON.stringify(body),
  });
  const data = await res.json();
  return { status: res.status, data };
}

async function get(path, token) {
  const headers = {};
  if (token) headers['Authorization'] = `Bearer ${token}`;
  const res = await fetch(`${API_BASE}${path}`, { method: 'GET', headers });
  const data = await res.json();
  return { status: res.status, data };
}

async function setup() {
  console.log('--- Seeding Tenant A & B via REST API ---');

  // 1. Business A: Register Owner
  let authA = await post('/auth/register', {
    businessName: 'Alpha RO Care',
    name: 'Aarav Patel',
    email: 'aarav_owner@alpharo.com',
    phone: '9876543210',
    password: 'Password123!',
  });
  if (authA.status === 409) {
    authA = await post('/auth/login', {
      email: 'aarav_owner@alpharo.com',
      password: 'Password123!',
    });
  }
  const tokenA = authA.data.accessToken;
  const userA = authA.data.user;
  console.log('Business A Owner:', userA?.email, 'BusinessId:', userA?.businessId);

  // 2. Business A: Create Technician
  let techA = await post('/technicians', {
    name: 'Kishan Tech',
    email: 'kishan_tech@alpharo.com',
    phone: '9876543211',
    password: 'Password123!',
  }, tokenA);
  console.log('Business A Tech created/exists:', techA.status);

  // 3. Business B: Register Owner
  let authB = await post('/auth/register', {
    businessName: 'Beta Aqua Pure',
    name: 'Bhavik Shah',
    email: 'bhavik_owner@betaaqua.com',
    phone: '9876543220',
    password: 'Password123!',
  });
  if (authB.status === 409) {
    authB = await post('/auth/login', {
      email: 'bhavik_owner@betaaqua.com',
      password: 'Password123!',
    });
  }
  const tokenB = authB.data.accessToken;
  const userB = authB.data.user;
  console.log('Business B Owner:', userB?.email, 'BusinessId:', userB?.businessId);

  // 4. Business B: Create Technician
  let techB = await post('/technicians', {
    name: 'Nilesh Tech',
    email: 'nilesh_tech@betaaqua.com',
    phone: '9876543221',
    password: 'Password123!',
  }, tokenB);
  console.log('Business B Tech created/exists:', techB.status);

  // 5. Seed sample Customer, RO Unit, Job in Business A for UI testing
  let custA = await get('/customers?search=Mahesh', tokenA);
  let custId = custA.data?.items?.[0]?.id;
  if (!custId) {
    const custRes = await post('/customers', {
      name: 'Mahesh Vyas',
      phone: '9825012345',
      address: '102 Gokul Dham, Kalawad Road, Rajkot - 360005',
      notes: 'Premium customer',
    }, tokenA);
    custId = custRes.data?.id;
  }
  console.log('Business A Customer ID:', custId);

  if (custId) {
    const unitsA = await get(`/ro-units?customerId=${custId}`, tokenA);
    let unitId = unitsA.data?.[0]?.id;
    if (!unitId) {
      const roRes = await post('/ro-units', {
        customerId: custId,
        brand: 'Kent Grand Plus',
        model: 'RO+UV+UF',
        serialNumber: 'KENT-2026-9901',
        installationDate: '2026-01-15T00:00:00.000Z',
        notes: 'Installed in kitchen under sink',
      }, tokenA);
      unitId = roRes.data?.id;
    }
    console.log('Business A RO Unit ID:', unitId);

    const jobRes = await post('/jobs', {
      customerId: custId,
      roUnitId: unitId,
      serviceType: 'REGULAR_SERVICE',
      issueDescription: 'First filter change & TDS calibration',
      scheduledAt: '2026-11-05T10:00:00.000Z',
    }, tokenA);
    console.log('Business A Job created:', jobRes.status, jobRes.data?.id);
  }

  // 6. Seed Inventory item in Business A
  const itemsA = await get('/inventory?search=Sediment', tokenA);
  let itemId = itemsA.data?.items?.[0]?.id;
  if (!itemId) {
    const itemRes = await post('/inventory', {
      name: 'Sediment Filter 10 Inch',
      sku: 'FLT-SED-10',
      category: 'Filters',
      unit: 'piece',
      reorderThreshold: 5,
      initialStock: 25,
    }, tokenA);
    itemId = itemRes.data?.id;
  }
  console.log('Business A Inventory Item ID:', itemId);

  console.log('--- Seeding Completed Successfully ---');
}

setup().catch(console.error);
