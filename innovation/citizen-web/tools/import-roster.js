"use strict";
// IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
// Local owner CLI, never mounted as an Express route. Only synthetic documents.
const fs = require("node:fs");
const oracledb = require("oracledb");
require("dotenv").config();
async function main() {
  const args = process.argv.slice(2);
  if (!args[0] || args.slice(1).some(x=>!["--allow-missing","--preview"].includes(x)) || args.length>3)
    throw new Error("Usage: node tools/import-roster.js document.json [--allow-missing] [--preview]");
  const stat = fs.statSync(args[0]);
  if (!stat.isFile() || stat.size > 1000000) throw new Error("Expected a JSON file no larger than 1 MB.");
  const document = fs.readFileSync(args[0], "utf8");
  JSON.parse(document); // database performs authoritative strict validation
  if (process.env.ABANY_AUTH_DB_USER?.toUpperCase() !== "CEDRICK_ADMIN" ||
      !process.env.ABANY_AUTH_DB_PASSWORD || !process.env.ABANY_AUTH_DB_CONNECT)
    throw new Error("Set private ABANY_AUTH_DB_USER/PASSWORD/CONNECT; never use ABANY_WEB.");
  const conn = await oracledb.getConnection({user:process.env.ABANY_AUTH_DB_USER,password:process.env.ABANY_AUTH_DB_PASSWORD,connectString:process.env.ABANY_AUTH_DB_CONNECT});
  try {
    const check = await conn.execute("SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') FROM dual");
    if (check.rows[0][0] !== "CEDRICK_ADMIN" || check.rows[0][1] !== "MON_20251SEN259_CEDRICK_AB_DB") throw new Error("Wrong PDB or schema.");
    const out = {dir:oracledb.BIND_OUT,type:oracledb.NUMBER};
    const r = await conn.execute("BEGIN pkg_p5_roster.replace_document(:doc,:allow_missing,:created,:updated,:absent,:replay); END;",
      {doc:{val:document,type:oracledb.CLOB},allow_missing:args.includes("--allow-missing")?"Y":"N",created:out,updated:out,absent:out,replay:{dir:oracledb.BIND_OUT,type:oracledb.STRING,maxSize:1}});
    if (args.includes("--preview")) { await conn.rollback(); console.log("Preview rolled back; no roster changes persisted:", r.outBinds); }
    else { await conn.commit(); console.log("Committed synthetic roster:", r.outBinds); }
  } catch (err) { await conn.rollback(); throw err; }
  finally { await conn.close(); }
}
main().catch(err=>{console.error("Import failed:",err.message);process.exitCode=1;});
