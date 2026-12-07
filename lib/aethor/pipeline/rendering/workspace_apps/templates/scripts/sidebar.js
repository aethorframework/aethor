// Aethor apps portal, sidebar: folds to a narrow rail and back, and the choice is kept in the browser as
// the theme is. Clicking the logo of an adapter in a chip slides its name out, or back, and stops it ringing.
(function () {
  const KEY = "aethor-sidebar";

  function fold(folded) {
    const workspace = document.getElementById("workspace");
    const toggle = document.querySelector("[data-sidebar-toggle]");
    if (!workspace || !toggle) return;
    workspace.classList.toggle("sidebar-folded", folded);
    toggle.setAttribute("aria-expanded", String(!folded));
  }

  document.addEventListener("DOMContentLoaded", function () {
    let folded = false;
    try { folded = localStorage.getItem(KEY) === "folded"; } catch (e) {}
    fold(folded);
    const toggle = document.querySelector("[data-sidebar-toggle]");
    if (!toggle) return;
    toggle.addEventListener("click", function () {
      const next = toggle.getAttribute("aria-expanded") === "true";
      fold(next);
      try { localStorage.setItem(KEY, next ? "folded" : "open"); } catch (e) {}
    });
  });

  // The adapter logo does not follow the chip it sits in: this runs first (capture), so the chip's link
  // or flyout does not. A click also answers the logo, which stops ringing (chips.css) until the
  // pointer leaves it.
  document.addEventListener("click", function (event) {
    const adapter = event.target.closest(".chip-adapter");
    if (!adapter) return;
    event.preventDefault();
    event.stopPropagation();
    adapter.classList.toggle("is-named");
    adapter.classList.add("is-answered");
  }, true);

  document.addEventListener("pointerout", function (event) {
    const adapter = event.target.closest && event.target.closest(".chip-adapter");
    if (adapter && !adapter.contains(event.relatedTarget)) adapter.classList.remove("is-answered");
  });
})();
