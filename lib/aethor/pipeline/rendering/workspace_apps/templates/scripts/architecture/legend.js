// Architecture graph, legend: resting the pointer on an entry of the legend lights what it stands for
// in the graph and dims the rest, as hovering a card does. See architecture.js for the graph `g`.
//
// Each entry says what it stands for in its markup (_legend.html.erb):
//   data-legend-cards  a selector the cards it stands for match (a role, a symbol they hold)
//   data-legend-links  the kind of link it stands for; the cards those links join are lit with them
(function (parts) {
  parts.legend = function (g) {
    // The ids of the cards that match `selector`.
    function cardsMatching(selector) {
      return Object.keys(g.cards).filter(function (id) { return g.cards[id].matches(selector); });
    }

    function lightEntry(entry) {
      const selector = entry.dataset.legendCards;
      const kind = entry.dataset.legendLinks;
      if (selector) {
        g.light(cardsMatching(selector), function () { return false; });
        return;
      }
      const near = [];
      g.edges.forEach(function (edge) { if (edge.kind === kind) near.push(edge.source, edge.target); });
      g.light(near, function (edge) { return edge.kind === kind; });
    }

    g.graph.querySelectorAll("[data-legend-cards], [data-legend-links]").forEach(function (entry) {
      entry.addEventListener("pointerenter", function () { if (g.live) lightEntry(entry); });
      entry.addEventListener("pointerleave", function () { if (g.live) g.blur(); });
    });

    return {};
  };
})(window.AethorGraph = window.AethorGraph || {});
