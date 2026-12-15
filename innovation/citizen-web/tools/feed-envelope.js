"use strict";
// IRAKOZE PEACE CEDRICK | 20251SEN259 | Monday Group I | ABANYERONDO
// Synthetic upstream integrity demonstration; real feed protocol is not known.
const crypto = require("node:crypto");
const { TextDecoder } = require("node:util");
const kinds = new Set(["ROSTER", "EVENT"]);
const MAX_DOCUMENT_BYTES = 5_000_000;
const sourceOK = source => typeof source === "string" && /^P5_ROSTER_[A-Z0-9_]{1,40}$/.test(source);
const keyOK = key => typeof key === "string" && Buffer.byteLength(key, "utf8") >= 32;
function mac(kind, source, payload, key) {
  return crypto.createHmac("sha256", key).update(kind + "\n" + source + "\n" + payload, "utf8").digest("hex");
}
function decode(payload) {
  if (typeof payload !== "string" || payload.length > 6_666_668 || !/^[A-Za-z0-9+/]*={0,2}$/.test(payload))
    throw Error("Invalid or oversized feed encoding.");
  const bytes = Buffer.from(payload, "base64");
  if (!bytes.length || bytes.length > MAX_DOCUMENT_BYTES || bytes.toString("base64") !== payload) throw Error("Invalid feed encoding.");
  const document = new TextDecoder("utf-8", {fatal:true, ignoreBOM:true}).decode(bytes);
  return {document, parsed:JSON.parse(document)};
}
function signEnvelope(kind, bytes, key) {
  if (!kinds.has(kind) || !keyOK(key) || !Buffer.isBuffer(bytes)) throw Error("Invalid kind or signing key.");
  const payload = bytes.toString("base64");
  const {parsed} = decode(payload);
  const source = parsed?.source_code;
  if (!sourceOK(source)) throw Error("Synthetic source required.");
  return {kind,source_code:source,payload_b64:payload,signature:mac(kind,source,payload,key)};
}
function verifyEnvelope(envelope, keys) {
  if (!envelope || typeof envelope !== "object" || Array.isArray(envelope) ||
    Object.keys(envelope).sort().join(",") !== "kind,payload_b64,signature,source_code" ||
    !kinds.has(envelope.kind) || !sourceOK(envelope.source_code) ||
    typeof envelope.signature !== "string" || !/^[a-f0-9]{64}$/.test(envelope.signature))
    throw Error("Invalid signed envelope.");
  const key = Object.hasOwn(keys,envelope.source_code) ? keys[envelope.source_code] : undefined;
  if (!keyOK(key)) throw Error("Untrusted synthetic source.");
  const {document,parsed} = decode(envelope.payload_b64);
  const expected = Buffer.from(mac(envelope.kind,envelope.source_code,envelope.payload_b64,key),"hex");
  if (!crypto.timingSafeEqual(expected,Buffer.from(envelope.signature,"hex")) || parsed?.source_code !== envelope.source_code)
    throw Error("Feed signature or source mismatch.");
  return {kind:envelope.kind,source:envelope.source_code,document};
}
module.exports={signEnvelope,verifyEnvelope,sourceOK,keyOK};
