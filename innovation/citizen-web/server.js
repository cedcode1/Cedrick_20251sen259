// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// ABANYERONDO citizen site: Node.js + Express + Handlebars + real Oracle PL/SQL.
// Never show a scheduled/unconfirmed worker or use hardcoded success results.
require("dotenv").config();
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");
const express = require("express");
const handlebars = require("handlebars");
const cookieSession = require("cookie-session");
const oracledb = require("oracledb");
const {displayAliases,isPracticeContact,practicePeople}=require("./tools/fictional-profiles");

const app = express();
const PORT = Number(process.env.PORT || 3000);
const secret = process.env.SESSION_SECRET || "";
if (secret.length < 32 || secret.startsWith("REPLACE")) {
  throw new Error("Set a private, random SESSION_SECRET (32+ characters) in .env.");
}
if (!process.env.ABANY_DB_USER || !process.env.ABANY_DB_PASSWORD || !process.env.ABANY_DB_CONNECT) {
  throw new Error("Set ABANY_DB_USER, ABANY_DB_PASSWORD and ABANY_DB_CONNECT in .env.");
}
if (process.env.ABANY_DB_USER.toUpperCase() !== "ABANY_WEB") {
  throw new Error("Connect the public citizen website as ABANY_WEB.");
}
oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;
app.disable("x-powered-by");
app.use(express.urlencoded({ extended: false, limit: "10kb" }));
app.use(cookieSession({
  name: "abany_citizen",
  keys: [secret],
  sameSite: "lax",
  httpOnly: true,
  secure: process.env.NODE_ENV === "production",
  maxAge: 30 * 24 * 3600 * 1000
}));
app.use("/public", express.static(path.join(__dirname, "public"), { maxAge: "1h" }));

const templates = {};
for (const name of ["layout", "home"]) {
  templates[name] = handlebars.compile(fs.readFileSync(path.join(__dirname, "views", name + ".hbs"), "utf8"));
}
function render(data, status = 200) {
  const body = templates.home(data);
  return { status, html: templates.layout({ ...data, body: new handlebars.SafeString(body) }) };
}
function session(req) {
  if (!req.session.clientKey) req.session.clientKey = crypto.randomUUID();
  if (!req.session.csrf) req.session.csrf = crypto.randomBytes(24).toString("hex");
  return req.session;
}
function validCsrf(req) {
  return req.session && req.session.csrf && req.body?.csrf === req.session.csrf;
}
const locationTables = {
  district: { table: "district", key: "district_id", label: "district_name", parent: "province_id" },
  sector: { table: "sector", key: "sector_id", label: "sector_name", parent: "district_id" },
  cell: { table: "cell", key: "cell_id", label: "cell_name", parent: "sector_id" },
  village: { table: "village", key: "village_id", label: "village_name", parent: "cell_id" }
};
function locationTable(level) {
  if (typeof level !== "string") return undefined;
  const kind = level.toLowerCase();
  return Object.hasOwn(locationTables, kind) ? locationTables[kind] : undefined;
}
async function withConnection(run) {
  const conn = await oracledb.getConnection({
    user: process.env.ABANY_DB_USER,
    password: process.env.ABANY_DB_PASSWORD,
    connectString: process.env.ABANY_DB_CONNECT
  });
  try { return await run(conn); }
  finally { await conn.close(); }
}
async function availabilityRevision(conn) {
  const { outBinds } = await conn.execute("BEGIN cedrick_admin.pkg_abany_public.get_availability_revision(:revision); END;",
    { revision: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 64 } });
  if (!/^[A-F0-9]{64}$/.test(outBinds.revision)) throw new Error("Invalid availability revision.");
  return outBinds.revision;
}
app.get("/availability-revision", async (_req, res) => {
  res.set("Cache-Control", "no-store");
  try { return res.json({ revision: await withConnection(availabilityRevision) }); }
  catch { return res.status(503).json({ error: "Availability is temporarily unavailable." }); }
});
async function getHome(conn, key) {
  const { outBinds } = await conn.execute(
    "BEGIN cedrick_admin.pkg_abany_public.get_home(:client,:home); END;",
    { client: key, home: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 400 } }
  );
  return outBinds.home || null;
}
function cleanId(value) {
  const result = typeof value === "string" ? value.trim() : "";
  if (!result || result.length > 250) throw new Error("Select a valid location.");
  return result;
}
async function getLocationName(conn, def, id) {
  const { rows } = await conn.execute(
    `SELECT ${def.label} AS NAME FROM cedrick_admin.${def.table} WHERE ${def.key}=:id`,
    { id }
  );
  return rows[0]?.NAME;
}
async function getPageData(conn, clientKey) {
  const { rows: provinces } = await conn.execute(
    "SELECT province_id AS ID, province_name AS NAME FROM cedrick_admin.province ORDER BY province_name"
  );
  const homeId = await getHome(conn, clientKey);
  const savedHome = homeId ? await getLocationName(conn, locationTables.village, homeId) : undefined;
  return { provinces, homeId, savedHome };
}
function sendHome(res, s, data, status = 200) {
  const page = render({ pageTitle: "Find local help", csrf: s.csrf, ...data }, status);
  return res.set("Cache-Control", "no-store").status(page.status).send(page.html);
}
async function showHome(req, res, extra = {}, status = 200) {
  const s = session(req);
  try {
    const data = await withConnection(conn => getPageData(conn, s.clientKey));
    return sendHome(res, s, { ...data, ...extra }, status);
  } catch (err) {
    console.error("Location search service unavailable:", err.code || err.message);
    return sendHome(res, s, {
      pageTitle: "Service unavailable", provinces: [],
      error: "Security duty contact search is temporarily unavailable.",
      fallback: true
    }, 503);
  }
}
app.get("/", (req, res) => showHome(req, res, { notice: req.query.saved === "1" ? "Home location saved." : null }));
app.get("/location-options", async (req, res) => {
  const def = locationTable(req.query.level);
  if (!def) return res.status(400).json({ error: "Invalid location level" });
  let parent;
  try { parent = cleanId(req.query.parent); } catch { return res.status(400).json({ error: "Missing parent location" }); }
  try {
    // SQL identifiers are chosen exclusively from a hardcoded server whitelist.
    const rows = await withConnection(async conn => {
      const result = await conn.execute(
        `SELECT ${def.key} AS ID, ${def.label} AS NAME FROM cedrick_admin.${def.table} WHERE ${def.parent}=:parent ORDER BY ${def.label}`,
        { parent }
      );
      const names = new Map();
      if (def.table === 'village') {
        for (const row of result.rows) names.set(row.NAME, (names.get(row.NAME) || 0) + 1);
      }
      return result.rows.map(row => ({ ...row, DISPLAY_NAME: names.get(row.NAME) > 1 ? `${row.NAME} (${row.ID})` : row.NAME }));
    });
    res.json(rows);
  } catch (err) {
    console.error("Location options failed:", err.code || err.message);
    res.status(503).json({ error: "Location data unavailable" });
  }
});
app.post("/save-home", async (req, res) => {
  const s = session(req);
  res.set("Cache-Control", "no-store");
  if (!validCsrf(req)) return res.status(403).send("Invalid form token");
  if (locationTable(req.body.search_level) !== locationTables.village) {
    return showHome(req, res, { error: "Choose a village before saving home." }, 400);
  }
  let village;
  try { village = cleanId(req.body.search_key); }
  catch { return showHome(req, res, { error: "Choose a village before saving home." }, 400); }
  try {
    await withConnection(async conn => {
      await conn.execute("BEGIN cedrick_admin.pkg_abany_public.save_home(:client,:village); END;",
        { client: s.clientKey, village }, { autoCommit: true });
    });
    return res.redirect(303, "/?saved=1");
  } catch (err) {
    if (err.errorNum === 20511) {
      return showHome(req, res, { error: "Could not find that village. Choose a village again." }, 400);
    }
    console.error("Save home failed:", err.code || err.message);
    return showHome(req, res, { error: "Home location could not be saved. Try again later.", fallback: true }, 503);
  }
});
app.post("/search", async (req, res) => {
  const s = session(req);
  res.set("Cache-Control", "no-store");
  if (!validCsrf(req)) return res.status(403).send("Invalid form token");
  const useHome = req.body.action === "home";
  const def = useHome ? locationTables.village : locationTable(req.body.search_level);
  if (!def) return showHome(req, res, { error: "Select a village, cell, sector, or district." }, 400);
  let key;
  if (!useHome) {
    try { key = cleanId(req.body.search_key); }
    catch { return showHome(req, res, { error: "Choose a location." }, 400); }
  }
  try {
    const page = await withConnection(async conn => {
      const data = await getPageData(conn, s.clientKey);
      const selectedKey = useHome ? data.homeId : key;
      if (!selectedKey) return { data: { ...data, error: "Save a village as home before searching there." }, status: 400 };
      const selectedName = useHome ? data.savedHome : await getLocationName(conn, def, selectedKey);
      if (!selectedName) return { data: { ...data, error: "Could not find that location. Choose a location again." }, status: 400 };
      let cur;
      try {
        // Capture the revision before the search so a concurrent report triggers revalidation.
        const revision = await availabilityRevision(conn);
        const r = await conn.execute(
          "BEGIN cedrick_admin.pkg_abany_public.search_demo_duty(:level,:place,:client,:contacts,:total,:fallback,:checkedAt); END;",
          { level: def.table.toUpperCase(), place: selectedKey, client: s.clientKey,
            contacts: { dir: oracledb.BIND_OUT, type: oracledb.CURSOR },
            total: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
            fallback: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 1 },
            checkedAt: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 40 } }
        );
        cur = r.outBinds.contacts;
        // The extra row detects truncation from the same cursor as the visible results.
        const rows = await cur.getRows(101);
        await cur.close(); cur = null;
        const observedAt = Date.parse(r.outBinds.checkedAt);
        if (!Number.isFinite(observedAt) || rows.some(row => !Number.isFinite(Date.parse(row.VALID_UNTIL_UTC)) || Date.parse(row.VALID_UNTIL_UTC) <= observedAt)) {
          throw new Error('Invalid or expired Oracle validity metadata');
        }
        const validForMs = Math.min(60000, ...rows.map(row => Date.parse(row.VALID_UNTIL_UTC) - observedAt));
        await conn.commit();  // persist audit row only after successful fetch
        const contacts = rows.slice(0, 100).filter(x => {
          const practice = isPracticeContact(x.CONTACT_VALUE, x.DEMO_OFFICER_ALIASES);
          const display = displayAliases(x.DEMO_OFFICER_ALIASES) || "";
          return x.CONTACT_VALUE !== "NOT-A-REAL-NUMBER" ? !/SYNTHETIC/i.test(display) : practice && !/SYNTHETIC/i.test(display);
        }).map(x => ({
          post: typeof x.POST_LABEL === "string" ? x.POST_LABEL.replace(/^Practice duty point\s*[-–]\s*/i, "Duty point · ") : x.POST_LABEL, label: x.CONTACT_LABEL, validUntil: x.VALID_UNTIL_UTC,
          value: x.CONTACT_VALUE, channel: x.CHANNEL_TYPE,
          practiceProfile: isPracticeContact(x.CONTACT_VALUE,x.DEMO_OFFICER_ALIASES),
          practicePeople: practicePeople(x.DEMO_OFFICER_ALIASES),
          demoAliases: displayAliases(x.DEMO_OFFICER_ALIASES) || null,
          shiftEnd: x.EARLIEST_SHIFT_END ? new Date(x.EARLIEST_SHIFT_END).toLocaleString('en-RW', { timeZone: 'Africa/Kigali' }) : '',
          verified: x.LAST_VERIFIED_AT ? new Date(x.LAST_VERIFIED_AT).toLocaleString("en-RW", { timeZone: "Africa/Kigali" }) : ""
        }));
        return { data: {
          ...data, searchDone: true, availabilityRevision: revision, contacts, hasPracticeContacts: contacts.some(x=>x.practiceProfile), resultCount: contacts.length, validForMs,
          truncated: rows.length > 100, fallback: contacts.length === 0,
          selectedName, selectedLevel: def.table, selectedKey, checkedAt: new Date().toLocaleString('en-RW', { timeZone: 'Africa/Kigali' })
        }, status: 200 };
      } catch (err) { await conn.rollback(); throw err; }
      finally { if (cur) await cur.close(); }
    });
    return sendHome(res, s, page.data, page.status);
  } catch (err) {
    if (err.errorNum === 20531) {
      return showHome(req, res, { error: "Could not find that location. Choose a location again." }, 400);
    }
    console.error("Contact search failed:", err.code || err.message);
    return showHome(req, res, { error: "Security duty contact search is temporarily unavailable.", fallback: true }, 503);
  }
});
app.listen(PORT, "127.0.0.1", () => {
  console.log(`ABANYERONDO citizen demo listening on http://127.0.0.1:${PORT}`);
  console.log("Not an official emergency service; do not expose this demo publicly.");
});
