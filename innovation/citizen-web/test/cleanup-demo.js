// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Recovery cleanup for an interrupted, opt-in MANUAL demo. Never deletes geography.
require("dotenv").config();
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const db = require("oracledb");
db.outFormat = db.OUT_FORMAT_OBJECT;
const stateFile = path.resolve(__dirname, "../.manual-demo-state.json");
if (!fs.existsSync(stateFile)) throw Error("No manual demo state file exists; nothing to clean.");
if (!process.env.ABANY_TEST_ADMIN_PASSWORD) throw Error("Set process-only ABANY_TEST_ADMIN_PASSWORD.");
const state = JSON.parse(fs.readFileSync(stateFile, "utf8"));
assert.match(state.tag, /^P4WEB_\d+$/);
assert.match(state.clientKey, /^[0-9a-f-]{36}$/i);
const label = `SYNTHETIC DEMO ${state.tag} - NOT AN EMERGENCY SERVICE`;
let conn;
(async () => {
 try {
  conn = await db.getConnection({ user: process.env.ABANY_TEST_ADMIN_USER || "cedrick_admin",
   password: process.env.ABANY_TEST_ADMIN_PASSWORD, connectString: process.env.ABANY_DB_CONNECT });
  const id = (await conn.execute("SELECT SYS_CONTEXT('USERENV','CON_NAME') PDB FROM dual")).rows[0];
  assert.equal(id.PDB, "MON_20251SEN259_CEDRICK_AB_DB");
  const count = async table => (await conn.execute(`SELECT COUNT(*) N FROM ${table}`)).rows[0].N;
  const before = await Promise.all(["province","district","sector","cell","village"].map(count));
  const posts = (await conn.execute("SELECT post_id ID FROM patrol_post WHERE post_label=:label",{label})).rows.map(r=>r.ID);
  if (state.shift) assert(Number.isSafeInteger(state.shift) && state.shift > 0);
  const shifts = [...new Set([...(state.shift ? [state.shift] : []), ...(await conn.execute("SELECT DISTINCT shift_id ID FROM duty_assignment WHERE officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:tag)",{tag:state.tag})).rows.map(r=>r.ID)])];
  const assignments = "SELECT assignment_id FROM duty_assignment WHERE officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:tag)";
  await conn.execute("DELETE FROM contact_lookup_audit WHERE client_key=:key",{key:state.clientKey});
  await conn.execute("DELETE FROM citizen_location_pref WHERE client_key=:key",{key:state.clientKey});
  await conn.execute(`DELETE FROM duty_attendance WHERE assignment_id IN (${assignments})`,{tag:state.tag});
  await conn.execute(`DELETE FROM duty_change_log WHERE assignment_id IN (${assignments})`,{tag:state.tag});
  await conn.execute("DELETE FROM duty_assignment WHERE officer_id IN (SELECT officer_id FROM officer_reference WHERE source_code=:tag)",{tag:state.tag});
  for (const post of posts) {
   await conn.execute("DELETE FROM public_duty_contact WHERE post_id=:id",{id:post});
   await conn.execute("DELETE FROM post_coverage WHERE post_id=:id",{id:post});
   await conn.execute("DELETE FROM patrol_post WHERE post_id=:id AND post_label=:label",{id:post,label});
  }
  for (const shift of shifts) await conn.execute("DELETE FROM duty_shift WHERE shift_id=:id",{id:shift});
  await conn.execute("DELETE FROM personnel_event WHERE source_code=:tag",{tag:state.tag});
  await conn.execute("DELETE FROM officer_reference WHERE source_code=:tag",{tag:state.tag});
  await conn.execute("DELETE FROM personnel_source WHERE source_code=:tag",{tag:state.tag});
  await conn.execute("DELETE FROM authority_user WHERE login_name=:tag",{tag:state.tag});
  const after = await Promise.all(["province","district","sector","cell","village"].map(count));
  assert.deepEqual(after,before,"Geography changed during cleanup");
  const remaining = (await conn.execute("SELECT COUNT(*) N FROM personnel_source WHERE source_code=:tag",{tag:state.tag})).rows[0].N;
  assert.equal(remaining,0);
  await conn.commit();
  fs.rmSync(stateFile);
  console.log(`PASS: cleaned only synthetic tag ${state.tag}; geography counts unchanged (${after.join(', ')}).`);
 } catch (err) {
  if(conn) await conn.rollback();
  console.error("CLEANUP FAILED:",err.code || err.message);
  process.exitCode=1;
 } finally { if(conn) await conn.close(); }
})().catch(err=>{console.error(err.message);process.exitCode=1;});
