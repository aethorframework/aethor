// Architecture graph, view: how much of the scene the frame shows. The scene is zoomed (wheel, pinch, the
// buttons or + - 0) and fitted to the frame; see architecture.js for the graph `g`.
(function (parts) {
  const MARGIN = 40;            // free space around the graph when it is fitted to the frame
  const MIN_ZOOM = 0.25;
  const MAX_ZOOM = 2.5;
  const MAX_FIT = 1.15;
  const STEP = 1.25;

  function clamp(value, low, high) { return Math.max(low, Math.min(high, value)); }

  parts.view = function (g) {
    const graph = g.graph;
    const view = g.view;

    // Moves and scales the scene, and the blueprint behind it with it (graph.css).
    function apply() {
      g.scene.style.transform = "translate(" + view.x + "px, " + view.y + "px) scale(" + view.k + ")";
      graph.style.setProperty("--grid-x", view.x + "px");
      graph.style.setProperty("--grid-y", view.y + "px");
      graph.style.setProperty("--grid-k", view.k);
    }

    // What the graph covers: its cards, the bends of its links and the ends of its bands.
    function extent() {
      const spots = g.nodes.map(function (node) { return g.centre[node.id]; });
      g.edges.forEach(function (edge) { g.points(edge).forEach(function (spot) { spots.push(spot); }); });
      if (g.hasBands()) {
        const span = g.bandSpan();
        spots.push({x: span.left + g.half.w, y: spots[0].y}, {x: span.right - g.half.w, y: spots[0].y});
      }
      const xs = spots.map(function (spot) { return spot.x; });
      const ys = spots.map(function (spot) { return spot.y; });
      const left = Math.min.apply(null, xs) - g.half.w;
      const top = Math.min.apply(null, ys) - g.half.h;
      return {
        left: left, top: top,
        width: Math.max.apply(null, xs) + g.half.w - left, height: Math.max.apply(null, ys) + g.half.h - top,
      };
    }

    // Shows the whole graph, centred in the frame; from here a resize fits it again.
    function fit() {
      const box = extent();
      const room = {w: graph.clientWidth - 2 * MARGIN, h: graph.clientHeight - 2 * MARGIN};
      g.touched = false;
      view.k = clamp(Math.min(room.w / box.width, room.h / box.height), MIN_ZOOM, MAX_FIT);
      view.x = (graph.clientWidth - box.width * view.k) / 2 - box.left * view.k;
      view.y = (graph.clientHeight - box.height * view.k) / 2 - box.top * view.k;
      apply();
    }

    // Zooms by `factor` keeping the scene point under (x, y), in frame pixels, where it is.
    function zoomAt(x, y, factor) {
      const next = clamp(view.k * factor, MIN_ZOOM, MAX_ZOOM);
      view.x = x - (x - view.x) * next / view.k;
      view.y = y - (y - view.y) * next / view.k;
      view.k = next;
      g.touched = true;
      apply();
    }

    // Zooms one step in (`direction` 1) or out (-1) around the middle of the frame.
    function zoom(direction) {
      zoomAt(graph.clientWidth / 2, graph.clientHeight / 2, direction > 0 ? STEP : 1 / STEP);
    }

    graph.addEventListener("wheel", function (event) {
      if (!g.live) return;
      event.preventDefault();
      const rect = graph.getBoundingClientRect();
      const lines = event.deltaMode === 1 ? 33 : 1;
      zoomAt(
        event.clientX - rect.left - graph.clientLeft,
        event.clientY - rect.top - graph.clientTop,
        Math.exp(-event.deltaY * lines * (event.ctrlKey ? 0.01 : 0.002))
      );
    }, {passive: false});

    graph.addEventListener("keydown", function (event) {
      if (!g.live || event.altKey || event.ctrlKey || event.metaKey) return;
      if (event.key === "+" || event.key === "=") zoom(1);
      else if (event.key === "-" || event.key === "_") zoom(-1);
      else if (event.key === "0") fit();
    });

    return {apply: apply, fit: fit, zoom: zoom};
  };
})(window.AethorGraph = window.AethorGraph || {});
