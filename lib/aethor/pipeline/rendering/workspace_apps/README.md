# Workspace apps rendering

The Compose services of the workspace applications and the apps portal: its capability cards,
architecture graph and connection details, in `templates/`.

The page is `templates/index.html.erb`: its sections in order. Each section is a partial in
`templates/partials/` (`_topbar`, `_sidebar`, `_graph`, `_flyout`...), rendered with
`render.call("name", key: value)`; a partial sees every local of the page plus the keywords it is given.
A new section is a new `_name.html.erb` and one `render.call` line; `render.collection("chip", nodes, as: :node)`
renders a partial per item. Partials hold markup only: what they ask of the page (which nodes a
group lists, the partial of a card, the icon of a node) is in `portal_helpers.rb`, as `helpers` and as
each node, a microservice or a capability (`node.flyout_id`, `node.line`, `node.connection`). Every node has a chip
in the sidebar and a flyout; a chip opens its flyout through its name, and its buttons sit beside it.

The styles, the scripts and the files of the identity (palette, fonts, logo) come from `aethor-design-system`
(`AethorDesign::Components`, contract in its `docs/components.md`); aethor keeps no copy. `Schema::Templates`,
`Schema::Scripts` and `Schema::Portal::PORTAL_ASSETS` list what the page links and what the render copies, at the
paths they have in the layer (`css/`, `components/`, `fonts/`, `logo/`). A new style or script is added to the layer.

The graph is laid out here, when the portal is rendered, once per layout preset of `portal_layouts`;
the page gets them all, starts with the first and lists them in the layout menu. The scripts know no
preset by name: they draw the current one with the style the preset declares, switch between them,
let the reader move the cards and put them back when asked.

A preset joins a placement (where the cards go) and a routing (how the links run between them), so
any placement goes with any routing:

| Preset | Placement | Routing | Lines |
|---|---|---|---|
| `layered` | `portal_layered`: rows, links running down | `PortalRoutes::Placed` | curved |
| `lanes` | `portal_lanes`: a band per role (edge, services, data, observability) | `PortalRoutes::Placed` | curved |
| `orthogonal` | `portal_layered` | `PortalRoutes::Orthogonal`: square links, one bar per card they meet at | straight |

`portal_layered` uses `portal_layering` (the row of each card, and a point on each row a long link
crosses), `portal_ordering` (each row with as few crossings as it can) and `portal_positioning` (each
card near what it links to). `portal_lanes` takes the lane of each card from the capability it
provides and keeps the order of `portal_layered` inside each lane.

The role of each card (its lane, `PortalLanes.role`) also colours it in every preset, with a stripe on
its left in the colour `tokens.css` gives the role, and the legend of the graph (`_legend`) lists the
roles shown, the kinds of link and the symbols of the cards.

A new preset is a placement or a routing (or neither, to join two that exist), an entry in
`PortalLayouts::PRESETS` with its style, a label under `layouts.<name>` in the locale and an icon
partial `_layout_icon_<name>.html.erb`; `portal_layouts_spec.rb` checks each preset against that.

## The model

`AppsPortal.model(product_root:)` returns what the portal says and lists (`PortalModel::Model`), with no markup
and no file written, or nil when the workspace has no apps. The static page is rendered from the same model
(`Page.html(model)`), so another page can show the same things with its own markup. The model has a
`schema_version` (`PortalModel::SCHEMA_VERSION`), bumped when its shape changes. Every string in it is
HTML-escaped and ready to insert, the logo of a capability is inline SVG, and the graph is parsed JSON (nodes,
edges and the layouts of every preset). It names no asset, CSS class or DOM structure.

- **Goes here:** what the workspace apps add to the rendered stack.
- **Not here:** detecting or initializing an app (`workspace/apps/`).
