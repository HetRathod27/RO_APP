const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
assert.equal(process.env.DATABASE_URL, 'postgresql://roqa@127.0.0.1:55483/postgres');
process.env.STERLING_STORAGE=require('node:path').join(require('node:os').tmpdir(),'sterling-v2-photos');
process.env.STERLING_BACKUP_KEY=require('node:crypto').randomBytes(32).toString('base64');
process.env.STERLING_BACKUP_DIR=require('node:fs').mkdtempSync(require('node:path').join(require('node:os').tmpdir(),'sterling-export-'));
process.env.JWT_ACCESS_SECRET = randomUUID();
// Never inherit a real OAuth client in the generated-data API.
process.env.GOOGLE_DRIVE_CLIENT_ID = '';
process.env.GOOGLE_DRIVE_CLIENT_SECRET = '';
process.env.GOOGLE_DRIVE_REDIRECT_URI = '';
const { NestFactory } = require('@nestjs/core');
const { ValidationPipe } = require('@nestjs/common');
const { AppModule } = require('../dist/app.module');
const { PrismaService } = require('../dist/prisma/prisma.service');
const { BigIntInterceptor } = require('../dist/common/interceptors/bigint.interceptor');
async function main() {
  const app = await NestFactory.create(AppModule, { logger: false, abortOnError: false });
  try {
    app.useGlobalPipes(
      new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }),
    );
    app.useGlobalInterceptors(new BigIntInterceptor());
    app.enableCors();
    // Use explicit tenant-scoped scheduler ticks in backup.cjs. Other QA runs have independent keys.
    const disableTimer=()=>app.get(require('../dist/backup/backup.controller').BackupController).onModuleDestroy();
    if (process.argv.includes('--serve')) {
      app.setGlobalPrefix('api/v1');
      await app.listen(35483, '127.0.0.1');
      disableTimer();
      console.log('Isolated Flutter test API ready');
      await new Promise((resolve) => process.once('SIGINT', resolve));
      return;
    }
    await app.listen(0, '127.0.0.1');
    disableTimer();
    const url = await app.getUrl();
    const db = app.get(PrismaService);
    function client(token) {
      return async (path, body, expected, method = body ? 'POST' : 'GET') => {
        const r = await fetch(url + '/' + path, {
          method,
          headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
          body: JSON.stringify(body),
        });
        const data = await r.json();
        if (expected ? expected !== r.status : !r.ok)
          throw Error(path + ' ' + r.status + ' ' + JSON.stringify(data));
        return data;
      };
    }
    const anon = client('');
    const account = () => ({
      email: randomUUID() + '@example.org',
      password: randomUUID() + 'Za2!',
      name: 'Demo',
    });
    const owner = account(),
      tech = account();
    await anon('auth/register', { ...owner, businessName: 'Service QA' });
    const login = async ({ email, password }) => anon('auth/login', { email, password });
    const auth = await login(owner);
    const api = client(auth.accessToken);
    const customer = await api('customers', { name: 'Ravi', phone: '9876543210', city: 'Surat' });
    assert.equal(customer.city, 'Surat');
    const customerId = customer.id;
    if (process.argv.includes('--receipt-settings')) {
      const path = 'businesses/current';
      const update = (body, expected = 200) => api(path, body, expected, 'PATCH');
      const settings = {address:'Test Road', phones:'9876543201', upiId:'fixture@demo',
        payee:'Test Shop', reviewUrl:'https://g.page/r/test/review', signature:'QA', terms:'First terms'};
      await update({name:'Test Shop', ...settings});
      const receipt = await api('invoices', {customerId, requestId:randomUUID(),
        lineItems:[{description:'Fixture',quantity:1,unitRatePaise:10000}]});
      await Promise.all([update({address:'નવું સરનામું'}), update({terms:'New terms'})]);
      await update({name:'Second name'});
      await update({name:'  '},400);
      await update({name:null},400);
      await update({reviewUrl:'https://example.org/'},400);
      await update({upiId:'invalid'},400);
      const current = await api(path);
      assert.equal(current.name,'Second name');
      assert.deepEqual(current.receiptSettings,{...settings,address:'નવું સરનામું',terms:'New terms'});
      await update({phones:null});
      assert.deepEqual((await api(path)).receiptSettings,{...current.receiptSettings,phones:''});
      const issued = await api('invoices/'+receipt.id);
      assert.equal(issued.receiptSnapshot.businessName,'Test Shop');
      assert.deepEqual(issued.receiptSnapshot.settings, settings);
      const foreign = client((await anon('auth/register',{...account(), businessName:'Other store'})).accessToken);
      await foreign(path,{address:'Other Road'},200,'PATCH');
      assert.equal((await api(path)).receiptSettings.address,'નવું સરનામું');
      await api('technicians', tech);
      const worker = client((await login(tech)).accessToken);
      await worker(path, undefined, 403);
      await worker(path,{name:'Blocked'},403,'PATCH');
      console.log('Receipt settings merge, explicit clearing, validation, snapshots and access passed');
      return;
    }
    if (process.argv.includes('--customer-forms')) {
      const path = 'customers/' + customerId;
      const sitePath = path + '/addresses';
      const valid = {name:'  રવિ પટેલ  ', phone:'+૯૧ ૯૮૭૬૫-૪૩૨૧૦', pincode:'૩૬૦૦૦૧', city:'રાજકોટ'};
      for (const bad of [{name:'  '},{name:null},{phone:'123'},{phone:null},{email:'bad@'},{pincode:'012345'},{city:'A'.repeat(101)},{address:'A'.repeat(501)}]) {
        await api('customers', {...valid, ...bad}, 400);
        await api(path, bad, 400, 'PATCH');
      }
      const saved = await api('customers', valid);
      assert.equal(saved.name, 'રવિ પટેલ');
      assert.equal(saved.phone, '9876543210');
      assert.equal(saved.pincode, '360001');
      const minimal = await api('customers', {name:'નામ',phone:'9987654321'});
      assert.equal(minimal.address, null);
      await api(path, {name:'રવિ', email:null, pincode:''}, 200, 'PATCH');
      assert.equal((await api(path)).city, 'Surat');
      for (const bad of [{lines:'   '},{lines:'a'.repeat(501)},{pincode:'1234'},{label:'x'.repeat(101)},{area:'x'.repeat(101)}])
        await api(sitePath, {lines:'Road', ...bad}, 400);
      const site = {lines:'  બજાર માર્ગ ', area:'મોટી ટાંકી', city:'રાજકોટ', pincode:'૩૬૦૦૦૧', requestId:randomUUID()};
      const added = await api(sitePath, site);
      assert.equal(added.lines,'બજાર માર્ગ');
      assert.equal(added.pincode, '360001');
      await api(sitePath, site, 409);
      await api('technicians', tech);
      const worker = client((await login(tech)).accessToken);
      await worker(path, undefined, 404);
      await worker(sitePath, site, 403);
      console.log('Customer create/edit, optional fields, Gujarati input, site validation, replay and technician denial passed');
      return;
    }
    if (process.argv.includes('--refund-limits')) {
      for (const type of ['REFUND', 'CORRECTION']) {
        const bill = await api('invoices', {
          customerId,
          lineItems: [{ description: 'Service', quantity: 1, unitRatePaise: 25000 }],
          requestId: randomUUID(),
        });
        const path = 'invoices/' + bill.id;
        const pay = (amountPaise, fields = {}, expected) =>
          api(path + '/payments', {
            amountPaise, method: 'CASH', requestId: randomUUID(), ...fields,
          }, expected);
        const original = await pay(10000);
        const referencePaymentId = original.payment.id;
        await pay(-3000, { type: 'REFUND', referencePaymentId });
        await pay(-1000, { type: 'CORRECTION', referencePaymentId });
        const partial = await api(path);
        assert.equal(partial.paidAmountPaise, '6000');
        const fields = { type, referencePaymentId };
        await pay(-6001, fields, 400);
        assert.deepEqual((await api(path)).payments, partial.payments);

        // Extra credit on the invoice must not increase this payment's limit.
        await pay(2000);
        const before = await api(path);
        await pay(-6001, fields, 400);
        const { payment } = await pay(-6000, fields);
        assert.equal(payment.type, type);
        assert.equal(payment.referencePaymentId, referencePaymentId);
        assert.equal(payment.amountPaise, '-6000');
        await pay(-1, fields, 400);
        const after = await api(path);
        assert.equal(after.paidAmountPaise, '2000');
        assert.deepEqual(after.payments.filter(p => p.id !== payment.id), before.payments);
        console.log(type, '6001 rejected, 6000 accepted, ledger preserved');
      }
      return;
    }
    const fixtureCustomer = { id: customerId, businessId: customer.businessId };
    assert.equal((await db.customer.findFirstOrThrow({ where: fixtureCustomer })).externalReference, null);
    await db.customer.updateMany({ where: fixtureCustomer, data: { externalReference: 'legacy-42' } });
    const unit = await api('ro-units', { customerId, brand: 'Water' });
    const other = await api('ro-units', { customerId, brand: 'Aqua' });
    const assignedTechnicianId = (await api('technicians', tech)).id;
    const techAuth = await login(tech);
    const t = client(techAuth.accessToken);
    if (process.argv.includes('--installation')) {
      const site = await api('customers/' + customerId + '/addresses', { lines: 'Shop' });
      const model = await api('catalogue/models', { name: 'Prime', active: true });
      assert.equal(model.referenceThumbnail, null);
      const sharp = require('sharp');
      const reference = await sharp({create:{width:640,height:480,channels:3,background:'orange'}}).png().toBuffer();
      async function uploadModel(token, bytes, expected, id = model.id) {
        const body = new FormData();
        if (id) body.append('id',id);
        body.append('name', id ? 'Prime' : 'Second model');
        body.append('active','true');
        body.append('photo', new Blob([bytes]), 'reference.jpg');
        const response = await fetch(url+'/catalogue/models',{method:'POST',headers:{Authorization:'Bearer '+token},body});
        assert.equal(response.status,expected);
        return response.json();
      }
      await uploadModel(techAuth.accessToken,reference,403);
      await uploadModel(auth.accessToken,Buffer.from('invalid'),400);
      await uploadModel(auth.accessToken,reference,201);
      const preview = (await api('catalogue/models'))[0].referenceThumbnail;
      const stored = await db.roModel.findFirstOrThrow({where:{businessId:customer.businessId,id:model.id}});
      assert.match(stored.referenceThumbnail,/^feed-[a-f0-9-]{36}-thumb\.jpg$/);
      const metadata = await sharp(Buffer.from(preview,'base64')).metadata();
      assert.equal(metadata.format,'jpeg');
      assert.equal(metadata.width,192);
      assert.equal(metadata.exif,undefined);
      await api('catalogue/models',{id:model.id,name:'Prime',active:true});
      assert.equal((await api('catalogue/models'))[0].referenceThumbnail,preview);
      const created = await uploadModel(auth.accessToken,reference,201,null);
      assert.equal(created.referenceThumbnail,preview);
      await api('catalogue/models',{id:created.id,name:created.name,active:false,removeImage:true});
      assert.equal((await api('catalogue/models')).find(m=>m.id===created.id).referenceThumbnail,null);
      const activity = {category:'RO',name:'Wash',nameGu:'સફાઈ',active:true,sortOrder:0};
      await api('jobs/activities',{...activity,nameGu:' '},400);
      await api('jobs/activities',{...activity,name:''},400);
      await api('jobs/activities',activity);
      const visit = { customerId, assignedTechnicianId, issueDescription: 'Install',
        serviceType: 'INSTALLATION', installationAddressId: site.id };
      await api('jobs', { ...visit, installationAddressId: randomUUID() }, 404);
      const job = await api('jobs', visit);
      const path = 'ro-units/installation/' + job.id;
      const details = await t('jobs/' + job.id);
      assert.equal(details.installationSite.id, site.id);
      assert.equal(details.installationModels[0].id, model.id);
      assert.equal(details.installationModels.length,1);
      assert.equal(details.installationModels[0].referenceThumbnail,preview);
      const payload = { customerId, addressId: site.id, roModelId: model.id,
        color: 'Blue', installationDate: '2026-12-24' };
      const outsider = account();
      await anon('auth/register', { ...outsider, businessName: 'Other QA' });
      const foreignToken = (await login(outsider)).accessToken;
      await client(foreignToken)(path, payload, 404);
      await uploadModel(foreignToken,reference,404);
      assert.deepEqual(await client(foreignToken)('catalogue/models'),[]);
      const unrelated = await api('jobs', { ...visit, assignedTechnicianId: (await api('technicians', account())).id });
      await t('ro-units/installation/' + unrelated.id, payload, 404);
      const repair = await api('jobs', { customerId, assignedTechnicianId, issueDescription: 'Repair', serviceType: 'REPAIR' });
      await t('ro-units/installation/' + repair.id, payload, 404);
      await t('ro-units', payload, 403);
      await t(path, { ...payload, addressId: customerId }, 404);
      await t(path, { ...payload, customerId: randomUUID() }, 404);
      await t(path, { ...payload, replacesId: unit.id }, 400);
      await t(path, { ...payload, color: '' }, 400);
      const status = (status, expected) => t('jobs/' + job.id + '/status', { status }, expected, 'PATCH');
      await status('IN_PROGRESS', 200);
      await status('COMPLETED', 400);
      const requests = await Promise.all([1,2].map(() => fetch(url + '/' + path, {
        method: 'POST', headers: { Authorization: 'Bearer ' + techAuth.accessToken, 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      })));
      assert.deepEqual(requests.map(r => r.status).sort(), [201,409]);
      const product = await requests.find(r => r.ok).json();
      assert.equal(product.addressId, site.id);
      assert.equal((await t('jobs/' + job.id)).roUnitId, product.id);
      assert.equal((await api('ro-units?customerId=' + customerId)).length, 3);
      await status('COMPLETED', 400);
      const photo = new FormData();
      const jpeg = await require('sharp')({ create: { width: 40, height: 40, channels: 3, background: 'blue' } }).jpeg().toBuffer();
      photo.append('photo', new Blob([jpeg]), 'install.jpg');
      assert.ok((await fetch(url + '/products/' + product.id + '/photos/' + randomUUID(), {
        method: 'POST', headers: { Authorization: 'Bearer ' + techAuth.accessToken }, body: photo,
      })).ok);
      const identifiers = {PUMP:'A1', MEMBRANE:'B2', ALK_B12:'C3', SMPS:'D4', EXTERNAL_FILTER:'E5', TDS:'110', COVER:'true', OPENER:'false'};
      const components = Object.entries(identifiers).map(([type,identifier])=>({type,identifier}));
      await t('jobs/'+job.id+'/status',{status:'COMPLETED',components},200,'PATCH');
      const installed = await api('ro-units/' + product.id);
      assert.equal(installed.serviceJobs[0].id, job.id);
      const follow = await api('jobs',{customerId,assignedTechnicianId,roUnitId:product.id,issueDescription:'Check all values'});
      const current = (await t('jobs/'+follow.id)).roUnit.components;
      assert.deepEqual(Object.fromEntries(current.map(c=>[c.type,String(c.identifier ?? c.value)])),identifiers);
      await t(path, payload, 404);
      const before = await api('ro-units/' + product.id);
      assert.ok(before.serviceJobs.some(visit => visit.id === job.id));
      const next = await api('ro-units', { customerId, replacesId: product.id });
      assert.equal(next.addressId, site.id);
      const old = await api('ro-units/' + product.id);
      assert.equal(old.status, 'REPLACED');
      assert.equal(old.replacedByProductId, next.id);
      assert.deepEqual(old.serviceJobs, before.serviceJobs);
      assert.deepEqual(old.photos, before.photos);
      assert.equal((await api('ro-units/' + next.id)).serviceJobs.length, 0);
      const setup=await api('backups/setup',{});
      const backup=await api('backups',{});
      assert.equal(backup.status,'VERIFIED');
      if(process.env.RECOVERY_DB){
        const paths=require('node:path'),fs=require('node:fs');
        const file=paths.join(process.env.STERLING_BACKUP_DIR,customer.businessId,backup.storageKey);
        const directory=fs.mkdtempSync(paths.join(process.env.STERLING_BACKUP_DIR,'model-'));
        await require('../dist/backup/archive').restore(file,customer.businessId,Buffer.from(setup.recoveryKey,'base64'),true,process.env.RECOVERY_DB,directory);
        assert.equal(fs.readFileSync(paths.join(directory,customer.businessId,stored.referenceThumbnail),'base64'),preview);
        console.log('Restored model preview matches uploaded JPEG');
      }
      console.log('Assigned installation, scope denials, concurrent replay, photo gate and replacement history passed');
      return;
    }
    const item=await db.inventoryItem.create({data:{businessId:customer.businessId,name:'Historical filter',quantityInStock:0}});
    const roUnitId = unit.id;
    const contract = await api('amc', {
      customerId,
      roUnitId,
      startDate: '2020-01-01',
      endDate: '2040-01-01',
      totalVisitsAllowed: 1,
      amountPaise: 99900,
    });
    const scheduledAt = new Date().toISOString();
    const normal = { customerId, roUnitId: other.id, scheduledAt, issueDescription: 'Check' };
    const plain = await api('jobs', normal);
    const dashboard=(await api('reports/summary')).overview;
    assert.equal(dashboard.recentVisits[0].id,plain.id);
    assert.equal(dashboard.recentVisits[0].status,plain.status);
    assert.equal(dashboard.todayServices+dashboard.installations,dashboard.todayVisits);
    const covered = {
      ...normal,
      roUnitId,
      assignedTechnicianId,
      amcCovered: true,
      amcContractId: contract.id,
    };
    await api('jobs', { ...covered, roUnitId: other.id }, 400);
    const jobs = await Promise.all([api('jobs', covered), api('jobs', covered)]);
    const visits = async () =>
      (await db.aMCContract.findUniqueOrThrow({ where: { id: contract.id } })).visitsUsed;
    assert.equal(await visits(), 0);
    assert.equal((await t('jobs')).items.length, 2);
    assert.equal((await t('jobs?schedule=open')).items.length,2);
    await t('jobs?schedule=unknown',undefined,400);
    await t('jobs/' + plain.id, undefined, 404);
    await t('invoices', undefined, 403);
    const status = (job, status) => t('jobs/' + job.id + '/status', { status }, 200, 'PATCH');
    for (const j of jobs) await status(j, 'IN_PROGRESS');
    async function race(calls) {
      const results = await Promise.allSettled(calls);
      const ok = results.filter((r) => r.status === 'fulfilled');
      assert.equal(ok.length, 1, JSON.stringify(results));
      assert.match(results.find((r) => r.status === 'rejected').reason.message, / 400 /);
      return ok[0].value;
    }
    await api('inventory',undefined,404);
    await api('inventory/'+item.id+'/adjust',{delta:1},404);
    await t('inventory/jobs/'+jobs[0].id+'/use',{inventoryItemId:item.id,quantityUsed:2},404);
    assert.equal(
      (await db.inventoryItem.findUniqueOrThrow({ where: { id: item.id } })).quantityInStock,
      0,
    );
    const done = await race(jobs.map((j) => status(j, 'COMPLETED')));
    const upcoming=(await t('jobs?schedule=open')).items;
    assert.equal(upcoming.length,1);
    assert.equal(upcoming[0].roUnit.serviceJobs[0].issueDescription,'Check');
    assert.equal(await visits(), 1);
    const serviceJobId = done.id;
    const bill = await api('invoices', {
      customerId,
      serviceJobId,
      lineItems: [{ description: 'Work', quantity: 2, unitRatePaise: 10000 }],
      taxAmountPaise: 500,
    });
    assert.equal(bill.totalPaise, '20500');
    const pay = (amountPaise, referencePaymentId) =>
      api('invoices/' + bill.id + '/payments', { amountPaise, method: 'UPI', referencePaymentId });
    const partial = await race([pay(15000), pay(15000)]);
    assert.equal(partial.invoice.status, 'PARTIALLY_PAID');
    assert.equal((await pay(5500)).invoice.status, 'PAID');
    await pay(-10000, partial.payment.id);
    await assert.rejects(pay(-5500, partial.payment.id), / 400 /);
    assert.equal(
      (await db.invoice.findUniqueOrThrow({ where: { id: bill.id } })).paidAmountPaise,
      10500n,
    );
    await api('reminders', { customerId, serviceJobId, title: 'Next visit', dueDate: scheduledAt });
    assert.equal((await api('reports/summary')).financial.totalOutstandingPaise, '10000');
    assert.ok(
      (await api('customers/' + customerId)).serviceJobs.some((j) => j.id === serviceJobId),
    );
    await api(
      'jobs/' + plain.id + '/reschedule',
      { reason: 'Later', newScheduledAt: '2030-01-01T10:00:00Z' },
      200,
      'PATCH',
    );
    await api('jobs/' + plain.id + '/status', { status: 'CANCELLED' }, 200, 'PATCH');
    const second = client(
      (await anon('auth/register', { ...account(), businessName: 'Other' })).accessToken,
    );
    assert.equal((await second('jobs?schedule=open')).items.length,0);
    assert.deepEqual((await second('reports/summary')).overview.recentVisits,[]);
    await second('customers/' + customerId, undefined, 404);
    await t('jobs/activities',{},403);
    for(const route of ['catalogue/models','catalogue/activities']) {
      await t(route,undefined,403);
      assert.deepEqual(await second(route),[]);
    }
    await t('catalogue/models',{},403);
    await t('catalogue/defaults',{},403);
    assert.equal((await api('catalogue/defaults',{})).count,20);
    assert.equal((await api('catalogue/defaults',{})).count,0);
    assert.deepEqual(await second('catalogue/activities'),[]);
    const catalogueModel=await api('catalogue/models',{name:'Test A',active:true});
    const modelChange={id:catalogueModel.id,name:'Test B',active:false};
    await second('catalogue/models',modelChange,404);
    const machine=await api('ro-units',{customerId,roModelId:catalogueModel.id,color:'Blue'});
    await api('catalogue/models',modelChange);
    assert.equal((await api('ro-units/'+machine.id)).model,'Test A');
    await api('ro-units/'+machine.id,{color:'Midnight Black',status:'INACTIVE'},200,'PATCH');
    assert.equal((await api('ro-units/'+machine.id)).color,'Midnight Black');
    assert.equal((await api('ro-units/'+machine.id)).status,'INACTIVE');
    await api('ro-units/'+machine.id,{status:'ACTIVE'},200,'PATCH');
    await api('ro-units/'+machine.id,{capacityLitres:200},400,'PATCH');
    await api('ro-units',{customerId,roModelId:catalogueModel.id},404);
    await api('ro-units',{customerId,category:'SOLAR',capacityLitres:100},400);
    await api('ro-units',{customerId,category:'GEYSER',geyserType:'GAS',capacityLitres:300},400);
    const sitePath='customers/'+customerId+'/addresses';
    await second(sitePath,{lines:'Test'},404);
    await t(sitePath,{lines:'Test'},403);
    const site=await api(sitePath,{lines:'સૌરાષ્ટ્ર',city:'Rajkot'});
    const location=sitePath+'/'+site.id+'/location';
    const gps={latitude:22.3,longitude:70.8};
    await second(location,gps,404,'PATCH');
    await t(location,gps,404,'PATCH');
    await api(location,gps,200,'PATCH');
    assert.equal((await api('customers?search='+encodeURIComponent('સૌરાષ્ટ્ર'))).items[0].id,customerId);
    const near='reports/nearby?latitude=22.301&longitude=70.8&radius=0.12';
    await t(near,undefined,403);
    assert.equal((await second(near)).items.length,0);
    const matches=await api(near);
    assert.equal(matches.items.length,1);
    assert.ok(Math.abs(matches.items[0].km-0.111195)<0.0001);
    assert.equal((await api(near.replace('0.12','0.11'))).items.length,0);
    const range='reports/finance?from=2020-01-01&to=2099-01-01';
    await t(range,undefined,403);
    assert.equal((await second(range)).collections,'0');
    const replacement=await api('ro-units',{customerId,category:'SOLAR',capacityLitres:150,addressId:site.id,replacesId:other.id});
    assert.equal((await db.rOUnit.findUniqueOrThrow({where:{id:other.id}})).replacedByProductId,replacement.id);
    await t('backups',undefined,403);
    await t('backups/setup',{},403);
    await t('backups',{},403);
    const photoPath='products/'+roUnitId+'/photos';
    await second(photoPath,undefined,404);
    const photoId=randomUUID();
    const jpeg=await require('sharp')({create:{width:33,height:32,channels:3,background:'#00788c'}}).jpeg().toBuffer();
    const authHeader={Authorization:'Bearer '+auth.accessToken};
    const storage=app.get(require('../dist/ro-units/storage.service').StorageService);
    const put=storage.put.bind(storage);
    let interrupt=true;
    storage.put=async (tenant,key,data)=>{
      if(interrupt && key.endsWith('-thumb.jpg')){interrupt=false; throw Error('Simulated incomplete write');}
      return put(tenant,key,data);
    };
    for(let attempt=-1;attempt<2;attempt++){
      const body=new FormData();
      body.append('photo',new Blob([jpeg]),'test.jpg');
      const res=await fetch(url+'/'+photoPath+'/'+photoId,{method:'POST',headers:authHeader,body});
      if(attempt===-1){assert.equal(res.status,500);continue;}
      assert.equal((await res.json()).id,photoId);
    }
    assert.equal((await t(photoPath)).length,1);
    await t(photoPath+'/'+photoId,undefined,403,'DELETE');
    await second(photoPath+'/'+photoId+'/full',undefined,404);
    await t(photoPath+'/'+photoId+'/primary',{},403);
    await second(photoPath+'/'+photoId+'/primary',{},404);
    await api(photoPath+'/'+photoId+'/primary',{});
    const thumbnail=await fetch(url+'/'+photoPath+'/'+photoId+'/thumb',{headers:authHeader});
    assert.equal( thumbnail.headers.get('content-type'),'image/jpeg');
    const {recoveryKey}=await api('backups/setup',{});
    await api('backups/setup',{},409);
    const limits={daily:10,weekly:5,monthly:8};
    assert.deepEqual((await api('backups')).retention,{daily:7,weekly:4,monthly:6});
    await api('backups/retention',{...limits,daily:0},400);
    await t('backups/retention',limits,403);
    await second('backups/retention',limits,404);
    await api('backups/retention',limits);
    assert.deepEqual((await api('backups')).retention,limits);
    assert.equal((await api('reports/summary')).overview.backupDue,true);
    const run=await api('backups',{});
    assert.equal((await api('reports/summary')).overview.backupDue,false);
    assert.equal((await second('reports/summary')).overview.backupDue,true);
    const delivered=await fetch(url+'/backups/'+run.id+'/download',{headers:authHeader});
    assert.equal(delivered.status,200);
    assert.ok((await delivered.arrayBuffer()).byteLength>1000);
    assert.equal(run.status,'VERIFIED');
    assert.equal((await second('backups')).runs.length,0);
    await second('backups/'+run.id+'/download',undefined,404);
    await t('backups/'+run.id+'/download',undefined,403);
    const path=require('node:path'),fs=require('node:fs');
    const file=path.join(process.env.STERLING_BACKUP_DIR,customer.businessId,run.storageKey);
    const {verify,restore}=require('../dist/backup/archive');
    const key=Buffer.from(recoveryKey,'base64');
    await verify(file,customer.businessId,key,true);
    await assert.rejects(verify(file,customer.businessId,Buffer.alloc(32),true));
    const bad=file+'.bad';
    fs.writeFileSync(bad,fs.readFileSync(file).subarray(0,-50));
    await assert.rejects(verify(bad,customer.businessId,key,true));
    if(process.env.RECOVERY_DB){
      const folder=process.env.STERLING_BACKUP_DIR;
      const dest=path.join(folder,'recovered');
      fs.mkdirSync(dest);
      const recover=()=>restore(file,customer.businessId,key,true,process.env.RECOVERY_DB,dest);
      await recover();
      const recovered = new (require('@prisma/client').PrismaClient)({ datasourceUrl: process.env.RECOVERY_DB });
      try {
        const restoredCustomer = await recovered.customer.findFirstOrThrow({ where: fixtureCustomer });
        assert.equal(restoredCustomer.externalReference, 'legacy-42');
      } finally {
        await recovered.$disconnect();
      }
      assert.equal(fs.readdirSync(path.join(dest,customer.businessId)).length,2);
      for(const f of fs.readdirSync(path.join(dest,customer.businessId)))assert.ok(fs.readFileSync(path.join(dest,customer.businessId,f)).equals(fs.readFileSync(path.join(process.env.STERLING_STORAGE,customer.businessId,f))));
      await assert.rejects(recover(),/Target must be empty/);
      console.log('Verified isolated restore including photo and overwrite refusal');
    }
    await api(photoPath+'/'+photoId,undefined,200,'DELETE');
    assert.equal((await api(photoPath)).length,0);
    const again=new FormData();
    again.append('photo',new Blob([jpeg]),'photo.jpg');
    const reupload=await fetch(url+'/'+photoPath+'/'+randomUUID(),{method:'POST',headers:authHeader,body:again});
    assert.equal(reupload.status,201);
    const income={customerId,jobId:plain.id,type:'SERVICE_INCOME',amountPaise:50000,method:'CHEQUE',requestId:randomUUID()};
    await t('invoices/income',income,403);
    await second('invoices/income',income,404);
    const first=await api('invoices/income',income);
    assert.ok((await api('invoices/income?customerId='+customerId+'&jobId='+plain.id)).some(p=>p.id===first.id));
    await t('invoices/income?customerId='+customerId,undefined,403);
    await api('invoices/income',income,409);
    const later={requestId:randomUUID(),customerId,serviceJobId:plain.id,discountPaise:100,lineItems:[{description:'Service',quantity:1,unitRatePaise:50100}]};
    const before=await api(range);
    assert.equal(before.unbilled,'50000');
    const receipt=await api('invoices',later);
    assert.equal((await api('invoices/income?customerId='+customerId+'&jobId='+plain.id)).length,0);
    const after=await api(range);
    assert.equal(after.unbilled,'0');
    assert.equal(after.collections,before.collections);
    const measure=(section,label)=>after.groups.find(g=>g.section===section&&g.label===label)?.value;
    assert.equal(measure('customers','NEW'),'1');
    assert.equal(measure('summary','AMC'),'1');
    assert.equal(measure('base','RO'),'2');
    assert.equal(measure('base','SOLAR'),'1');
    assert.equal(after.groups.filter(g=>g.section==='revenue').reduce((s,g)=>s+BigInt(g.value),0n),BigInt(after.billed));
    assert.ok((await second(range)).groups.every(g=>g.value==='0'));
    assert.equal(receipt.paidAmountPaise,'50000');
    assert.equal(receipt.status,'PAID');
    assert.equal((await api('invoices/'+receipt.id)).payments[0].id,first.id);
    assert.equal((await db.payment.findUniqueOrThrow({where:{id:first.id}})).invoiceId,null);
    await api('invoices',later,409);
    assert.equal((await api('invoices',{...later,requestId:randomUUID()})).paidAmountPaise,'0');
    await api('invoices/'+receipt.id+'/payments',{amountPaise:-50000,referencePaymentId:first.id,method:'BANK_TRANSFER'});
    await api('invoices/'+receipt.id+'/payments',{amountPaise:-1,referencePaymentId:first.id,method:'BANK_TRANSFER'},400);
    // Task 02: Technician permissions, permitted-customer directory, second-tech & tenant isolation
    const tech2 = account();
    const tech2Member = await api('technicians', tech2);
    const t2 = client((await login(tech2)).accessToken);
    const unrelatedCustomer = await api('customers', {
      name: 'Unrelated Customer',
      phone: '9876500099',
      city: 'Vadodara',
    });
    const unrelatedUnit = await api('ro-units', {
      customerId: unrelatedCustomer.id,
      brand: 'Sterling',
    });
    const tech2Job = await api('jobs', {
      customerId: unrelatedCustomer.id,
      roUnitId: unrelatedUnit.id,
      scheduledAt,
      assignedTechnicianId: tech2Member.id,
      issueDescription: 'Tech 2 visit',
    });
    const permittedCustomers = await t('customers');
    assert.deepEqual(
      permittedCustomers.items.map((c) => c.id),
      [customerId],
    );
    assert.equal((await t('customers?isArchived=true')).items.length, 1);
    const permittedDetail = await t('customers/' + customerId);
    assert.equal(permittedDetail.invoices, undefined);
    assert.equal(permittedDetail.amcContracts, undefined);
    assert.equal(permittedDetail.referenceSource, undefined);
    assert.ok(permittedDetail.addresses.length >= 1);
    assert.ok(permittedDetail.serviceJobs.some((j) => j.id === serviceJobId));
    await t('customers/' + unrelatedCustomer.id, undefined, 404);
    await t('customers', { name: 'Bad', phone: '9876500001' }, 403);
    await t('customers/' + customerId, { name: 'Changed' }, 403, 'PATCH');
    await t('customers/' + customerId, undefined, 403, 'DELETE');
    const permittedUnits = await t('ro-units?customerId=' + customerId);
    assert.deepEqual(
      permittedUnits.map((u) => u.id),
      [roUnitId],
    );
    const techUnitDetail = await t('ro-units/' + roUnitId);
    assert.equal(techUnitDetail.amcContracts, undefined);
    await t('ro-units/' + other.id, undefined, 404);
    await t('ro-units/' + unrelatedUnit.id, undefined, 404);
    await t('ro-units', { customerId, brand: 'Blocked' }, 403);
    await t('ro-units/' + roUnitId, { notes: 'Blocked' }, 403, 'PATCH');
    await t('ro-units/' + roUnitId, undefined, 403, 'DELETE');
    assert.ok(!(await t('jobs')).items.some((j) => j.id === tech2Job.id));
    await t('jobs/' + tech2Job.id, undefined, 404);
    await t('jobs/' + tech2Job.id + '/status', { status: 'IN_PROGRESS' }, 404, 'PATCH');
    await t('products/' + unrelatedUnit.id + '/photos', undefined, 404);
    await t2('customers/' + customerId, undefined, 404);
    await second('customers/' + unrelatedCustomer.id, undefined, 404);
    await second('jobs/' + tech2Job.id, undefined, 404);
    await second('ro-units/' + unrelatedUnit.id, undefined, 404);
    for (const denied of [
      'invoices',
      'amc',
      'reminders',
      'reports/summary',
      'reports/finance',
      'reports/nearby?latitude=22.3&longitude=70.8&radius=2',
      'backups',
      'technicians',
      'catalogue/models',
      'catalogue/activities',
    ]) {
      await t(denied, undefined, 403);
    }
    await t('businesses/current', { name: 'Blocked' }, 403, 'PATCH');
    await t('technicians', tech, 403);
    await t('jobs/' + plain.id + '/assign', { technicianMembershipId: assignedTechnicianId }, 403, 'PATCH');
    await t('jobs/' + plain.id + '/reschedule', { reason: 'Later', newScheduledAt: scheduledAt }, 403, 'PATCH');
    // Technician GPS capture, photo upload, activity + component completion, reschedule request
    await t('customers/' + customerId + '/addresses/' + customerId + '/location', { latitude: 22.31, longitude: 70.81, accuracyMeters: 12 }, 200, 'PATCH');
    const techPhotoBody = new FormData();
    techPhotoBody.append('photo', new Blob([jpeg]), 'tech.jpg');
    const techPhotoRes = await fetch(url + '/' + photoPath + '/' + randomUUID(), {
      method: 'POST',
      headers: { Authorization: 'Bearer ' + techAuth.accessToken },
      body: techPhotoBody,
    });
    assert.equal(techPhotoRes.status, 201);
    const techAct = await api('jobs/activities', { category: 'RO', name: 'Tech check', nameGu: 'ટેક તપાસ', active: true, sortOrder: 9 });
    const techExecJob = await api('jobs', { ...normal, roUnitId, assignedTechnicianId, issueDescription: 'Exec flow' });
    const techReqJob = await api('jobs', { ...normal, roUnitId, assignedTechnicianId, issueDescription: 'Resched flow' });
    const execDetail = await t('jobs/' + techExecJob.id);
    assert.equal(execDetail.roUnit.site.id, customerId);
    assert.equal(execDetail.roUnit.photos.length, 1);
    assert.ok(execDetail.roUnit.serviceJobs.length >= 1);
    await t('jobs/' + techExecJob.id + '/status', { status: 'IN_PROGRESS' }, 200, 'PATCH');
    await t('jobs/' + techExecJob.id + '/status', {
      status: 'COMPLETED',
      completionNotes: 'Tech completed service',
      activityIds: [techAct.id],
      components: [{ type: 'TDS', identifier: '45' }],
    }, 200, 'PATCH');
    await t('jobs/' + techExecJob.id + '/status', { status: 'CANCELLED' }, 400, 'PATCH');
    await t('jobs/' + techReqJob.id + '/status', { status: 'CANCELLED' }, 403, 'PATCH');
    await t('jobs/' + techReqJob.id + '/status', { status: 'RESCHEDULE_REQUIRED', reason: 'Customer away' }, 200, 'PATCH');
    const doneTechExec = await t('jobs/' + techExecJob.id);
    assert.equal(doneTechExec.status, 'COMPLETED');
    assert.equal(doneTechExec.activities[0].nameSnapshot, 'Tech check');
    assert.equal(doneTechExec.roUnit.components[0].identifier, '45');
    await api('technicians/' + assignedTechnicianId, { status: 'INACTIVE' }, 200, 'PATCH');
    await t('jobs', undefined, 401);
    await t('customers', undefined, 401);
    await t('auth/me', undefined, 401);
    await anon('auth/refresh', { refreshToken: techAuth.refreshToken }, 401);
    await anon('auth/login', { email: tech.email, password: tech.password }, 401);
    await db.businessMembership.update({ where: { id: assignedTechnicianId }, data: { status: 'ACTIVE', role: 'OWNER' } });
    await t('auth/me', undefined, 401);
    await t('jobs', undefined, 401);
    await db.businessMembership.update({ where: { id: assignedTechnicianId }, data: { role: 'TECHNICIAN' } });
    const businessId = customer.businessId;
    await db.customer.createMany({
      data: Array.from({ length: 1000 }, (_, i) => ({
        businessId,
        name: 'Customer ' + i,
        phone: String(9000000000 + i),
      })),
    });
    await db.serviceJob.createMany({
      data: Array.from({ length: 2500 }, (_, i) => ({
        businessId,
        customerId,
        issueDescription: 'Inspection ' + i,
        scheduledAt: new Date(),
      })),
    });
    await db.inventoryItem.createMany({
      data: Array.from({ length: 1000 }, (_, i) => ({ businessId, name: 'Filter ' + i })),
    });
    const start = performance.now();
    const page = await api('customers?page=11&limit=100');
    assert.equal(page.meta.total, 1002);
    assert.equal(page.items.length, 2);
    const found = await api('customers?search=9000000999');
    assert.equal(found.items[0].name, 'Customer 999');
    const summary = await api('reports/summary');
    assert.equal(summary.overview.totalJobs, 2506);
    assert.equal(summary.inventory,undefined);
    assert.equal(await db.inventoryItem.count({where:{businessId}}),1001);
    console.log(
      'Last customer page, phone search, summary in ms:',
      Math.round(performance.now() - start),
    );
    const activity={category:'RO',name:'Cleaning',nameGu:'સફાઈ',active:true,sortOrder:1};

    const action=await api('jobs/activities',activity);
    await second('jobs/activities',{...activity,id:action.id},404);
    assert.equal((await second('jobs/activities/RO')).length,0);
    const visit=await api('jobs',{...normal,roUnitId});
    const step=(status,extra={})=>api('jobs/'+visit.id+'/status',{status,...extra},200,'PATCH');
    await step('IN_PROGRESS');
    await step('COMPLETED',{activityIds:[action.id],components:[{type:'PUMP',identifier:'P1'}]});
    await step('COMPLETED');
    await api('jobs/activities',{...activity,id:action.id,name:'Changed'});
    const history=await api('jobs/'+visit.id);
    assert.equal(history.activities[0].nameSnapshot,'Cleaning');
    assert.equal(history.roUnit.components.length,2);
    const settings={name:'QA',upiId:'fixture@demo',payee:'QA',address:'Test only',signature:'Authorized Signatory'};
    await api('businesses/current',settings,200,'PATCH');
    await api('businesses/current',{...settings,upiId:'invalid'},400,'PATCH');
    const advance={...income,jobId:visit.id,type:'ADVANCE',requestId:randomUUID(),amountPaise:100000};
    await api('invoices/income',advance);
    await api('invoices',{customerId,serviceJobId:visit.id,lineItems:[{description:'Unit',quantity:1,unitRatePaise:50000}]},400);
    const memo=await api('invoices',{customerId,serviceJobId:visit.id,lineItems:[{description:'Unit',quantity:1,unitRatePaise:1050000}],discountPaise:50000,taxPercentBps:500});
    assert.equal(memo.taxAmountPaise,'50000');
    assert.equal(memo.totalPaise,'1050000');
    assert.equal(memo.paidAmountPaise,'100000');
    assert.equal(memo.receiptSnapshot.components.PUMP,'P1');
    assert.equal(memo.receiptSnapshot.product.category,'RO');
    assert.equal(memo.receiptSnapshot.settings.payee,'QA');
    assert.equal(memo.receiptSnapshot.settings.signature,'Authorized Signatory');
    const partialMemo=await api('invoices/'+memo.id+'/payments',{amountPaise:100000,method:'CASH',requestId:randomUUID()});
    const correction=await api('invoices/'+memo.id+'/payments',{amountPaise:-25000,type:'CORRECTION',referencePaymentId:partialMemo.payment.id,method:'CASH',notes:'Rate adjustment',requestId:randomUUID()});
    assert.equal(correction.payment.type,'CORRECTION');
    assert.equal(correction.invoice.paidAmountPaise,'175000');
    const shared={name:'Second',phone:'+91 98765-43210',requestId:randomUUID()};
    assert.ok((await api('customers',shared)).duplicateWarning);
    await api('customers',shared,409);
    await require('./backup.cjs')({app,db,api,t,second,url,authHeader,businessId:customer.businessId,run,file,key,restore,verify});
    await require('./reports.cjs')(db, client, anon, account);
    if(process.argv.includes('--benchmark')){
      const remaining=5000-await db.customer.count({where:{businessId}});
      await db.customer.createMany({data:Array.from({length:remaining},(_,i)=>({businessId,name:'Fixture '+i,phone:String(8000000000+i),phoneNormalized:String(8000000000+i)}))});
      await db.$executeRaw`INSERT INTO "CustomerAddress" (id,business_id,"customerId",latitude,longitude)
        SELECT id,business_id,id,22.3+(row_number() over(order by id)%200)/1000.0,70.8+(row_number() over(order by id)%60)/1000.0 FROM customers WHERE business_id=${businessId} ON CONFLICT DO NOTHING`;
      assert.equal(await db.customer.count({where:{businessId}}),5000);
      await api('technicians',account());await api('technicians',account());
      const sites=await db.customerAddress.findMany({where:{businessId},orderBy:[{customer:{phone:'asc'}},{createdAt:'asc'}]});
      await db.rOUnit.createMany({data:sites.map((site,i)=>({businessId,customerId:site.customerId,addressId:site.id,category:['RO','SOLAR','GEYSER'][i%3],model:'QA '+i%6,capacityLitres:100,geyserType:i%3===2?(i%2?'GAS':'ELECTRIC'):null}))});
      const units=await db.rOUnit.findMany({where:{businessId,status:'ACTIVE'},orderBy:[{customer:{phone:'asc'}},{createdAt:'asc'}]});
      const workCount=8000-await db.serviceJob.count({where:{businessId}});
      const work=Array.from({length:workCount},(_,i)=>({businessId,customerId:units[i%units.length].customerId,roUnitId:units[i%units.length].id,issueDescription:'Inspection '+i,status:i%3===0?'SCHEDULED':'COMPLETED',scheduledAt:new Date(Date.UTC(2026,i%12,1+i%26))}));
      await db.serviceJob.createMany({data:work});
      const recordedByUserId=first.recordedByUserId;
      const visits=await db.serviceJob.findMany({where:{businessId,status:'COMPLETED'},orderBy:{scheduledAt:'asc'},select:{id:true,customerId:true}});
      const payCount=10000-await db.payment.count({where:{businessId}});
      await db.payment.createMany({data:Array.from({length:payCount},(_,i)=>({businessId,customerId:visits[i%visits.length].customerId,jobId:visits[i%visits.length].id,method:'CASH',type:'SERVICE_INCOME',amountPaise:10000+i%25,recordedByUserId,paidAt:new Date(Date.UTC(2026,i%12,1+i%26))}))});
      assert.equal(await db.payment.count({where:{businessId}}),10000);
      assert.equal(await db.serviceJob.count({where:{businessId}}),8000);
      await db.$executeRawUnsafe('ANALYZE customers, service_jobs, payments, ro_units, "CustomerAddress"');
      for(const [key,path] of Object.entries({search:'customers?search=8000000311',profile:'customers/'+customerId,dashboard:'reports/summary',nearby:'reports/nearby?latitude=22.3&longitude=70.8&radius=2',finance:range})){
        const timings=[];
        for(let n=0;n<100;n++){
          const mark=performance.now();
          await api(path);
          timings.push(performance.now()-mark);
        }
        timings.sort((a,b)=>a-b);
        console.log(key,'p50',timings[49].toFixed(2),'p95',timings[94].toFixed(2),'ms');
      }
      for (const q of [
        `select id from customers where business_id=$1 and "phoneNormalized" like '%8000000311%'`,
        'select * from "CustomerAddress" where business_id=$1 and latitude between 22.28 and 22.32 and longitude between 70.78 and 70.82',
        'select sum(amount_paise) from payments where business_id=$1',
        'select count(*) from service_jobs where business_id=$1',
        'select id from customers where business_id=$1 limit 1'
      ]){
        const plan=await db.$queryRawUnsafe('EXPLAIN ANALYZE '+q,businessId);
        console.log(plan[0]['QUERY PLAN'],plan.at(-1)['QUERY PLAN']);
      }
    }
    // Task 05: manual links, visit history and competing completions.
    const patch=(path,data,code=200)=>api(path,data,code,'PATCH');
    const change=(job,status,extra={},code=200)=>patch('jobs/'+job.id+'/status',{status,...extra},code);
    const linked={customerId,productId:replacement.id,addressId:site.id,category:'FILTER',title:'Manual',dueDate:scheduledAt};
    const reminder=await api('reminders',linked);
    assert.equal(reminder.productId,replacement.id);
    await second('reminders', {title:'Foreign',dueDate:scheduledAt,productId:replacement.id},404);
    await second('reminders/'+reminder.id,{title:'Foreign'},404,'PATCH');
    const edited=await patch('reminders/'+reminder.id,{title:'Changed',category:'SERVICE',dueDate:'2030-02-01T18:30:00Z'});
    assert.equal(edited.title,'Changed');
    assert.equal(edited.dueDate,'2030-02-01T18:30:00.000Z');
    await patch('reminders/'+reminder.id,{status:'DISMISSED'});
    await patch('reminders/'+reminder.id,{status:'COMPLETED'},400);
    const another=await api('reminders',linked);
    assert.equal((await patch('reminders/'+another.id,{status:'COMPLETED'})).status,'COMPLETED');
    const reminderCount=(await api('reminders')).length;
    await api('catalogue/defaults',{});
    for(const category of ['RO','SOLAR','GEYSER']){
      const ids=(await api('catalogue/activities')).filter(row=>row.category===category).map(row=>row.id).reverse();
      await second('catalogue/activities/order',{category,ids},404);
      await api('catalogue/activities/order',{category,ids});
      assert.deepEqual((await api('catalogue/activities')).filter(row=>row.category===category).map(row=>row.id),ids);
    }
    const product=await api('ro-units',{customerId,model:'Install unit',color:'Blue',addressId:site.id,installationDate:'2026-01-01'});
    const unscheduled={customerId,roUnitId:product.id,issueDescription:'Install',serviceType:'INSTALLATION'};
    const install=await api('jobs',unscheduled);
    assert.equal(install.scheduledAt,null);
    await change(install,'IN_PROGRESS');
    await change(install,'COMPLETED',{},400);
    const upload=new FormData();
    upload.append('photo',new Blob([jpeg]),'install.jpg');
    assert.ok((await fetch(url+'/products/'+product.id+'/photos/'+randomUUID(),{method:'POST',headers:authHeader,body:upload})).ok);
    const components=['PUMP','MEMBRANE','ALK_B12','SMPS','EXTERNAL_FILTER','COVER','OPENER','TDS'].map(type=>({type,identifier:['COVER','OPENER'].includes(type)?'true':type==='TDS'?'80':'A1'}));
    await change(install,'COMPLETED',{components});
    const repair=await api('jobs',{...unscheduled,serviceType:'REPAIR'});
    await change(repair,'IN_PROGRESS');
    await change(repair,'COMPLETED',{components:[{type:'PUMP',identifier:'A2'}]});
    const parts=await db.productComponent.findMany({where:{businessId,productId:product.id}});
    assert.equal(parts.filter(row=>!row.replacedAt).length,8);
    assert.ok(parts.some(row=>row.visitId===install.id&&row.type==='PUMP'&&row.replacedAt&&row.actedBy));
    const policy={customerId,roUnitId:product.id,startDate:'2020-01-01',endDate:'2040-01-01',totalVisitsAllowed:2,amountPaise:12345};
    const plan=await api('amc',policy);
    const underPlan={...unscheduled,serviceType:'SERVICE',amcContractId:plan.id,amcCovered:true};
    const cancelled=await api('jobs',underPlan);
    await patch('jobs/'+cancelled.id+'/reschedule',{newScheduledAt:scheduledAt,reason:'Moved'});
    await change(cancelled,'CANCELLED',{reason:'Unavailable'});
    const logged=await api('jobs/'+cancelled.id);
    assert.ok(logged.scheduleHistory.some(row=>row.reason==='Moved'));
    assert.ok(logged.statusHistory.some(row=>row.reason==='Unavailable'));
    assert.equal((await api('amc/'+plan.id)).visitsUsed,0);
    const [firstWork,lastWork]=await Promise.all([api('jobs',underPlan),api('jobs',underPlan)]);
    for(const work of [firstWork,lastWork])await change(work,'IN_PROGRESS');
    await Promise.all([change(firstWork,'COMPLETED'),change(firstWork,'COMPLETED'),change(lastWork,'COMPLETED')]);
    assert.equal((await api('amc/'+plan.id)).visitsUsed,2);
    await api('jobs',underPlan,400);
    const expired=await api('amc',{...policy,endDate:'2021-01-01'});
    await api('jobs',{...underPlan,amcContractId:expired.id},400);
    const inactive=await api('amc',{...policy,totalVisitsAllowed:3});
    const stopped=await api('jobs',{...underPlan,amcContractId:inactive.id});
    await change(stopped,'IN_PROGRESS');
    await patch('amc/'+inactive.id,{status:'CANCELLED'});
    await change(stopped,'COMPLETED',{},400);
    assert.equal((await api('amc/'+inactive.id)).visitsUsed,0);
    assert.equal((await api('reminders')).length,reminderCount);
    await api('auth/logout', { refreshToken: auth.refreshToken });
    console.log('PostgreSQL workflow passed');
  } finally {
    await app.close();
  }
}
main().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
