// Student: IRAKOZE PEACE CEDRICK | Student ID: 20251SEN259 | Group: Monday Group I | Project: ABANYERONDO
"use strict";
// Cascading location selections. This code never computes who is "on duty".
const chain = ["province", "district", "sector", "cell", "village"];
const form = document.getElementById("location-form");
if (form) {
  const status = document.getElementById("location-status");
  let locationRequest = 0;
  async function reloadChild(parentIndex) {
    const request = ++locationRequest;
    status.textContent = "";
    for (let i = parentIndex + 1; i < chain.length; i++) {
      const select = document.getElementById(chain[i]);
      select.innerHTML = '<option value="">Choose a ' + chain[i] + "</option>";
      select.disabled = true;
    }
    const parentId = document.getElementById(chain[parentIndex]).value;
    if (!parentId || parentIndex >= chain.length - 1) return;
    const childLevel = chain[parentIndex + 1];
    const target = document.getElementById(childLevel);
    status.textContent = `Loading ${childLevel} options…`;
    try {
      const query = new URLSearchParams({ level: childLevel, parent: parentId });
      const response = await fetch("/location-options?" + query.toString());
      if (!response.ok) throw new Error("Location data unavailable");
      const locations = await response.json();
      if (request !== locationRequest) return;
      for (const item of locations) {
        const option = document.createElement("option");
        option.value = item.ID;
        option.textContent = item.DISPLAY_NAME || item.NAME;
        target.append(option);
      }
      target.disabled = locations.length === 0;
      status.textContent = locations.length ? "" : `No ${childLevel} options are available for this location.`;
    } catch {
      if (request === locationRequest) status.textContent = "Could not load locations. Choose the parent location again to retry.";
    }
  }
  chain.forEach((level, i) => {
    document.getElementById(level).addEventListener("change", () => reloadChild(i));
  });
  form.addEventListener("submit", event => {
    const target = event.submitter && event.submitter.value === "save" ? "save" : "search";
    const allowed = target === "save" ? ["village"] : ["village","cell","sector","district"];
    const selected = allowed.find(level => document.getElementById(level).value);
    if (!selected) {
      event.preventDefault();
      // A prior result no longer describes the attempted search.
      document.querySelector?.(".results")?.remove();
      document.querySelector?.("aside.warning")?.remove();
      status.textContent = target === "save" ? "Select a village to save." : "Select at least a district to search.";
      return;
    }
    document.getElementById("search-level").value = selected.toUpperCase();
    document.getElementById("search-key").value = document.getElementById(selected).value;
  });
}

// Never let an unattended page indefinitely claim a duty contact is current.
const results = document.querySelector?.(".results");
if (results && typeof results.querySelectorAll === "function" && typeof setTimeout === "function") {
  const lifetime = Number(results.dataset.validForMs);
  // Navigation time conservatively includes response transit and parsing, independent of wall-clock offset.
  const navigationMs = typeof performance !== 'undefined' ? performance.now() : 0;
  const remaining = Number.isFinite(lifetime) ? Math.max(0, Math.min(60000, lifetime) - navigationMs) : 0;
  const expires = Date.now() + remaining;
  const monotonicExpires = navigationMs + remaining;
  function expireResults(event) {
    const elapsed = typeof performance !== 'undefined' && performance.now() >= monotonicExpires;
    if (!(event?.persisted || elapsed || Date.now() >= expires) || results.dataset.expired) return;
    results.dataset.expired = "true";
    results.querySelectorAll(".contact").forEach(el => el.remove());
    const count = results.querySelector?.('[data-result-count]');
    if (count) count.textContent = 'Results need verification.';
    const message = document.createElement("p");
    message.setAttribute("role", "status");
    message.textContent = "These results have expired. Refresh the duty information before relying on it. In an emergency call 112.";
    results.append(message);
  }
  setTimeout(expireResults, remaining);
  expireResults();
  document.addEventListener("visibilitychange", expireResults);
  window.addEventListener("pageshow", expireResults);
}

 // Decorative initials make scheduled contacts easy to scan.
 document.querySelectorAll?.(".contact-core").forEach(core => {
   const name = core.querySelector("h3")?.textContent?.trim();
   if (!name) return;
   const avatar = document.createElement("span");
   avatar.className = "contact-avatar";
   avatar.setAttribute("aria-hidden", "true");
   avatar.textContent = name.split(/\s+/).slice(0, 2).map(part => part[0]).join("");
   core.prepend(avatar);
 });

// Recheck open results when an operator changes availability. No search audit is
// created for unchanged revisions. Fail closed if verification is unavailable.
(() => {
  const panel = document.querySelector?.(".results");
  const revision = panel?.dataset?.availabilityRevision;
  if (!revision || typeof fetch !== "function") return;
  let busy = false, stopped = false;
  function clearContacts() {
    panel.querySelectorAll(".contact").forEach(el => el.remove());
    const count = panel.querySelector("[data-result-count]");
    if (count) count.textContent = "Checking current availability…";
  }
  function unavailable() {
    stopped = true;
    clearContacts();
    const message = document.createElement("p");
    message.setAttribute("role", "status");
    message.textContent = "Availability could not be checked. Select Refresh to try again.";
    panel.append(message);
  }
  async function check() {
    if (busy || stopped || document.hidden) return;
    busy = true;
    try {
      const response = await fetch("/availability-revision", { cache: "no-store", credentials: "same-origin", signal: AbortSignal.timeout(4000) });
      if (!response.ok) throw new Error("Availability check failed");
      const data = await response.json();
      if (typeof data.revision !== "string" || !/^[A-F0-9]{64}$/.test(data.revision)) throw new Error("Invalid revision");
      if (data.revision !== revision) {
        stopped = true;
        clearContacts();
        const form = panel.querySelector("form");
        if (form) form.requestSubmit();
        else unavailable();
      }
    } catch { unavailable(); }
    finally { busy = false; }
  }
  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) {
      panel.style.visibility = "hidden";
      void check().finally(() => { if (!stopped) panel.style.visibility = ""; });
    }
  });
  setInterval(() => { void check(); }, 5000);
})();
