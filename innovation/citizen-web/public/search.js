"use strict";
// Cascading location selections. This code never computes who is "on duty".
const chain = ["province", "district", "sector", "cell", "village"];
const form = document.getElementById("location-form");
if (form) {
  async function reloadChild(parentIndex) {
    for (let i = parentIndex + 1; i < chain.length; i++) {
      const select = document.getElementById(chain[i]);
      select.innerHTML = '<option value="">Choose a ' + chain[i] + "</option>";
      select.disabled = true;
    }
    const parentId = document.getElementById(chain[parentIndex]).value;
    if (!parentId || parentIndex >= chain.length - 1) return;
    const childLevel = chain[parentIndex + 1];
    const target = document.getElementById(childLevel);
    try {
      const query = new URLSearchParams({ level: childLevel, parent: parentId });
      const response = await fetch("/location-options?" + query.toString());
      if (!response.ok) throw new Error("Location data unavailable");
      for (const item of await response.json()) {
        const option = document.createElement("option");
        option.value = item.ID;
        option.textContent = item.NAME;
        target.append(option);
      }
      target.disabled = false;
    } catch {
      alert("Could not load locations. Check the database connection.");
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
      alert(target === "save" ? "Please select a village to save." : "Select at least a district to search.");
      return;
    }
    document.getElementById("search-level").value = selected.toUpperCase();
    document.getElementById("search-key").value = document.getElementById(selected).value;
  });
}
