// Architecture graph, pointer: hovering a card lights what it links to, dragging a card moves it and
// dragging the background pans the scene. See architecture.js for the graph `g`.
(function (parts) {
  const DRAG_THRESHOLD = 5;

  parts.pointer = function (g) {
    const graph = g.graph;

    // Lights the cards whose ids are in `near` and the links `lit` accepts, and dims the rest.
    function light(near, lit) {
      graph.classList.add("has-focus");
      Object.keys(g.cards).forEach(function (name) {
        g.cards[name].classList.toggle("is-near", near.indexOf(name) >= 0);
      });
      g.svg.querySelectorAll(".edge").forEach(function (group) {
        group.classList.toggle("is-near", lit(g.edges[Number(group.dataset.edge)]));
      });
    }

    // Hovering or focusing a card lights its links and neighbours.
    function focusOn(id) {
      const near = [id];
      g.edges.forEach(function (edge) {
        if (edge.source === id) near.push(edge.target);
        if (edge.target === id) near.push(edge.source);
      });
      light(near, function (edge) { return edge.source === id || edge.target === id; });
    }

    function blur() {
      graph.classList.remove("has-focus");
    }

    // Follows the pointer from `event` until it is released; `onMove` gets the distance moved once it
    // passes the drag threshold, and the click that ends a real drag is not let through.
    function follow(event, onMove, onEnd) {
      const origin = {x: event.clientX, y: event.clientY};
      let dragged = false;

      function move(next) {
        const dx = next.clientX - origin.x;
        const dy = next.clientY - origin.y;
        if (!dragged && Math.hypot(dx, dy) < DRAG_THRESHOLD) return;
        dragged = true;
        g.touched = true;
        onMove(dx, dy);
      }

      function release() {
        document.removeEventListener("pointermove", move);
        document.removeEventListener("pointerup", release);
        document.removeEventListener("pointercancel", release);
        if (dragged) g.swallow = true;
        onEnd();
      }

      document.addEventListener("pointermove", move);
      document.addEventListener("pointerup", release);
      document.addEventListener("pointercancel", release);
    }

    // A card goes where the pointer takes it, free of the layout; its links follow as straight lines.
    function dragCard(id, event) {
      const card = g.cards[id];
      const origin = {x: g.centre[id].x, y: g.centre[id].y};
      follow(event, function (dx, dy) {
        card.classList.add("is-dragging");
        g.moved[id] = true;
        g.centre[id] = {x: origin.x + dx / g.view.k, y: origin.y + dy / g.view.k};
        g.position();
        g.draw();
        focusOn(id);
      }, function () { card.classList.remove("is-dragging"); });
    }

    function panScene(event) {
      const origin = {x: g.view.x, y: g.view.y};
      follow(event, function (dx, dy) {
        graph.classList.add("is-panning");
        g.view.x = origin.x + dx;
        g.view.y = origin.y + dy;
        g.apply();
      }, function () { graph.classList.remove("is-panning"); });
    }

    graph.addEventListener("pointerdown", function (event) {
      g.swallow = false;
      if (!g.live || event.button !== 0 || event.target.closest(".zoom, .legend")) return;
      const card = event.target.closest("[data-node]");
      if (card && event.pointerType !== "touch") dragCard(card.dataset.node, event);
      else panScene(event);
    });

    graph.addEventListener("click", function (event) {
      if (!g.swallow) return;
      g.swallow = false;
      event.preventDefault();
      event.stopPropagation();
    }, true);

    graph.addEventListener("dragstart", function (event) { event.preventDefault(); });

    graph.addEventListener("dblclick", function (event) {
      if (g.live && !event.target.closest("[data-node], .zoom")) g.fit();
    });

    g.nodes.forEach(function (node) {
      const card = g.cards[node.id];
      const lit = function () { if (g.live) focusOn(node.id); };
      const unlit = function () { if (g.live) blur(); };
      card.addEventListener("pointerenter", lit);
      card.addEventListener("pointerleave", unlit);
      card.addEventListener("focusin", lit);
      card.addEventListener("focusout", unlit);
    });

    return {light: light, blur: blur};
  };
})(window.AethorGraph = window.AethorGraph || {});
