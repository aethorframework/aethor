// Architecture graph, toolbar: the buttons in the corner of the frame (zoom, fit, blueprint, legend, put
// the cards back) and the layout menu, which lists the presets. See architecture.js for the graph `g`.
(function (parts) {
  parts.toolbar = function (g) {
    const graph = g.graph;
    const menuButton = graph.querySelector("[data-layout-menu]");
    const menu = graph.querySelector(".layout-options");
    const shown = graph.querySelector(".layout-current");

    // A button that shows or hides a part of the frame (the legend, the blueprint): the frame gets the
    // class `hiddenClass` while it is hidden, and the button shows as pressed while it is shown.
    function toggler(hiddenClass) {
      return function (button) {
        const hidden = graph.classList.toggle(hiddenClass);
        button.setAttribute("aria-pressed", String(!hidden));
      };
    }

    const ACTIONS = {
      in: function () { g.zoom(1); },
      out: function () { g.zoom(-1); },
      fit: function () { g.fit(); },
      blueprint: toggler("blueprint-hidden"),
      legend: toggler("legend-hidden"),
      reset: function () { g.restore(); },
    };

    graph.querySelectorAll("[data-zoom]").forEach(function (button) {
      const action = ACTIONS[button.dataset.zoom];
      if (action) button.addEventListener("click", function () { action(button); });
    });

    function isOpen() { return Boolean(menu && !menu.hidden); }

    function openMenu(open) {
      if (!menuButton || !menu) return;
      menu.hidden = !open;
      menuButton.setAttribute("aria-expanded", String(open));
    }

    // The entry of the current preset shows as chosen, and the menu button shows its icon.
    function mark() {
      graph.dataset.layout = g.current.name;
      graph.querySelectorAll("[data-layout]").forEach(function (button) {
        const chosen = button.dataset.layout === g.current.name;
        button.setAttribute("aria-checked", String(chosen));
        const icon = button.querySelector(".layout-icon");
        if (chosen && icon && shown) shown.innerHTML = icon.innerHTML;
      });
    }

    // Shows the graph laid out with the preset called `name`.
    function choose(name) {
      const preset = g.layouts.find(function (each) { return each.name === name; });
      if (!preset || preset === g.current) return;
      g.current = preset;
      mark();
      g.restore();
    }

    if (menuButton) menuButton.addEventListener("click", function () { openMenu(!isOpen()); });

    graph.querySelectorAll("[data-layout]").forEach(function (button) {
      button.addEventListener("click", function () {
        openMenu(false);
        choose(button.dataset.layout);
      });
    });

    document.addEventListener("click", function (event) {
      if (isOpen() && !event.target.closest(".layout-menu")) openMenu(false);
    });

    document.addEventListener("keydown", function (event) {
      if (event.key === "Escape" && isOpen()) openMenu(false);
    });

    return {mark: mark};
  };
})(window.AethorGraph = window.AethorGraph || {});
