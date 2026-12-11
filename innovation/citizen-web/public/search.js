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
        option.textContent = item.NAME;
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
  const expires = Date.now() + 60000;
  function expireResults() {
    if (Date.now() < expires || results.dataset.expired) return;
    results.dataset.expired = "true";
    results.querySelectorAll(".contact").forEach(el => el.remove());
    const message = document.createElement("p");
    message.setAttribute("role", "status");
    message.textContent = "These results have expired. Refresh verified results before relying on them. In an emergency call 112.";
    results.append(message);
  }
  setTimeout(expireResults, 60000);
  document.addEventListener("visibilitychange", expireResults);
  window.addEventListener("pageshow", expireResults);
}
