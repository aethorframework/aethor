// Aethor apps portal, footer: the year of the copyright is the reader's current year, so the page
// rendered once stays right in the years after.
document.addEventListener("DOMContentLoaded", function () {
  document.querySelectorAll("[data-year]").forEach(function (year) {
    year.textContent = String(new Date().getFullYear());
  });
});
