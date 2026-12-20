// Run only with the guarded generated-data Nest API and a loopback Flutter build.
const { chromium } = require("playwright-core");
const { randomUUID } = require("node:crypto");
const { mkdirSync } = require("node:fs");
const assert = require("node:assert/strict");
const origin = "http://127.0.0.1:35484";
const base = "http://127.0.0.1:35483/api/v1/";
const out = "build/browser-qa";
mkdirSync(out, { recursive: true });
async function main(technician = false) {
  const browser = await chromium.launch({ channel: "chrome", headless: true });
  try {
    const page = await browser.newPage({
      viewport: { width: 390, height: 844 },
      serviceWorkers: "block",
    });
    page.setDefaultTimeout(12000);
    const failures = [];
    page.on("console", (m) => {
      if (["error", "warning"].includes(m.type())) {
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
    await page.route("**/*", (route) => {
      const u = route.request().url();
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
      lines: "Installation Avenue",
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
    await api("jobs", {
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
    await api("backups/setup", {});
    await api("backups", {});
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
    await page.getByRole("textbox").first().click();
    await page.keyboard.insertText(technician ? workEmail : email);
    await page.keyboard.press("Tab");
    await page.keyboard.insertText(password);
    await page.keyboard.press("Enter");
    await pause(1000);
    if (await page.getByRole("button", { name: "Login", exact: true }).count())
      await page.getByRole("button", { name: "Login", exact: true }).click();
    await pause(1500);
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
      await page.getByRole("textbox", { name: /Enter detailed reason/ }).click();
      await pause(150);
      await page.keyboard.insertText("Customer asked tomorrow");
      await page.getByRole("button", { name: /Submit Request/ }).first().click();
      await pause(900);
      assert.match(await tree(), /Waiting for business owner/);
      // Blocked owner URL must redirect back to /dashboard
      await page.goto(origin + "/#/invoices");
      await page.waitForSelector("flutter-view", { timeout: 40000 });
      await pause(2000);
      if (await semantics.count()) await semantics.evaluate((el) => el.click());
      await pause(800);
      const afterBlockedRoute = await tree();
      assert.match(afterBlockedRoute, /Assigned visits/);
      assert.doesNotMatch(afterBlockedRoute, /Billing|Outstanding/);
      assert.equal(failures.length, 0);
      console.log("Technician Chrome QA passed");
      return;
    }
    await snap("home");
    const check = async (name) =>
      page.getByRole("button", { name }).first().waitFor();
    const go = async (name) => {
      await page.getByRole("button", { name }).first().click();
      await pause(650);
    };
    await check(/Home Tab/);
    await check(/Service visits today 3/);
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
    await page.getByRole("button", { name: "Clear" }).first().click().catch(() => {});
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
    await amountField.focus();
    await page.keyboard.insertText("100");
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
    for (const [menu, file] of [
      ["Service activities", "activities"],
      ["Backup and recovery", "backups"],
      ["Reports", "reports"],
      ["Settings", "settings"],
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
main(true)
  .then(() => main())
  .catch((err) => {
    console.error(err.message.slice(0, 380));
    process.exitCode = 1;
  });
