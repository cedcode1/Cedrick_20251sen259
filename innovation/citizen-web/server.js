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

const app = express();
const PORT = Number(process.env.PORT || 3000);
const secret = process.env.SESSION_SECRET || "";
if (secret.length < 32 || secret.startsWith("REPLACE")) {
  throw new Error("Set a private, random SESSION_SECRET (32+ characters) in .env.");
}
if (!process.env.ABANY_DB_USER || !process.env.ABANY_DB_PASSWORD || !process.env.ABANY_DB_CONNECT) {
  throw new Error("Set ABANY_DB_USER, ABANY_DB_PASSWORD and ABANY_DB_CONNECT in .env.");
}
if (process.env.ABANY_DB_USER.toLowerCase() === "cedrick_admin") {
  throw new Error("Never connect the public citizen website using a PDB DBA account.");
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
  return req.session && req.session.csrf && req.body.csrf === req.session.csrf;
}
const locationTables = {
  district: { table: "district", key: "district_id", label: "district_name", parent: "province_id" },
  sector: { table: "sector", key: "sector_id", label: "sector_name", parent: "district_id" },
  cell: { table: "cell", key: "cell_id", label: "cell_name", parent: "sector_id" },
  village: { table: "village", key: "village_id", label: "village_name", parent: "cell_id" }
};
const allowedLevels = new Set(["VILLAGE", "CELL", "SECTOR", "DISTRICT"]);
async function withConnection(run) {
  const conn = await oracledb.getConnection({
    user: process.env.ABANY_DB_USER,
    password: process.env.ABANY_DB_PASSWORD,
    connectString: process.env.ABANY_DB_CONNECT
  });
  try { return await run(conn); }
  finally { await conn.close(); }
}
async function getHome(conn, key) {
  const { outBinds } = await conn.execute(
    "BEGIN cedrick_admin.pkg_abanyerondo.get_home(:client,:home); END;",
    { client: key, home: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 100 } }
  );
  return outBinds.home || null;
}
function cleanId(value) {
  const result = String(value || "").trim();
  if (!result || result.length > 250) throw new Error("Select a valid location.");
  return result;
}
async function showHome(req, res, extra = {}) {
  const s = session(req);
  try {
    const data = await withConnection(async conn => {
      const [provinces, home] = await Promise.all([
        conn.execute("SELECT province_id AS ID, province_name AS NAME FROM cedrick_admin.province ORDER BY province_name"),
        getHome(conn, s.clientKey)
      ]);
      return { provinces: provinces.rows, savedHome: home };
    });
    const page = render({ pageTitle: "Find local help", csrf: s.csrf, ...data, ...extra });
    res.status(page.status).send(page.html);
  } catch (err) {
    console.error("Location search service unavailable:", err.code || err.message);
    const page = render({
      pageTitle: "Service unavailable", csrf: s.csrf, provinces: [],
      error: "Verified security contact search is temporarily unavailable. If there is an emergency, use the official emergency number 112.",
      fallback: true, ...extra
    }, 503);
    res.status(page.status).send(page.html);
  }
}
app.get("/", (req, res) => showHome(req, res, { notice: req.query.saved ? "Home location saved." : null }));
app.get("/location-options", async (req, res) => {
  session(req);
  const kind = String(req.query.level || "").toLowerCase();
  const def = locationTables[kind];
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
      return result.rows;
    });
    res.json(rows);
  } catch (err) {
    console.error("Location options failed:", err.code || err.message);
    res.status(503).json({ error: "Location data unavailable" });
  }
});
app.post("/save-home", async (req, res) => {
  const s = session(req);
  if (!validCsrf(req)) return res.status(403).send("Invalid form token");
  if (String(req.body.search_level).toUpperCase() !== "VILLAGE") {
    return showHome(req, res, { error: "Choose a village before saving home." });
  }
  try {
    const village = cleanId(req.body.search_key);
    await withConnection(async conn => {
      await conn.execute("BEGIN cedrick_admin.pkg_abanyerondo.save_home(:client,:village); END;",
        { client: s.clientKey, village }, { autoCommit: true });
    });
    return res.redirect("/?saved=1");
  } catch (err) {
    console.error("Save home failed:", err.code || err.message);
    return showHome(req, res, { error: "Could not save that home village. Please choose a valid village." });
  }
});
app.post("/search", async (req, res) => {
  const s = session(req);
  if (!validCsrf(req)) return res.status(403).send("Invalid form token");
  const level = String(req.body.search_level || "").toUpperCase();
  if (!allowedLevels.has(level)) return showHome(req, res, { error: "Select a village, cell, sector, or district." });
  let key;
  try { key = cleanId(req.body.search_key); } catch { return showHome(req, res, { error: "Choose a location." }); }
  try {
    const found = await withConnection(async conn => {
      let cur;
      try {
        const r = await conn.execute(
          "BEGIN cedrick_admin.pkg_abanyerondo.search_contacts(:level,:place,:client,:contacts,:total,:fallback); END;",
          { level, place: key, client: s.clientKey,
            contacts: { dir: oracledb.BIND_OUT, type: oracledb.CURSOR },
            total: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
            fallback: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 1 } }
        );
        cur = r.outBinds.contacts;
        // For an academic demo, cap display size. If count >100 say more exist.
        const data = await cur.getRows(100);
        await cur.close(); cur = null;
        await conn.commit();  // persist audit row only after successful fetch
        return { total: r.outBinds.total, fallback: r.outBinds.fallback === "Y",
                 rows: data.map(x => ({
                   post: x.POST_LABEL, label: x.CONTACT_LABEL,
                   value: x.CONTACT_VALUE, channel: x.CHANNEL_TYPE,
                   verified: x.LAST_VERIFIED_AT ? new Date(x.LAST_VERIFIED_AT).toLocaleString("en-RW", { timeZone: "Africa/Kigali" }) : ""
                 })) };
      } catch (err) { await conn.rollback(); throw err; }
      finally { if (cur) await cur.close(); }
    });
    return showHome(req, res, {
      searchDone: true, contacts: found.rows, resultCount: found.total,
      truncated: found.total > found.rows.length, fallback: found.fallback,
      selectedLevel: level, selectedKey: key
    });
  } catch (err) {
    console.error("Contact search failed:", err.code || err.message);
    return showHome(req, res, { error: "The system could not verify active contacts for that location. Please use official emergency services if needed.", fallback: true });
  }
});
app.listen(PORT, "127.0.0.1", () => {
  console.log(`ABANYERONDO citizen demo listening on http://127.0.0.1:${PORT}`);
  console.log("Not an official emergency service; do not expose this demo publicly.");
});
