// Architecture graph, links: draws the links between the cards as SVG, and the bands behind the rows of
// the presets that have them. See architecture.js for the graph `g` they draw on.
(function (parts) {
  const SVG_NS = "http://www.w3.org/2000/svg";
  const TRIM = 3;               // gap between a link and the edge of a card
  const CORNER = 12;            // a link leaves a card no nearer its corner than this
  const BAND = {pad: 26, label: 150, end: 40};  // a band reaches past the cards: room for its name on the left
  const KINDS = ["traffic", "uses", "requires"];
  const SHADOW_REACH = 10000;   // how far from the origin of the scene the shadow of a link is drawn

  function el(name, attributes) {
    const node = document.createElementNS(SVG_NS, name);
    Object.keys(attributes || {}).forEach(function (key) { node.setAttribute(key, attributes[key]); });
    return node;
  }

  // A point as a path writes it.
  function at(spot) { return spot.x.toFixed(1) + " " + spot.y.toFixed(1); }

  // A text centred on (x, y).
  function label(attributes, content) {
    const text = el("text", Object.assign({}, attributes, {"dominant-baseline": "central"}));
    text.textContent = content;
    return text;
  }

  parts.links = function (g) {
    const straight = function () { return g.current.line === "straight"; };

    // A link follows its path from the layout until one of its cards is moved; then it goes straight.
    function points(edge) {
      const route = (g.current.routes || [])[edge.index];
      if (route && !g.moved[edge.source] && !g.moved[edge.target]) return route.map(g.vertex);
      return [g.centre[edge.source], g.centre[edge.target]];
    }

    // Where a link leaves the card centred on `middle` on its way to `toward`. With straight lines, a link
    // heading to a place above or below the card leaves it right over that place, so it runs plumb.
    function leave(middle, toward) {
      const half = g.half;
      const dx = toward.x - middle.x;
      const dy = toward.y - middle.y;
      if (straight() && dy && Math.abs(dx) < half.w - CORNER) {
        return {x: toward.x, y: middle.y + Math.sign(dy) * (half.h + TRIM)};
      }
      const along = Math.min(
        dx ? (half.w + TRIM) / Math.abs(dx) : Infinity,
        dy ? (half.h + TRIM) / Math.abs(dy) : Infinity
      );
      return {x: middle.x + dx * along, y: middle.y + dy * along};
    }

    // A stretch from `from` to `to`: a curve leaving and arriving upright between rows and level along a
    // row, or a straight line when the preset draws straight lines.
    function curve(from, to) {
      if (straight()) return " L" + at(to);
      const dy = to.y - from.y;
      const dx = to.x - from.x;
      const upright = Math.abs(dy) >= Math.abs(dx) / 4;
      const first = upright ? {x: from.x, y: from.y + dy / 2} : {x: from.x + dx / 2, y: from.y};
      const second = upright ? {x: to.x, y: to.y - dy / 2} : {x: to.x - dx / 2, y: to.y};
      return " C" + at(first) + " " + at(second) + " " + at(to);
    }

    // The shadow a link casts on the blueprint (links.css gives its colour). Its region is set in the
    // units of the scene and reaches far: one sized to the link would be empty for a level or plumb
    // link, whose box has no height or no width, and the link would vanish.
    function shadow() {
      const filter = el("filter", {
        id: "edge-shadow", class: "edge-shadow", filterUnits: "userSpaceOnUse",
        x: -SHADOW_REACH, y: -SHADOW_REACH, width: 2 * SHADOW_REACH, height: 2 * SHADOW_REACH,
      });
      filter.appendChild(el("feDropShadow", {dx: 0, dy: 6, stdDeviation: 3}));
      return filter;
    }

    // The arrow heads, one per kind of link, and the shadow of the links.
    function defs() {
      const group = el("defs");
      group.appendChild(shadow());
      KINDS.forEach(function (kind) {
        const marker = el("marker", {
          id: "arrow-" + kind, viewBox: "0 0 10 10", refX: 9, refY: 5,
          markerWidth: 9, markerHeight: 9, markerUnits: "userSpaceOnUse", orient: "auto",
        });
        marker.appendChild(el("path", {d: "M0 1 L10 5 L0 9 z", class: "arrow arrow-" + kind}));
        group.appendChild(marker);
      });
      return group;
    }

    function hasBands() { return Boolean(g.current.bands && g.current.bands.length); }

    // Where the bands of the preset reach: past its cards, with room on the left for their names.
    function bandSpan() {
      const xs = g.nodes.map(function (node) { return g.centre[node.id].x; });
      return {
        left: Math.min.apply(null, xs) - g.half.w - BAND.label,
        right: Math.max.apply(null, xs) + g.half.w + BAND.end,
      };
    }

    // A band behind each row the preset names (the lanes), with its name on the left.
    function bands() {
      if (!hasBands()) return;
      const span = bandSpan();
      const height = 2 * (g.half.h + BAND.pad);
      g.current.bands.forEach(function (band) {
        const y = band.row * g.unit.y;
        const role = band.role || "";
        g.svg.appendChild(el("rect", {
          class: "band", "data-role": role,
          x: span.left, y: y - g.half.h - BAND.pad, width: span.right - span.left, height: height, rx: 16,
        }));
        g.svg.appendChild(label({class: "band-label", "data-role": role, x: span.left + 22, y: y}, band.label));
      });
    }

    // A link: its path, from the edge of one card to the edge of the other, and its name.
    function link(edge, index) {
      const path = points(edge);
      const last = path.length - 1;
      const line = [leave(path[0], path[1])].concat(path.slice(1, last), [leave(path[last], path[last - 1])]);
      let d = "M" + at(line[0]);
      for (let step = 1; step < line.length; step++) d += curve(line[step - 1], line[step]);
      const group = el("g", {class: "edge edge-" + edge.kind, "data-edge": index});
      group.appendChild(el("path", {d: d, "marker-end": "url(#arrow-" + edge.kind + ")"}));
      // The name sits halfway along the last stretch, so links that meet at a card do not print over each other.
      const from = line[line.length - 2];
      const to = line[line.length - 1];
      group.appendChild(label({x: (from.x + to.x) / 2, y: (from.y + to.y) / 2, "text-anchor": "middle"}, edge.label));
      return group;
    }

    function draw() {
      g.svg.replaceChildren(defs());
      bands();
      g.edges.forEach(function (edge, index) { g.svg.appendChild(link(edge, index)); });
    }

    return {points: points, hasBands: hasBands, bandSpan: bandSpan, draw: draw};
  };
})(window.AethorGraph = window.AethorGraph || {});
