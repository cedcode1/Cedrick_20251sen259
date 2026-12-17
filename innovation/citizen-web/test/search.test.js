// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");
const webRoot = path.join(__dirname, "..");

function loadServer({
  user = "ABANY_WEB", rows = [], total = 0, searchError, locationRows,
  checkedAt = "2026-12-13T12:00:00.000Z"
} = {}) {
  const routes = {};
  const calls = [];
  const app = {
    disable() {}, use() {}, listen() {},
    get(route, handler) { routes[`GET ${route}`] = handler; },
    post(route, handler) { routes[`POST ${route}`] = handler; }
  };
  const express = Object.assign(() => app, { urlencoded() {}, static() {} });
  const modules = {
    express,
    dotenv: { config() {} },
    "cookie-session": () => {},
    handlebars: {
      compile: () => data => data,
      SafeString: class { constructor(value) { this.value = value; } }
    },
    oracledb: {
      async getConnection() {
        return {
          async execute(sql, bind) {
            calls.push({ sql, bind });
            if (sql.includes("pkg_abany_public.get_availability_revision")) return { outBinds: { revision: "A".repeat(64) } };
            if (sql.includes("pkg_abany_public.search_demo_duty")) {
              if (searchError) throw searchError;
              return { outBinds: { contacts: { async getRows() { return rows; }, async close() {} }, total, fallback: total ? "N" : "Y", checkedAt } };
            }
            if (sql.includes("pkg_abany_public.get_home")) return { outBinds: { home: "saved-village" } };
            if (sql.includes("AS NAME")) return { rows: locationRows ?? [{ ID: "area", NAME: "Named location" }] };
            throw new Error(`Unexpected query ${sql}`);
          },
          async commit() {}, async rollback() {}, async close() {}
        };
      }
    }
  };
  vm.runInNewContext(fs.readFileSync(path.join(webRoot, "server.js"), "utf8"), {
    require: name => name === "./tools/fictional-profiles" ? require("../tools/fictional-profiles") : modules[name] || require(name), __dirname: webRoot,
    process: { env: { ABANY_DB_USER: user, ABANY_DB_PASSWORD: "test", ABANY_DB_CONNECT: "test", SESSION_SECRET: "test-secret".repeat(4) } },
    console: { error() {}, log() {} },
    module: { exports: {} }
  });
  async function request(route, { body = {}, query = {} } = {}) {
    const req = { query, body: { csrf: "token", ...body }, session: { csrf: "token", clientKey: "client" } };
    const res = {
      statusCode: 200, headers: {},
      status(code) { this.statusCode = code; return this; },
      set(name, value) { this.headers[name.toLowerCase()] = value; return this; },
      send(value) { this.body = value; return this; },
      json(value) { return this.send(value); }
    };
    await routes[route](req, res);
    return res;
  }
  return { request, calls };
}

test("saved-home search resolves its village from the same anonymous client and never saves", async () => {
  const { request, calls } = loadServer();
  const result = await request("POST /search", { body: { action: "home", search_level: "DISTRICT", search_key: "other-area" } });
  const lookup = calls.find(({ sql }) => sql.includes("pkg_abany_public.search_demo_duty"));
  assert.equal(lookup.bind.level, "VILLAGE");
  assert.equal(lookup.bind.place, "saved-village");
  assert.equal(lookup.bind.client, "client");
  assert.ok(calls.every(({ sql }) => !sql.includes("pkg_abany_public.save_home")));
  assert.equal(result.body.selectedName, "Named location");
});

test("alternate search preserves home and sends personalized results with no-store", async () => {
  const { request, calls } = loadServer({ rows: [{
    POST_LABEL: "Synthetic post", DEMO_OFFICER_ALIASES: "Example Officer", VALID_UNTIL_UTC: "2026-12-13T12:00:04.000Z"
  }], total: 1 });
  const result = await request("POST /search", { body: { search_level: "DISTRICT", search_key: "other-area" } });
  assert.equal(result.body.contacts[0].post, "Synthetic post");
  assert.equal(result.body.contacts[0].demoAliases, "Example Officer");
  assert.equal(result.headers["cache-control"], "no-store");
  assert.equal(calls.find(({ sql }) => sql.includes("search_demo_duty")).bind.place, "other-area");
  assert.ok(calls.every(({ sql }) => !sql.includes("pkg_abany_public.save_home")));
});

test("Oracle observation time and earliest contact deadline bound the whole displayed snapshot", async () => {
  const { request } = loadServer({ total: 2, rows: [
    { CONTACT_ID: 1, VALID_UNTIL_UTC: "2026-12-13T12:00:09.000Z" },
    { CONTACT_ID: 2, VALID_UNTIL_UTC: "2026-12-13T12:00:03.000Z" }
  ] });
  const result = await request("POST /search", { body: { search_level: "CELL", search_key: "area" } });
  assert.equal(result.statusCode, 200);
  assert.equal(result.body.resultCount, 2);
  assert.equal(result.body.validForMs, 3000);
  assert.equal(result.body.contacts[1].validUntil, "2026-12-13T12:00:03.000Z");
});

test("missing or expired Oracle validity metadata never publishes a contact", async () => {
  for (const row of [{ CONTACT_ID: 1 }, { CONTACT_ID: 2, VALID_UNTIL_UTC: "2026-12-13T12:00:00.000Z" }]) {
    const { request } = loadServer({ total: 1, rows: [row] });
    const result = await request("POST /search", { body: { search_level: "CELL", search_key: "area" } });
    assert.equal(result.statusCode, 503);
    assert.equal(result.body.contacts, undefined);
    assert.equal(result.body.fallback, true);
  }
});

test("same-cell village options preserve IDs and add authoritative identifiers to duplicate labels", async () => {
  const { request } = loadServer({ locationRows: [
    { ID: "village-101", NAME: "Shared name" },
    { ID: "village-102", NAME: "Shared name" },
    { ID: "village-103", NAME: "Unique name" }
  ] });
  const result = await request("GET /location-options", { query: { level: "village", parent: "cell-1" } });
  assert.deepEqual(Array.from(result.body, row => [row.ID, row.NAME, row.DISPLAY_NAME]), [
    ["village-101", "Shared name", "Shared name (village-101)"],
    ["village-102", "Shared name", "Shared name (village-102)"],
    ["village-103", "Unique name", "Unique name"]
  ]);
});

test("an empty cursor gets zero results and a fallback even if the reported count was positive", async () => {
  const { request } = loadServer({ total: 1 });
  const result = await request("POST /search", { body: { search_level: "DISTRICT", search_key: "other-area" } });
  assert.equal(result.body.resultCount, 0);
  assert.equal(result.body.fallback, true);
});

test("Oracle failure reports unavailable without asserting a valid zero-result lookup", async () => {
  const { request } = loadServer({ searchError: new Error("test database failure") });
  const result = await request("POST /search", { body: { search_level: "DISTRICT", search_key: "other-area" } });
  assert.equal(result.statusCode, 503);
  assert.equal(result.body.searchDone, undefined);
  assert.equal(result.body.fallback, true);
});

test("restricts startup identity and accepts only scalar parameters and supported location levels", async () => {
  assert.throws(() => loadServer({ user: "SYS" }), /ABANY_WEB/);
  const { request, calls } = loadServer();
  assert.equal((await request("GET /location-options", { query: { level: "constructor", parent: "place" } })).statusCode, 400);
  assert.equal((await request("GET /location-options", { query: { level: ["district"], parent: "place" } })).statusCode, 400);
  assert.equal((await request("GET /location-options", { query: { level: "district", parent: ["place"] } })).statusCode, 400);
  assert.equal(calls.length, 0);
});

test("a late location response cannot overwrite a newer choice", async () => {
  const selects = new Map();
  for (const level of ["province", "district", "sector", "cell", "village"]) {
    selects.set(level, {
      value: "", options: [],
      set innerHTML(_) { this.options = []; this.value = ""; },
      addEventListener(_, callback) { this.change = callback; },
      append(option) { this.options.push(option); }
    });
  }
  const requests = [];
  const status = { textContent: "" };
  vm.runInNewContext(fs.readFileSync(path.join(webRoot, "public/search.js"), "utf8"), {
    document: {
      getElementById(id) {
        if (id === "location-form") return { addEventListener() {} };
        return id === "location-status" ? status : selects.get(id);
      },
      createElement: () => ({})
    },
    URLSearchParams,
    fetch: () => new Promise(resolve => requests.push(resolve))
  });
  const province = selects.get("province");
  province.value = "old";
  const first = province.change();
  province.value = "new";
  const second = province.change();
  requests[1]({ ok: true, json: async () => [{ ID: "new-district", NAME: "New district" }] });
  await second;
  requests[0]({ ok: true, json: async () => [{ ID: "old-district", NAME: "Old district" }] });
  await first;
  assert.deepEqual(selects.get("district").options.map(option => option.value), ["new-district"]);
});

test("invalid new search removes the previous contact result and fallback", () => {
  const form = { addEventListener(_, callback) { this.submit = callback; } };
  const status = { textContent: "" };
  const nodes = new Map([[".results", { removed: false, remove() { this.removed = true; } }],
    ["aside.warning", { removed: false, remove() { this.removed = true; } }]]);
  const selects = Object.fromEntries(["province","district","sector","cell","village"].map(level => [level,{value:"",addEventListener(){}}]));
  vm.runInNewContext(fs.readFileSync(path.join(webRoot,"public/search.js"),"utf8"), {
    document: {
      getElementById(id) { return id === "location-form" ? form : id === "location-status" ? status : selects[id]; },
      querySelector(selector) { return nodes.get(selector); }
    }
  });
  let prevented = false;
  form.submit({ submitter: { value:"search" }, preventDefault() { prevented = true; } });
  assert(prevented);
  assert(nodes.get(".results").removed);
  assert(nodes.get("aside.warning").removed);
  assert.match(status.textContent,/Select at least a district/);
});

test("browser expires earlier Oracle deadlines on timer and tab restoration despite wall-clock differences", () => {
  for (const restore of [false, true]) {
    let monotonic = 1000;
    let wall = 900000000;
    let removed = 0;
    let scheduled;
    const listeners = {};
    const count = { textContent: '1 verified contact' };
    const results = {
      dataset: { validForMs: '3000' },
      querySelectorAll: () => [{ remove() { removed++; } }],
      querySelector: () => count,
      append() {}
    };
    vm.runInNewContext(fs.readFileSync(path.join(webRoot,'public/search.js'),'utf8'), {
      document: { getElementById: () => null, querySelector: () => results,
        createElement: () => ({setAttribute(){}}), addEventListener: (name, fn) => { listeners[name]=fn; } },
      window: { addEventListener: (name, fn) => { listeners[name]=fn; } },
      performance: { now: () => monotonic }, Date: { now: () => wall },
      setTimeout: (fn, ms) => { scheduled={fn,ms}; }
    });
    assert.equal(scheduled.ms,2000);
    assert.equal(removed,0);
    monotonic=2999;
    listeners.visibilitychange();
    assert.equal(removed,0);
    monotonic=3000;
    wall-=100000;
    if (restore) listeners.visibilitychange(); else scheduled.fn();
    assert.equal(removed,1);
    assert.equal(results.dataset.expired,'true');
    assert.equal(count.textContent,'Results need verification.');
  }
});

test("unmapped synthetic contacts never reach citizen results", async () => {
  const {request}=loadServer({total:1,rows:[{POST_LABEL:"Practice duty point - Test",CONTACT_VALUE:"NOT-A-REAL-NUMBER",DEMO_OFFICER_ALIASES:"SYNTHETIC UNKNOWN",VALID_UNTIL_UTC:"2026-12-13T12:00:04.000Z"}]});
  const result=await request("POST /search",{body:{search_level:"CELL",search_key:"area"}});
  assert.equal(result.body.contacts.length,0);assert.equal(result.body.fallback,true);
});
