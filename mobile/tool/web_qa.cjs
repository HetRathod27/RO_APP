// Run only with the guarded generated-data Nest API and a loopback Flutter build.
const { chromium } = require("playwright-core");
const { randomUUID } = require("node:crypto");
const { mkdirSync } = require("node:fs");
const assert = require("node:assert/strict");
const origin = "http://127.0.0.1:35484";
const base = "http://127.0.0.1:35483/api/v1/";
const receiptSettings = process.argv.includes('--receipt-settings');
const customerForms = process.argv.includes('--customer-forms');
const modelVisits = process.argv.includes("--model-visits");
const performanceRun = process.argv.includes("--performance");
const ui = process.argv.find(arg=>['--ui-before','--ui-after'].includes(arg));
const visual = process.argv.find(arg=>['--before','--after'].includes(arg));
const out = ui ? 'build/browser-qa/'+ui.slice(2)+(process.argv.includes('--tech')?'/tech':'/owner') : visual ? 'build/browser-qa/'+visual.slice(2) : 'build/browser-qa';
mkdirSync(out, { recursive: true });
async function main(technician = false) {
  const browser = await chromium.launch({ channel: "chrome", headless: true });
  try {
    const context = await browser.newContext({
      viewport: { width: 390, height: 844 },
      serviceWorkers: "block",
      ...(process.argv.includes('--service-owner')?{timezoneId:'America/Los_Angeles'}:{}),
      permissions: technician ? [] : ["geolocation"],
      geolocation: technician
          ? undefined
          : { latitude: 22.3039, longitude: 70.8022, accuracy: 18 },
    });
    const page = await context.newPage();
    page.setDefaultTimeout(12000);
    const failures = [];
    let allowNetworkFailure = false;
    page.on("console", (m) => {
      if (["error", "warning"].includes(m.type())) {
        if (
          allowNetworkFailure ||
          /fonts\.gstatic\.com/.test(m.text()) ||
          /fonts\.gstatic\.com/.test(m.location()?.url || "")
        )
          return;
        failures.push(m.type());
        if (failures.length < 4)
          console.log(m.text().split("\n")[0].slice(0, 90));
      }
    });
    page.on("pageerror", (e) => {
      failures.push(e.name);
      console.log("Page error", e.stack?.slice(0, 390));
    });
    page.on("response", (res) => {
      if (res.status() >= 400 && res.url().startsWith(base))
        console.log("HTTP", res.status(), new URL(res.url()).pathname);
    });
    let failNextPhotoUpload = false;
    await page.route("**/*", (route) => {
      const u = route.request().url();
      if (
        failNextPhotoUpload &&
        route.request().method() === "POST" &&
        u.includes("/photos/")
      ) {
        failNextPhotoUpload = false;
        return route.abort("failed");
      }
      return u.startsWith(origin + "/") ||
        u.startsWith(base) ||
        /^(blob:|data:)/.test(u)
        ? route.continue()
        : route.abort();
    });
    const password = randomUUID().replaceAll("-", "") + "Qa9";
    const email = randomUUID().slice(0, 9) + "@example.org";
    let token = "";
    async function api(path, body) {
      const res = await fetch(base + path, {
        method: body ? "POST" : "GET",
        headers: {
          "Content-Type": "application/json",
          Authorization: "Bearer " + token,
        },
        body: JSON.stringify(body),
      });
      assert.ok(res.ok, path + " " + res.status);
      return res.json();
    }
    token = (
      await api("auth/register", {
        name: "QA Owner",
        businessName: "Sterling Water Solutions",
        email,
        password,
      })
    ).accessToken;
    const customer = await api("customers", {
      name: "Demo Customer",
      phone: "9876543201",
      city: "Rajkot",
      address: "Test Street",
      referenceSource: "Walk-in",
    });
    const unrelatedCustomer = await api("customers", {
      name: "Hidden Customer",
      phone: "9876543209",
      city: "Surat",
      address: "Private Road",
    });
    const site = await api("customers/" + customer.id + "/addresses", {
      lines: ui ? 'Installation Avenue, Block 7, Second Floor, Opposite Water Tank, Kalavad Road' : "Installation Avenue",
      city: "Rajkot",
    });
    await fetch(
      base + "customers/" + customer.id + "/addresses/" + site.id + "/location",
      {
        method: "PATCH",
        headers: {
          "Content-Type": "application/json",
          Authorization: "Bearer " + token,
        },
        body: JSON.stringify({ latitude: 22.3, longitude: 70.8 }),
      },
    );
    const unit = await api("ro-units", {
      addressId: site.id,
      customerId: customer.id,
      model: "Demo RO",
      color: "Blue",
      installationDate: "2026-08-01",
    });
    const unrelatedUnit = await api("ro-units", {
      customerId: unrelatedCustomer.id,
      model: "Other RO",
      color: "White",
      installationDate: "2026-08-01",
    });
    if (technician) await api("catalogue/defaults", {});
    const workEmail = randomUUID() + "@example.org";
    const member = await api("technicians", {
      email: workEmail,
      password,
      name: "Field Tech",
    });
    const otherTech = await api("technicians", {
      email: randomUUID() + "@example.org",
      password,
      name: "Other Tech",
    });
    const donePrior = await api("jobs", {
      customerId: customer.id,
      roUnitId: unit.id,
      issueDescription: "Earlier filter check",
      scheduledAt: new Date(Date.now() - 86400000).toISOString(),
    });
    await fetch(base + "jobs/" + donePrior.id + "/status", {
      method: "PATCH",
      headers: {
        "Content-Type": "application/json",
        Authorization: "Bearer " + token,
      },
      body: JSON.stringify({ status: "IN_PROGRESS" }),
    });
    await fetch(base + "jobs/" + donePrior.id + "/status", {
      method: "PATCH",
      headers: {
        "Content-Type": "application/json",
        Authorization: "Bearer " + token,
      },
      body: JSON.stringify({
        status: "COMPLETED",
        completionNotes: "Replaced pre-filter",
      }),
    });
    const assignedVisit=await api("jobs", {
      customerId: customer.id,
      roUnitId: unit.id,
      issueDescription: "Check inlet",
      scheduledAt: new Date().toISOString(),
      assignedTechnicianId: member.id,
    });
    await api("jobs", {
      customerId: customer.id,
      roUnitId: unit.id,
      issueDescription: "Second assigned task",
      scheduledAt: new Date(Date.now() + 3600000).toISOString(),
      assignedTechnicianId: member.id,
    });
    await api("jobs", {
      customerId: unrelatedCustomer.id,
      roUnitId: unrelatedUnit.id,
      issueDescription: "Unauthorized other visit",
      scheduledAt: new Date().toISOString(),
      assignedTechnicianId: otherTech.id,
    });
    await api("invoices", {
      customerId: customer.id,
      lineItems: [{ description: "Filter", unitRatePaise: 15000, quantity: 2 }],
      discountPaise: 5000,
      requestId: randomUUID(),
    });
    if (!customerForms && !receiptSettings && !process.argv.includes('--backup')) {
      await api("backups/setup", {});
      await api("backups", {});
    }
    if (performanceRun) {
      for (let i = 0; i < 105; i++) {
        await api("customers", { name: "Sample " + i, phone: String(8123400000 + i) });
      }
    }
    const pause = (ms) => page.waitForTimeout(ms);
    async function snap(name) {
      await pause(600);
      await page.screenshot({ path: out + "/" + name + ".png" });
    }

    await page.goto(origin);
    await page.waitForSelector("flutter-view", { timeout: 40000 });
    await pause(2200);
    await snap("login");
    const semantics = page.locator("flt-semantics-placeholder");
    if (await semantics.count()) await semantics.evaluate((el) => el.click());
    await pause(600);
    const tree = () => page.locator("body").ariaSnapshot();
    const typeBox = async (locator, value) => {
      const target = locator.first();
      await target.waitFor({ state: "attached" });
      try {
        await target.click({ timeout: 1500 });
        await pause(120);
        await page.keyboard.insertText(value);
        return;
      } catch (_) {}
      await target.fill(value, { force: true });
    };
    await page.getByRole("textbox").first().click();
    await page.keyboard.insertText(technician ? workEmail : email);
    await page.keyboard.press("Tab");
    await page.keyboard.insertText(password);
    await page.keyboard.press("Enter");
    await pause(1000);
    if (await page.getByRole("button", { name: "Login", exact: true }).count())
      await page.getByRole("button", { name: "Login", exact: true }).click();
    await pause(1500);
    if(ui){
      const view=async(route,label)=>{
        await page.goto(origin+'/#/'+route);
        await pause(550);
        await snap(label);
      };
      for(const lang of ['en','gu']){
        if(lang==='gu'){
          await page.goto(origin+'/#/settings');
          await pause(800);
          await page.getByRole('radio',{name:/Gujarati/}).click();
          await pause(650);
        }
        for(const width of [360,1280]){
          await page.setViewportSize({width,height:width===360?800:900});
          const label=lang+'-'+width+'-';
          await view('dashboard',label+'home');
          const home = await tree();
          assert.match(home,technician ? (lang==='gu'?/સોંપેલું કામ/:/Assigned Work/) : (lang==='gu'?/આજની સેવા/:/Service visits today/));
          if (technician) assert.doesNotMatch(home,/Billing|બિલિંગ/);
          if(lang==='en' && !technician)assert.equal(home.includes('Billing Tab'),width===360);
          await view('customers',label+'customers');
          await view('jobs/'+assignedVisit.id,label+'visit');
          assert.match(await tree(),/Kalavad Road/);
          await view('jobs',label+'jobs');
          if(!technician){
            await view('invoices',label+'billing');
            await view('more',label+'more');
            await page.getByRole('button',{name:lang==='en'?/Reports/:/અહેવાલ/}).first().click();
            await pause(850);
            await snap(label+'reports');
            await page.getByRole('button').first().click();
            await pause(450);
            await view('customers/'+customer.id,label+'profile');
            if(lang==='en') assert.match(await tree(),/Last service: Today/);
            if(width===360){
              await view('customers/create',label+'form');
              await view('jobs/create?customerId='+customer.id+'&roUnitId='+unit.id,label+'schedule');
              assert.match(await tree(),/Kalavad Road/);
            }
          }
          await view('settings',label+'settings');
          console.log(label,'captured');
        }
      }
      assert.deepEqual(failures,[]);
      return;
    }
    if (customerForms) {
      let forbidden = unrelatedCustomer;
      if (!technician) {
        const ownToken = token;
        token = (await api('auth/register',{email:randomUUID()+'@example.org',password,name:'QA',businessName:'Other QA'})).accessToken;
        forbidden = await api('customers',{name:'Hidden Customer',phone:'9876500021'});
        token = ownToken;
      }
      const url = base + 'customers/' + forbidden.id;
      let reads = 0;
      page.on('request', request => {
        if (request.method() === 'GET' && request.url() === url) reads++;
      });
      const denied = page.waitForResponse(r => r.url() === url && r.request().method() === 'GET');
      allowNetworkFailure = true;
      const start = Date.now();
      await page.goto(origin + '/#/customers/' + forbidden.id);
      assert.equal((await denied).status(), 404);
      await page.getByText('Customer unavailable', {exact:true}).first().waitFor({timeout:3000});
      const elapsed = Date.now() - start;
      await snap(technician ? 'customer-denied' : 'customer-foreign');
      assert.equal(reads, 1);
      assert.doesNotMatch(await tree(), /Private Road|Hidden Customer|Add address/);
      assert.ok(elapsed < 4000);
      console.log(technician ? 'Technician' : 'Owner', 'denied customer in', elapsed, 'ms with one 404');
      if (technician) return;
      allowNetworkFailure = false;
      await page.goto(origin+'/#/customers');
      await pause(800);
    }
    if (technician) {
      await snap("technician");
      const work = await tree();
      assert.match(work, /Installation Avenue/);
      assert.match(work, /Check inlet/);
      assert.match(work, /Replaced pre-filter/);
      assert.doesNotMatch(
        work,
        /Hidden Customer|Unauthorized other visit|Billing|Outstanding|Backup and recovery/,
      );
      // Verify Customers tab shows permitted customer only, no owner controls
      await page.getByRole("button", { name: /Customers Tab/ }).first().click();
      await pause(800);
      await snap("technician-customers");
      const custTree = await tree();
      assert.match(custTree, /Demo Customer/);
      assert.doesNotMatch(custTree, /Hidden Customer|Add Customer/);
      // Open permitted customer profile -> check no financial/AMC/owner buttons
      await page.locator("flt-semantics", { hasText: /Demo Customer/ }).or(page.locator("[aria-label*='Demo Customer']")).first().click();
      await pause(800);
      await snap("technician-customer-detail");
      const custDetail = await tree();
      assert.match(custDetail, /9876543201/);
      assert.doesNotMatch(
        custDetail,
        /AMC and outstanding payments|Schedule job|Add address|Add Unit/,
      );
      await page.getByRole("button", { name: "Back" }).first().click();
      await pause(500);
      // Verify Services tab shows assigned work only and open job execution flow
      await page.getByRole("button", { name: /Services Tab/ }).first().click();
      await pause(800);
      const jobsTree = await tree();
      assert.match(jobsTree, /Check inlet/);
      assert.doesNotMatch(jobsTree, /Unauthorized other visit|New Job/);
      await page.locator("flt-semantics", { hasText: /Check inlet/ }).or(page.locator("[aria-label*='Check inlet']")).first().click();
      await pause(800);
      await snap("technician-job-detail");
      const jobDetailTree = await tree();
      assert.match(jobDetailTree, /Directions/);
      assert.match(jobDetailTree, /Previous service history/);
      assert.match(jobDetailTree, /Replaced pre-filter/);
      assert.doesNotMatch(
        jobDetailTree,
        /Record income|Create receipt|Cancel Job|Assign Technician/,
      );
      // Start -> Complete with activity and TDS component update
      await page.getByRole("button", { name: /Start Service/ }).first().click();
      await pause(800);
      await page.getByRole("button", { name: /Complete Service/ }).first().click();
      await pause(800);
      await page.getByRole("checkbox", { name: /General cleaning/ }).first().click();
      await pause(200);
      await page.getByRole("textbox", { name: /TDS/ }).first().click();
      await page.keyboard.insertText("42");
      await page.getByRole("button", { name: /Complete Service/ }).last().click();
      await pause(1000);
      const completedTree = await tree();
      assert.match(completedTree, /Service completed/);
      assert.match(completedTree, /General cleaning/);
      await page.getByRole("button", { name: "Back" }).first().click();
      await pause(500);
      // Request reschedule on second assigned job
      await page.locator("flt-semantics", { hasText: /Second assigned task/ }).or(page.locator("[aria-label*='Second assigned task']")).first().click();
      await pause(700);
      await page.getByRole("button", { name: /Request Reschedule/ }).first().click();
      await pause(400);
      await page.getByRole("textbox", { name: /Enter a reason/ }).first().click();
      await pause(150);
      await page.keyboard.insertText("Customer asked tomorrow");
      await page.getByRole("button", { name: /Submit Request/ }).first().click();
      await pause(900);
      assert.match(await tree(), /Waiting for the owner to confirm a new time/);
      // Blocked owner URL must redirect back to /dashboard
      await page.goto(origin + "/#/invoices");
      await page.waitForSelector("flutter-view", { timeout: 40000 });
      await pause(2000);
      if (await semantics.count()) await semantics.evaluate((el) => el.click());
      await pause(800);
      const afterBlockedRoute = await tree();
      assert.match(afterBlockedRoute, /Assigned Work Tab 1 of 3/);
      assert.match(afterBlockedRoute, /No assigned visits today or upcoming/);
      assert.doesNotMatch(afterBlockedRoute, /Billing|Outstanding/);
      assert.equal(failures.length, 0);
      console.log("Technician Chrome QA passed");
      return;
    }
    if (!customerForms) await snap("home");
    const check = async (name) =>
      page.getByRole("button", { name }).first().waitFor();
    const go = async (name) => {
      const btn = page.getByRole("button", { name }).first();
      await btn.scrollIntoViewIfNeeded().catch(() => {});
      await btn.click();
      await pause(650);
    };
    if (receiptSettings) {
      const path = 'businesses/current';
      const values = {
        name:'QA Water Services', address:'Test Road, રાજકોટ', phones:'9876543201',
        upiId:'fixture@okbank', payee:'QA Water', reviewUrl:'https://g.page/r/test/review',
        signature:'QA Signatory', terms:'મુલાકાતની શરતો',
      };
      const save = page.getByRole('button',{name:/^Save$/});
      const open = async () => {
        await page.goto(origin+'/#/more');
        await pause(650);
        await go(/^Business Settings/);
        await snap('business-settings');
        await page.getByText(/Receipt & Payment Settings/).first().click();
        await save.waitFor();
        await pause(450);
        const position = await save.boundingBox();
        assert.ok(position && position.y + position.height <= 844);
        assert.equal(await page.getByRole('textbox').count(),8);
      };
      const focus = async i => {
        const field = page.getByRole('textbox').nth(i);
        await field.scrollIntoViewIfNeeded();
        await field.click();
        await pause(220);
      };
      await open();
      let index = 0;
      for (const value of Object.values(values)) {
        await focus(index++);
        await page.keyboard.press('Control+A');
        await page.keyboard.insertText(value);
        await pause(160);
      }
      await snap('receipt-settings-footer');
      const response = page.waitForResponse(r=>r.url()===base+path && r.request().method()==='PATCH');
      await go(/^Save$/);
      assert.equal((await response).status(),200);
      const {name,...settings} = values;
      const saved = await api(path);
      assert.equal(saved.name,name);
      assert.deepEqual(saved.receiptSettings,settings);
      await page.reload();
      await page.waitForSelector('flutter-view',{timeout:40000});
      await pause(2200);
      if (await semantics.count()) await semantics.evaluate(el=>el.click());
      await pause(650);
      await open();
      await snap('receipt-settings-refreshed');
      index = 0;
      for (const value of Object.values(values)) {
        await focus(index++);
        assert.ok((await tree()).includes(value),'Missing field after reload: '+index);
      }
      assert.equal(failures.length,0);
      console.log('Chrome Business Settings, pinned Save and eight fields persisted after reload');
      return;
    }
    if (customerForms) {
      let lookups = 0;
      await page.route('https://photon.komoot.io/reverse**', async route => {
        const request = route.request();
        const params = new URL(request.url()).searchParams;
        assert.equal(Number(params.get('lat')),22.3039);
        assert.equal(Number(params.get('lon')),70.8022);
        assert.equal(request.headers().authorization, undefined);
        const properties = {street:'બજાર માર્ગ',district:'મોટી ટાંકી',city:'રાજકોટ',postcode:'360001'};
        lookups++;
        await route.fulfill({headers:{'access-control-allow-origin':'*'},json:{features:lookups === 3 ? [] : [{properties}]}});
      });
      const box = index => page.getByRole('textbox').nth(index);
      const replace = async (i,value) => {
        await box(i).click();
        await pause(180);
        await page.keyboard.press('Control+A');
        await page.keyboard.insertText(value);
        await pause(200);
      };
      const add = page.getByRole('button',{name:/Add Customer/});
      assert.equal(await add.count(),1);
      for (let attempt=0; attempt<3; attempt++) {
        await replace(0,'no-matches-123');
        await pause(750);
        if (/No Customers Found/.test(await tree())) break;
      }
      assert.match(await tree(),/No Customers Found/);
      assert.equal(await add.count(),1);
      await go(/Add Customer/);
      await go(/Save Customer/);
      assert.match(await tree(), /Customer name is required/);
      await replace(0,'રવિ પટેલ');
      await replace(1,'૯૮૭૬૫૪૩૨૧૨');
      await replace(2,'invalid');
      assert.match(await tree(), /Enter a valid email/);
      await replace(2,'invalid@example.123');
      allowNetworkFailure = true;
      const invalidEmail = page.waitForResponse(r=>r.url() === base+'customers' && r.request().method()==='POST');
      await go(/Save Customer/);
      assert.equal((await invalidEmail).status(),400);
      assert.match(await tree(),/Check this value/);
      allowNetworkFailure = false;
      await replace(2,'qa@example.org');
      await go(/Fetch Current Address/);
      await snap('customer-prefill');
      await box(4).click();
      await pause(300);
      assert.match(await tree(), /રાજકોટ/);
      await replace(4,'રાજકોટ શહેર');
      await replace(5,'123');
      assert.match(await tree(),/valid 6-digit PIN/);
      await replace(5,'૩૬૦૦૦૨');
      const created = page.waitForResponse(r=>r.url() === base+'customers' && r.request().method()==='POST');
      await go(/Save Customer/);
      const record = await (await created).json();
      assert.equal(record.phone,'9876543212');
      assert.equal(record.city,'રાજકોટ શહેર');
      assert.equal(record.pincode,'360002');
      assert.match(record.address,/બજાર માર્ગ/);
      await page.goto(origin+'/#/customers/'+record.id);
      await pause(850);
      const openSite = async () => {
        await page.getByText(/Add address/).or(page.getByRole('button',{name:/Add address/})).first().click();
        await pause(500);
      };
      await openSite();
      await go(/^Save$/);
      assert.match(await tree(), /Enter a street address/);
      await replace(0,'દુકાન');
      await go(/Fetch Current Address/);
      await snap('customer-site');
      await box(3).click();
      await pause(300);
      assert.match(await tree(), /રાજકોટ/);
      await replace(1,'ગોંડલ રોડ');
      await go(/^Save$/);
      const profile = await api('customers/'+record.id);
      assert.ok(profile.addresses.some(a=>a.label==='દુકાન' && a.lines==='ગોંડલ રોડ' && a.city==='રાજકોટ' && a.area==='મોટી ટાંકી'));
      await openSite();
      await replace(1,'Manual Road');
      await go(/Fetch Current Address/);
      assert.match(await tree(),/Address unavailable/);
      await go(/^Save$/);
      assert.ok((await api('customers/'+record.id)).addresses.some(a=>a.lines==='Manual Road' && !a.city));
      assert.equal(lookups,3);
      assert.equal(failures.length,0);
      console.log('Chrome customer and site forms, validation, editable lookup and fallback passed');
      return;
    }
    const pngBytes = Buffer.from(
      "iVBORw0KGgoAAAANSUhEUgAAAAoAAAAKCAYAAACNMs+9AAAAFUlEQVR42mNk+M9Qz0AEYBxVSF+FAAhKDveksOjmAAAAAElFTkSuQmCC",
      "base64",
    );
    if (modelVisits) {
      await page.goto(origin+'/#/more');
      await pause(900);
      await go('RO models');
      await go('Add');
      await typeBox(page.getByRole('textbox'),'Preview model');
      const choosing=page.waitForEvent('filechooser');
      await go(/Reference image/);
      await (await choosing).setFiles({name:'reference.png',mimeType:'image/png',buffer:pngBytes});
      await pause(700);
      await go(/^Save$/);
      await snap('reference-model');
      assert.ok((await api('catalogue/models')).find(m=>m.name==='Preview model')?.referenceThumbnail);
      await go('Back');
      await go('Service activities');
      await go(/^Add$/);
      await go(/^Save$/);
      await snap('activity-required');
      assert.match(await tree(),/English name \*/);
      assert.match(await tree(),/Gujarati name \*/);
      assert.match(await tree(),/Required/);
      await go('Cancel');
      await go('Back');
      await page.goto(origin+'/#/ro-units/create?customerId='+customer.id);
      await pause(1000);
      await go(/RO model/);
      await snap('reference-picker');
      assert.match(await tree(),/Preview model/);
      await page.keyboard.press('Escape');
      await pause(500);
      const visit=await api('jobs',{customerId:customer.id,roUnitId:unit.id,issueDescription:'Check purifier',serviceType:'SERVICE'});
      await page.goto(origin+'/#/jobs/'+visit.id);
      await pause(1100);
      await snap('visit-next');
      await go(/Start Service/);
      await go(/Complete Service/);
      for (const name of [/Pump No/,/Membrane No/,/Alk. B12 No/,/SMPS No/,/External filter No/]) {
        await typeBox(page.getByRole('textbox',{name}),'QA-123');
      }
      const tds=page.getByRole('textbox',{name:/TDS/});
      await typeBox(tds,'123456');
      for(const name of [/Cover/,/Opener/]) await page.getByRole('checkbox',{name}).click();
      const finish=page.getByRole('button',{name:/Complete Service/}).last();
      await finish.click();
      await pause(600);
      await snap('visit-components');
      assert.match(await tree(),/Enter 1 to 5 digits/);
      await tds.click();
      await pause(200);
      await page.keyboard.press('Control+a');
      await page.keyboard.insertText('૧૨૩');
      await finish.click();
      await pause(1200);
      const done=await api('jobs/'+visit.id);
      assert.equal(done.status,'COMPLETED');
      assert.equal(done.roUnit.components.length,8);
      assert.equal(done.roUnit.components.find(c=>c.type==='TDS').identifier,'123');
      await snap('visit-completed');
      assert.deepEqual(failures,[]);
      console.log('Model, activity labels, visit actions and eight RO values passed');
      return;
    }
    if (performanceRun) {
      const field = page.getByRole("textbox").first();
      await go(/Customers Tab/);
      await field.waitFor();
      let gets = 0, auth = 0;
      page.on("request", request => {
        if (!request.url().startsWith(base)) return;
        if (request.method() === "GET") gets++;
        if (request.url().startsWith(base + "auth/")) auth++;
      });
      function stats(times) {
        times.sort((a, b) => a - b);
        return [times[49], times[94]].map(Math.round);
      }
      const cdp = await context.newCDPSession(page);
      async function heapBytes() {
        await cdp.send("HeapProfiler.collectGarbage");
        return (await cdp.send("Runtime.getHeapUsage")).usedSize;
      }
      const heap = [await heapBytes()];
      const tabs = [], searches = [];
      for (let i = 0; i < 100; i++) {
        const start = performance.now();
        const name = i % 2 ? /Customers Tab/ : /Home Tab/;
        await page.getByRole("button", { name }).first().click();
        await field.waitFor({ state: i % 2 ? "visible" : "hidden" });
        tabs.push(performance.now() - start);
        if ((i + 1) % 50 === 0) heap.push(await heapBytes());
      }
      console.log("100 switches p50/p95 ms", stats(tabs), {gets, auth});
      assert.equal(auth, 0);
      assert.equal(gets, 0);
      await field.click();
      for (let i = 0; i < 100; i++) {
        const term = i === 99 ? customer.phone : String(8123400000 + i);
        const start = performance.now();
        const result = page.waitForResponse(res =>
          res.url().startsWith(base + "customers?") &&
          new URL(res.url()).searchParams.get("search") === term);
        await page.keyboard.press("Control+A");
        await page.keyboard.insertText(term);
        const response = await result;
        assert.equal(response.status(), 200);
        assert.ok(JSON.stringify(await response.json()).includes(term));
        searches.push(performance.now() - start);
        if ((i + 1) % 50 === 0) heap.push(await heapBytes());
      }
      console.log("100 searches including debounce p50/p95 ms", stats(searches), {gets, auth});
      console.log("JS heap bytes before, after 50/100 switches, then 50/100 searches", heap);
      assert.equal(gets, 100);
      assert.equal(auth, 0);
      await pause(500);
      assert.match(await tree(), /Demo Customer/);
      await page.goto(origin + "/#/jobs/create?customerId=" + customer.id);
      await check(/Search all customers/);
      assert.match(await tree(), /Demo Customer/);
      await snap("older-customer-job");
      await go(/Search all customers/);
      await typeBox(field, unrelatedCustomer.phone);
      await check(/Hidden Customer/);
      await snap("older-customer-search");
      await go(/Hidden Customer/);
      await check(/Search all customers/);
      assert.match(await tree(), /Hidden Customer/);
      assert.doesNotMatch(await tree(), /Demo Customer/);
      assert.equal(failures.length, 0);
      console.log("Chrome customer selection passed beyond first 100");
      return;
    }
    if(visual){
      const view = async (route,name) => {
        await page.goto(origin+'/#/'+route);
        await pause(550);
        await snap(name);
      };
      const sizes=[[360,800],[390,844],[412,915],[1280,900]];
      for(const [width,height] of sizes){
        await page.setViewportSize({width,height});
        await view('dashboard','home-'+width);
        await view('customers','customers-'+width);
      }
      await page.setViewportSize({width:360,height:800});
      for(const [route,label] of [
        ['customers/create','add-customer'],['customers/'+customer.id,'customer'],
        ['ro-units/'+unit.id,'product'],['jobs','jobs'],['jobs/create','schedule'],
        ['jobs/calendar','calendar'],['invoices','billing'],['invoices/create','bill'],
        ['amc','amc'],['reminders','reminders'],['technicians','staff'],
        ['more','more'],['settings','settings']
      ])await view(route,label);
      await page.getByRole('radio',{name:/Gujarati/}).click();
      await pause(900);
      await page.reload();
      await page.waitForSelector('flutter-view',{timeout:40000});
      await pause(2300);
      if(await semantics.count())await semantics.evaluate(el=>el.click());
      await snap('gu-reloaded');
      assert.match(await tree(),/સેટિંગ્સ/);
      for(const [width,height] of sizes.slice(0,3)){
        await page.setViewportSize({width,height});
        await view('dashboard','gu-home-'+width);
        await view('jobs/create','gu-job-'+width);
      }
      await view('more','gu-more');
      await view('customers/'+customer.id,'gu-customer');
      assert.deepEqual(failures,[]);
      console.log('Visual checks and Gujarati persistence passed',visual);
      return;
    }
    if(process.argv.includes('--backup')){
      await page.goto(origin+'/#/more');
      await pause(1100);
      await go('Backup and recovery');
      await go('Enable daily backups');
      // Never capture the one-time recovery key in logs, screenshots or traces.
      await go('I saved it');
      await go('Back up now');
      await pause(1000);
      await snap('backup-summary');
      const text=await tree();
      assert.match(text,/Last verified local backup/);
      assert.match(text,/Local storage used: [1-9]/);
      assert.match(text,/Server setup required/);
      await go('Back up now');
      await pause(1000);
      await snap('backup-now');
      await go(/Backups to keep/);
      await go('Save');
      await go('Refresh');
      await check('Export encrypted backup');
      const event=page.waitForEvent('download');
      await go('Export encrypted backup');
      const download=await event;
      assert.match(download.suggestedFilename(),/\.swb$/);
      assert.equal(await download.failure(),null);
      const bytes=require('node:fs').readFileSync(await download.path());
      const header=JSON.parse(bytes.subarray(0,bytes.indexOf(10)).toString());
      const history=await api('backups');
      assert.equal(header.run,history.runs[0].id);
      assert.equal(bytes.length,Number(history.runs[0].size));
      assert.equal(bytes.includes(Buffer.from(email)),false);
      assert.equal(history.runs[0].remote,false);
      assert.doesNotMatch(await tree(), /Could not save|request failed/);
      // Render failure states only. No Google account or cloud success fixture.
      let failure=null;
      await page.route(base+'backups?*',async route=>{
        if(route.request().method()!=='GET') return route.fallback();
        const json=structuredClone(history);
        json.driveAvailable=true;
        if(failure) Object.assign(json.runs[0],failure);
        await route.fulfill({json,headers:{'Access-Control-Allow-Origin':origin}});
      });
      await go('Refresh');
      await check('Connect Drive');
      assert.match(await tree(),/Not connected/);
      for(const [driveStatus,driveError,label] of [
        ['FAILED','RECONNECT','Failed · Reconnect Drive'],
        ['RETRY','TRANSFER','Retry scheduled · Transfer failed'],
        ['FAILED','TRANSFER','Failed · Transfer failed'],
      ]){
        failure={driveStatus,driveError};
        await go('Refresh');
        const view=await tree();
        assert.ok(view.includes('Drive · '+label),label);
        assert.match(view,/Local · Verified/);
        assert.doesNotMatch(view,/Download from Drive|Drive · Verified/);
      }
      assert.deepEqual(failures,[]);
      console.log('Backup Chrome QA passed');
      return;
    }
    if(process.argv.includes('--analytics')){
      await api('amc',{customerId:customer.id,roUnitId:unit.id,startDate:'2020-01-01',endDate:'2040-01-01',totalVisitsAllowed:3,amountPaise:10000});
      await go(/Nearby customers/i);
      await go('Search from my location');
      const radius = page.getByRole('textbox').first();
      const search = async value => {
        await radius.click();
        await page.keyboard.press('Control+a');
        await page.keyboard.insertText(value);
        await go('Search from my location');
      };
      await search('0.48');
      assert.match(await tree(), /No matches/);
      await search('0.5');
      await snap('nearby');
      const nearby=await tree();
      for(const label of ['0.49 km','Demo RO','Installation Avenue','Last service','Pending visits','Active AMC','Call','WhatsApp','Directions','Schedule service']) assert.ok(nearby.includes(label),label);
      // Capture requests to external apps locally. Never contact fixture numbers.
      await page.evaluate(() => {
        window.qaLinks = [];
        window.open = url => { window.qaLinks.push(String(url)); return window; };
      });
      for (const action of ['Call', 'WhatsApp', 'Directions']) await go(action);
      assert.deepEqual(await page.evaluate(() => window.qaLinks), [
        'tel:9876543201',
        'https://wa.me/919876543201',
        'https://www.google.com/maps/dir/?api=1&destination=22.3,70.8',
      ]);
      await go('Schedule service');
      assert.match(await tree(),/Schedule Service Job[\s\S]*Demo Customer[\s\S]*Demo RO/);
      await page.goto(origin+'/#/customers/'+customer.id);
      await pause(1200);
      await go('Nearby customers');
      await snap('nearby-site');
      assert.match(await tree(),/Search from this address[\s\S]*0.00 km/);
      await page.goto(origin+'/#/more');
      await pause(1200);
      await go(/^Reports/);
      for (const range of [/^Today$/, /^Week$/, /^Month$/, /^Year$/]) {
        await go(range);
        assert.match(await tree(), /Billed sales ₹250.00/);
      }
      await snap('analytics');
      assert.match(await tree(), /Billed sales ₹250.00/);
      await go('Monthly sales');
      const scroll = async n => {
        await page.mouse.move(200,610);
        await page.mouse.wheel(0,n);
        await pause(800);
      };
      await scroll(260);
      await snap('monthly');
      assert.match(await tree(), /\d{4}-\d{2} ₹250.00/);
      await go('Active products today');
      await scroll(440);
      await snap('distribution');
      await go('RO models');
      await snap('ranking');
      assert.match(await tree(), /Demo RO/);
      await scroll(-2200);
      await go(/^\d{4}-\d{2}-\d{2} /);
      const year = new Date(Date.now()+330*60000).getUTCFullYear();
      await go(new RegExp('January 5, '+year));
      await go(new RegExp('January 9, '+year));
      await go(/^Save$/);
      await snap('custom-report');
      assert.ok((await tree()).includes(year+'-01-05 – '+year+'-01-09'));
      assert.deepEqual(failures,[]);
      console.log('Analytics Chrome QA passed');
      return;
    }
    if(process.argv.includes('--service-owner')){
      const open=async (path,name)=>{
        await page.goto(origin+'/#/'+path);
        await pause(1100);
        await snap(name);
        console.log('Opened',name);
      };
      if(process.argv.includes('--history')){
        const task=await api('jobs',{customerId:customer.id,roUnitId:unit.id,issueDescription:'Schedule inspection'});
        const detail='jobs/'+task.id;
        await open(detail,'unscheduled');
        await go(/^Schedule visit$/);
        await typeBox(page.getByRole('textbox'),'Customer requested morning');
        await go('Confirm Reschedule');
        const scheduled=await api(detail);
        assert.ok(scheduled.scheduledAt);
        assert.ok(scheduled.scheduleHistory.some(row=>row.reason==='Customer requested morning'));
        await go('Assign Technician');
        assert.match(await tree(),/Field Tech/);
        await go(/Field Tech/);
        await go(/^Assign$/);
        assert.equal((await api(detail)).assignedTechnicianId,member.id);
        await go(/^Cancel Job$/);
        await typeBox(page.getByRole('textbox'),'Customer postponed');
        await go('Confirm Cancellation');
        const cancelled=await api(detail);
        assert.equal(cancelled.status,'CANCELLED');
        assert.ok(cancelled.statusHistory.some(row=>row.reason==='Customer postponed'));
        await snap('cancelled');
        await api('catalogue/defaults',{});
        const activities=async()=> (await api('catalogue/activities')).filter(row=>row.category==='RO');
        const prior=await activities();
        await open('more','service-more');
        await go(/^Service activities/);
        await snap('activity-order');
        await go('Change order');
        assert.match(await tree(),/Move down/);
        await page.getByText('Move down',{exact:true}).or(page.locator('[aria-label="Move down"]')).first().click();
        await pause(750);
        assert.equal((await activities())[1].id,prior[0].id);
        assert.equal(failures.length,0);
        console.log('Chrome schedule, assignment and cancellation passed');
        return;
      }
      const image=new FormData();
      image.append('photo',new Blob([pngBytes],{type:'image/png'}),'install.png');
      const upload=await fetch(base+'products/'+unit.id+'/photos/'+randomUUID(),{method:'POST',headers:{Authorization:'Bearer '+token},body:image});
      assert.ok(upload.ok,'Installation photo '+upload.status);
      const installation=await api('jobs',{customerId:customer.id,roUnitId:unit.id,serviceType:'INSTALLATION',issueDescription:'Install purifier'});
      await open('jobs/'+installation.id,'installation');
      await go(/Start Service/);
      await go(/Complete Service/);
      await typeBox(page.getByRole('textbox',{name:/Pump No/}),'QA-PUMP');
      await page.getByRole('checkbox',{name:/Cover/}).click();
      await page.getByRole('button',{name:/Complete Service/}).last().click();
      await pause(1100);
      assert.equal((await api('jobs/'+installation.id)).status,'COMPLETED');
      await snap('installed');
      const plan=await api('amc',{customerId:customer.id,roUnitId:unit.id,startDate:'2020-01-01',endDate:'2040-01-01',amountPaise:12345,totalVisitsAllowed:2});
      const visit=await api('jobs',{customerId:customer.id,roUnitId:unit.id,amcCovered:true,amcContractId:plan.id,serviceType:'REPAIR',issueDescription:'Valve repair'});
      await open('jobs/'+visit.id,'repair');
      assert.match(await tree(),/Unscheduled/);
      await go(/Start Service/);
      await go(/Complete Service/);
      await snap('repair-work');
      assert.match(await tree(),/Cover" \[checked\]/);
      await page.getByRole('textbox',{name:/Pump No/}).click();
      await pause(300);
      assert.equal(await page.evaluate(()=>document.activeElement.value),'QA-PUMP');
      await typeBox(page.getByRole('textbox',{name:/Identified problem/}),'Cracked valve');
      await typeBox(page.getByRole('textbox',{name:/Repair work/}),'Fitted replacement');
      await page.getByRole('button',{name:/Complete Service/}).last().click();
      await pause(1200);
      const completed=await api('jobs/'+visit.id);
      assert.equal(completed.status,'COMPLETED');
      assert.match(completed.completionNotes,/Cracked valve/);
      assert.match(completed.completionNotes,/Fitted replacement/);
      await open('amc/'+plan.id,'contract');
      assert.match(await tree(),/Total Visits Allowed 2 Visits Consumed 1 Visits Remaining 1/);
      assert.match(await tree(),/123.45/);
      assert.equal((await api('amc/'+plan.id)).visitsUsed,1);
      await open('jobs/create?customerId='+customer.id+'&roUnitId='+unit.id,'schedule');
      await page.getByRole('switch',{name:/Schedule a time/}).click();
      await pause(400);
      await typeBox(page.getByRole('textbox'),'Unscheduled inspection');
      await go(/Schedule Service Job/);
      assert.doesNotMatch(await tree(),/GoError|Error scheduling/);
      assert.match(page.url(),/jobs$/);
      const created=(await api('jobs')).items.find(row=>row.issueDescription==='Unscheduled inspection');
      assert.ok(created);
      assert.equal(created.scheduledAt,null);
      await open('jobs/calendar?filter=today','calendar');
      assert.match(await tree(),/Check inlet/);
      assert.doesNotMatch(await tree(),/Unscheduled inspection/);
      for(const [offset,title] of [[-1,'Past filter'],[0,'Current filter'],[1,'Future filter']]){
        await api('reminders',{category:'FILTER',customerId:customer.id,productId:unit.id,title,dueDate:new Date(Date.now()+offset*86400000).toISOString()});
      }
      await open('reminders','manual');
      const filter=async name=>{
        await page.getByRole('checkbox',{name,exact:true}).click();
        await pause(650);
      };
      await filter('Today');
      assert.match(await tree(),/Current filter/);
      assert.doesNotMatch(await tree(),/Past filter|Future filter/);
      await go('Edit reminder');
      await page.getByRole('textbox').first().click();
      await page.keyboard.press('Control+a');
      await page.keyboard.insertText('Updated filter');
      await go(/^Save$/);
      assert.match(await tree(),/Updated filter/);
      await go(/Mark done/);
      await filter('Upcoming');
      assert.match(await tree(),/Future filter/);
      await go(/^Dismiss$/);
      await filter('Overdue');
      assert.match(await tree(),/Past filter/);
      await go(/^Reschedule$/);
      await go(/^OK$/i);
      await go(/^OK$/i);
      const moved=(await api('reminders')).find(row=>row.title==='Past filter');
      assert.ok(Date.now()-Date.parse(moved.dueDate)<3600000);
      await filter('Completed');
      assert.match(await tree(),/Updated filter/);
      const reminders=await api('reminders');
      assert.ok(reminders.some(row=>row.title==='Updated filter'&&row.status==='COMPLETED'));
      assert.ok(reminders.some(row=>row.title==='Future filter'&&row.status==='DISMISSED'));
      await open('reminders/new','new-reminder');
      await typeBox(page.getByRole('textbox'),'Owner call');
      await go(/^Save$/);
      assert.match(page.url(),/reminders$/);
      assert.ok((await api('reminders')).some(row=>row.title==='Owner call'));
      await open('amc/create?customerId='+customer.id,'create-amc');
      await typeBox(page.getByRole('textbox',{name:/2500/}),'1200.25');
      await go(/Issue AMC Contract/);
      assert.match(page.url(),/amc$/);
      assert.ok((await api('amc')).items.some(row=>String(row.amountPaise)==='120025'));
      console.log('Service owner Chrome QA passed');
      assert.equal(failures.length,0);
      return;
    }
    await check(/Home Tab/);
    await check(/3\s*Service visits today|Service visits today 3/);
    const homeTree = await tree();
    assert.match(homeTree, /Add Customer/);
    assert.match(homeTree, /Schedule Job/);
    assert.match(homeTree, /Nearby Customers/);
    assert.match(homeTree, /New receipt/);
    assert.match(homeTree, /Record Income/);
    assert.match(homeTree, /Pending services/);
    assert.match(homeTree, /Overdue visits/);
    assert.match(homeTree, /Reminders due/);
    assert.match(homeTree, /AMC ending in 30 days/);
    assert.match(homeTree, /Recent visit activity/);
    assert.doesNotMatch(homeTree, /Inventory|Low Stock/);
    assert.match(await page.locator("body").ariaSnapshot(), /Outstanding.*250/);
    // Tap Pending services -> Services tab opens with Pending chip & open visits only
    await page.getByRole("button", { name: /Pending services/ }).first().click();
    await pause(650);
    const pendingJobsTree = await tree();
    assert.match(pendingJobsTree, /Check inlet/);
    assert.doesNotMatch(pendingJobsTree, /Earlier filter check/);
    await go(/Home Tab/);
    // Tap Outstanding -> Billing tab opens with Outstanding chip & ₹250 invoice
    await page.getByRole("button", { name: /Record payment/ }).first().click();
    await pause(650);
    assert.match(await tree(), /REC-/);
    await go(/Home Tab/);
    // Preserve Customer search query across tab switches
    await go(/Customers Tab/);
    await page.getByRole("textbox").first().click();
    await page.keyboard.insertText("Demo");
    await pause(600);
    await go(/Billing Tab/);
    await go(/Customers Tab/);
    assert.match(await tree(), /Demo Customer/);
    await page.getByRole("textbox").first().click();
    await page.keyboard.press("Control+A");
    await page.keyboard.press("Backspace");
    await pause(600);
    await go(/Home Tab/);
    // Verify Record Income quick action posts unbilled income & invalidates summary
    await page.getByRole("button", { name: /Record Income/ }).first().click();
    await pause(500);
    await page.getByRole("button", { name: /Select Customer/ }).first().click();
    await pause(500);
    await page
      .getByRole("menuitem", { name: /Demo Customer/ })
      .or(page.getByRole("option", { name: /Demo Customer/ }))
      .first()
      .click();
    await pause(700);
    await snap("record-income");
    const amountField = page.getByRole("textbox", { name: /Amount/ }).first();
    await typeBox(amountField, "100");
    await pause(300);
    await page.getByRole("button", { name: /^Record$/ }).last().click();
    await pause(1000);
    assert.match(await tree(), /Payment recorded/);
    for (const tab of ["Customers", "Services", "Billing", "More"]) {
      await go(new RegExp(tab + " Tab"));
      await snap(tab);
    }
    await go("RO models");
    await go("Add");
    await page.getByRole("textbox").first().click();
    await page.keyboard.insertText("QA Model");
    await go("Save");
    await snap("models");
    await check("QA Model");
    assert.doesNotMatch(await tree(), /Check the name/);
    await go("Back");
    // Task 04: Customer create (Gujarati + shared phone warning), search, GPS capture, product + replacement, photo reload retry
    await go(/Customers Tab/);
    await page.getByRole("button", { name: /Add Customer/ }).first().click();
    await pause(600);
    await typeBox(page.getByRole("textbox").nth(0), "શ્રી કૃષ્ણ");
    await typeBox(page.getByRole("textbox").nth(1), "+91 98765-43201");
    await typeBox(page.getByRole("textbox").nth(3), "સૌરાષ્ટ્ર સોસાયટી");
    await typeBox(page.getByRole("textbox").nth(4), "Rajkot");
    await go(/Save Customer/);
    await pause(900);
    assert.match(await tree(), /shares this phone number|Another customer/i);
    await page.getByRole("textbox").first().click();
    await page.keyboard.press("Control+A");
    await page.keyboard.insertText("સૌરાષ્ટ્ર");
    await pause(700);
    await page
      .locator("flt-semantics", { hasText: /શ્રી કૃષ્ણ/ })
      .or(page.locator("[aria-label*='શ્રી કૃષ્ણ']"))
      .first()
      .click();
    await pause(800);
    const profTree = await tree();
    assert.match(profTree, /WhatsApp/);
    assert.match(profTree, /Save GPS location/);
    assert.doesNotMatch(profTree, /Show location/);
    // Add a second address & capture simulated browser GPS
    await page.getByText(/Add address/).or(page.getByRole("button", { name: /Add address/ })).first().click();
    await pause(500);
    await typeBox(page.getByRole("textbox").nth(0), "Shop");
    await typeBox(page.getByRole("textbox").nth(1), "Gondal Road");
    await page.getByRole("button", { name: /^Save$/ }).first().click();
    await pause(800);
    await page.getByRole("button", { name: /Save GPS location/ }).last().click();
    await pause(1200);
    await page.getByRole("button", { name: /^Save$/ }).first().click();
    await pause(900);
    assert.match(await tree(), /22\.3039, 70\.8022/);
    assert.equal(await page.getByRole('button',{name:/Show location/}).count(),1);
    await snap("customer-profile-v2");
    // Register RO unit -> replace with Solar 250L -> confirm Previous machines
    await go(/Add Unit/);
    await pause(700);
    await page.getByRole("checkbox", { name: /Black/ }).or(page.getByRole("button", { name: /Black/ })).first().click();
    const roModelBtn = page.getByRole("button", { name: /RO model/ }).first();
    await roModelBtn.scrollIntoViewIfNeeded().catch(() => {});
    await roModelBtn.click();
    await pause(400);
    await page.getByRole("menuitem", { name: /QA Model/ }).or(page.getByRole("option", { name: /QA Model/ })).first().click();
    await pause(300);
    await typeBox(page.getByRole("textbox").nth(1), "SN-V2-001");
    await go(/Save product/);
    await pause(900);
    assert.match(await tree(), /SN-V2-001/);
    await go(/Add Unit/);
    await pause(700);
    await page.getByRole("button", { name: /Replacing a machine/ }).first().click();
    await pause(400);
    await page.getByRole("menuitem", { name: /QA Model|Sterling/ }).or(page.getByRole("option", { name: /QA Model|Sterling/ })).first().click();
    await pause(300);
    await page.getByRole("button", { name: /^Product/ }).first().click();
    await pause(400);
    await page.getByRole("menuitem", { name: /Solar heater/ }).or(page.getByRole("option", { name: /Solar heater/ })).first().click();
    await pause(400);
    await page.getByRole("button", { name: /Capacity/ }).first().click();
    await pause(400);
    await page.getByRole("menuitem", { name: /250 L/ }).or(page.getByRole("option", { name: /250 L/ })).first().click();
    await pause(300);
    await go(/Save product/);
    await pause(900);
    const afterReplace = await tree();
    assert.match(afterReplace, /250 L/);
    assert.match(afterReplace, /Previous machines \(1\)/);
    // Open active product -> open Photos -> simulate upload failure -> reload browser -> Retry upload
    await page
      .locator("flt-semantics", { hasText: /250 L/ })
      .or(page.locator("[aria-label*='250 L']"))
      .first()
      .click();
    await pause(800);
    const unitUrl = page.url();
    await go(/Product photos/);
    await pause(700);
    failNextPhotoUpload = true;
    allowNetworkFailure = true;
    const [chooser] = await Promise.all([
      page.waitForEvent("filechooser"),
      page.getByRole("button", { name: /Gallery/ }).first().click(),
    ]);
    await chooser.setFiles({
      name: "install.png",
      mimeType: "image/png",
      buffer: pngBytes,
    });
    await pause(1200);
    allowNetworkFailure = false;
    assert.match(await tree(), /Pending photo ready to retry/);
    await snap("product-photos-retry");
    // Full browser reload -> verify pending upload persists from Cache Storage and retries cleanly
    await page.goto(unitUrl.replace(/#.*$/, "#/ro-units/" + unitUrl.split("/ro-units/")[1] + "/photos"));
    await page.reload();
    await page.waitForSelector("flutter-view", { timeout: 40000 });
    await pause(2200);
    if (await semantics.count()) await semantics.evaluate((el) => el.click());
    await pause(900);
    assert.match(await tree(), /Pending photo ready to retry/);
    await page.getByRole("button", { name: /^Retry$/ }).first().click();
    await pause(1500);
    const afterRetry = await tree();
    assert.doesNotMatch(afterRetry, /Pending photo ready to retry/);
    assert.match(afterRetry, /Gallery/);
    await page.goto(origin + "/#/more");
    await page.waitForSelector("flutter-view", { timeout: 40000 });
    await pause(2000);
    if (await semantics.count()) await semantics.evaluate((el) => el.click());
    await pause(700);
    for (const [menu, file] of [
      ["Service activities", "activities"],
      ["Backup and recovery", "backups"],
      ["Reports", "reports"],
      ["Business Settings", "settings"],
    ]) {
      await go(new RegExp("^" + menu));
      await snap(file);
      if (file === "backups") {
        await check("Export encrypted backup");
        await go(/Backups to keep/);
        await go("Save");
        assert.doesNotMatch(await tree(), /Could not save/);
      }
      if (file === "reports") {
        await go("Today");
        await snap("today");
        assert.match(await tree(), /250.00/);
      }
      if (file === "activities") {
        await go(/Add default/);
        await snap("defaults");
        assert.ok((await api("catalogue/activities")).length > 0);
        assert.doesNotMatch(await tree(), /Check the name/);
      }
      if (file === "settings") {
        // Configure Receipt & Payment settings (UPI QR, Review QR, Signatory)
        await page.getByText(/Receipt & Payment Settings/).first().click();
        await pause(800);
        await typeBox(page.getByRole("textbox", { name: /UPI ID/ }), "fixture@okbank");
        await typeBox(page.getByRole("textbox", { name: /UPI payee/ }), "QA Payee");
        await page.mouse.move(195, 500);
        await page.mouse.wheel(0, 350);
        await pause(300);
        await typeBox(page.getByRole("textbox", { name: /Google review link/ }), "https://g.page/r/sterling-qa/review");
        await typeBox(page.getByRole("textbox", { name: /Authorized signatory/ }), "Tushar");
        await page.mouse.wheel(0, 300);
        await pause(300);
        await go(/^Save$/);
        await pause(800);
        // Task 06: Billing workflow — link pre-recorded ₹100 income, multi-line, discount, tax %, QR codes, partial -> full -> correction
        await page.goto(origin + "/#/invoices/create");
        await page.waitForSelector("flutter-view", { timeout: 40000 });
        await pause(1500);
        if (await semantics.count()) await semantics.evaluate((el) => el.click());
        await pause(700);
        await page.getByRole("button", { name: /Select customer/i }).first().click();
        await pause(500);
        await page.getByRole("menuitem", { name: /Demo Customer/ }).or(page.getByRole("option", { name: /Demo Customer/ })).first().click();
        await pause(900);
        await page.getByRole("button", { name: /Link service/i }).first().click();
        await pause(400);
        await page.getByRole("menuitem", { name: /Second assigned task/ }).or(page.getByRole("option", { name: /Second assigned task/ })).first().click();
        await pause(600);
        assert.match(await tree(), /100\.00/);
        await typeBox(page.getByRole("textbox").nth(0), "Install Kit");
        await typeBox(page.getByRole("textbox").nth(2), "500");
        await go(/Add charge/i);
        await page.mouse.move(195, 500);
        await page.mouse.wheel(0, 300);
        await pause(300);
        await typeBox(page.getByRole("textbox").nth(3), "RO Filter");
        await page.getByRole("textbox").nth(4).click();
        await pause(150);
        await page.keyboard.press("Control+a");
        await page.keyboard.press("Backspace");
        await page.keyboard.insertText("2");
        await typeBox(page.getByRole("textbox").nth(5), "150");
        await page.mouse.wheel(0, 450);
        await pause(300);
        await page.getByRole("textbox").nth(6).click();
        await pause(150);
        await page.keyboard.press("Control+a");
        await page.keyboard.press("Backspace");
        await page.keyboard.insertText("50");
        await page.getByRole("textbox").nth(7).click();
        await pause(150);
        await page.keyboard.press("Control+a");
        await page.keyboard.press("Backspace");
        await page.keyboard.insertText("10");
        await pause(400);
        await snap("billing-create");
        await page.mouse.wheel(0, 350);
        await pause(300);
        await go(/Create receipt/);
        await pause(1200);
        await page.mouse.move(195, 500);
        await page.mouse.wheel(0, 500);
        await pause(400);
        const detailTree = await tree();
        assert.match(detailTree, /REC-/);
        assert.match(detailTree, /825\.00/);
        assert.match(detailTree, /UPI Payment/);
        assert.match(detailTree, /Review us/);
        assert.match(detailTree, /fixture@okbank/);
        await snap("billing-detail");
        // Partial -> full payment (UPI QR disappears) -> Correction
        await go(/Record Payment/);
        await pause(400);
        await page.getByRole("textbox").nth(0).click();
        await pause(150);
        await page.keyboard.press("Control+a");
        await page.keyboard.press("Backspace");
        await page.keyboard.insertText("225");
        await go(/Save Payment/);
        await pause(1000);
        assert.match(await tree(), /500\.00/);
        await go(/Record Payment/);
        await pause(400);
        await go(/Save Payment/);
        await pause(1000);
        const paidTree = await tree();
        assert.match(paidTree, /Paid in full/);
        assert.doesNotMatch(paidTree, /UPI Payment/);
        await go(/^Refund$/);
        await pause(400);
        await page.getByRole("checkbox", { name: /Correction/ }).or(page.getByRole("button", { name: /Correction/ })).first().click();
        await pause(300);
        await page.getByRole("textbox").nth(0).click();
        await pause(150);
        await page.keyboard.press("Control+a");
        await page.keyboard.press("Backspace");
        await page.keyboard.insertText("50");
        await page.getByRole("textbox").nth(1).click();
        await page.keyboard.insertText("Rate adjustment");
        await go(/Record Correction/);
        await pause(1000);
        const corrTree = await tree();
        assert.match(corrTree, /CORRECTION/);
        assert.match(corrTree, /50\.00/);
        await page.getByRole("checkbox", { name: /ગુજરાતી/ }).or(page.getByRole("button", { name: /ગુજરાતી/ })).first().click();
        await pause(300);
        await snap("billing-correction");
        // Return to Settings and switch language to Gujarati
        await page.goto(origin + "/#/more");
        await page.waitForSelector("flutter-view", { timeout: 40000 });
        await pause(1500);
        if (await semantics.count()) await semantics.evaluate((el) => el.click());
        await pause(700);
        await go(/^Business Settings/);
        await page.getByRole("radio", { name: /Gujarati/ }).click();
        await pause(500);
        await snap("gu");
        assert.match(await tree(), /સેટિંગ્સ/);
      } else await go("Back");
    }
    assert.equal(failures.length, 0);
    console.log("Chrome QA passed");
  } finally {
    await browser.close();
  }
}
(ui?main(process.argv.includes("--tech")):modelVisits||receiptSettings||performanceRun||visual||process.argv.includes('--service-owner')||process.argv.includes('--analytics')||process.argv.includes('--backup')?main():main(true)
  .then(() => process.argv.includes('--service-tech')?undefined:main()))
  .catch((err) => {
    console.error(((modelVisits || customerForms || receiptSettings) ? err.stack : err.message).slice(0, 1200));
    process.exitCode = 1;
  });
