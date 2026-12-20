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
    const site = await api("customers/" + customer.id + "/addresses", {
      lines: "Installation Avenue",
      city: "Rajkot",
    });
    const unit = await api("ro-units", {
      addressId: site.id,
      customerId: customer.id,
      model: "Demo RO",
      color: "Blue",
      installationDate: "2026-08-01",
    });
    const workEmail = randomUUID() + "@example.org";
    const member = await api("technicians", {
      email: workEmail,
      password,
      name: "Field Tech",
    });
    await api("jobs", {
      customerId: customer.id,
      roUnitId: unit.id,
      issueDescription: "Check inlet",
      scheduledAt: new Date().toISOString(),
      assignedTechnicianId: member.id,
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
      assert.doesNotMatch(work, /Billing|Outstanding|Backup and recovery/);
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
    await check(/Service visits today 1/);
    assert.match(await tree(), /Recent visit activity/);
    assert.match(await page.locator("body").ariaSnapshot(), /Outstanding.*250/);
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
