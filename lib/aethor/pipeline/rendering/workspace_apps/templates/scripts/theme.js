// Aethor apps portal, theme: applies the saved or system theme before first paint, then lets the switch
// at the head of the sidebar (sun and moon) change between light and dark mode. The choice is kept in
// the browser. The switch is on in dark mode.
(function () {
  const root = document.documentElement;
  const KEY = "aethor-theme";
  const COLORS = {light: "#F4F5FF", dark: "#070818"};

  function saved() {
    try { return localStorage.getItem(KEY); } catch (e) { return null; }
  }

  function apply(theme) {
    root.dataset.theme = theme;
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.content = COLORS[theme];
    const toggle = document.querySelector("[data-theme-toggle]");
    if (toggle) toggle.setAttribute("aria-checked", String(theme === "dark"));
  }

  let initial = saved();
  if (initial !== "light" && initial !== "dark") {
    initial = window.matchMedia("(prefers-color-scheme: light)").matches ? "light" : "dark";
  }
  apply(initial);

  document.addEventListener("DOMContentLoaded", function () {
    const toggle = document.querySelector("[data-theme-toggle]");
    if (!toggle) return;
    apply(root.dataset.theme);
    toggle.addEventListener("click", function () {
      const next = root.dataset.theme === "light" ? "dark" : "light";
      apply(next);
      try { localStorage.setItem(KEY, next); } catch (e) {}
    });
  });
})();
