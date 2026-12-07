# Workspace apps rendering

The Compose services of the workspace applications and the apps portal: its capability cards,
architecture graph, connection details and assets in `templates/`.

The page is `templates/index.html.erb`: its sections in order. Each section is a partial in
`templates/partials/` (`_hero`, `_sidebar`, `_graph`, `_flyout`...), rendered with
`render.call("name", key: value)`; a partial sees every local of the page plus the keywords it is given.
A new section is a new `_name.html.erb` and one `render.call` line; `render.collection("chip", caps, as: :cap)`
renders a partial per item. Partials hold markup only: what they ask of the page (which capabilities a
group lists, the partial of a card, the tag of a chip) is in `portal_helpers.rb`, as `helpers` and as
each capability (`cap.flyout_id`, `cap.chip`).

The styles are one sheet per component in `templates/styles/` (`tokens`, `hero`, `graph`, `sidebar`...),
linked in the order `Schema::Templates::STYLES` lists them. A new sheet goes in that list.

The scripts are one per component in `templates/scripts/`, listed in `Schema::Scripts`:
`HEAD` (`theme`, `sidebar`, `flyout`, `copy`, `footer`) load in the head, and `GRAPH` at the end
of the page. The graph is `scripts/architecture.js`, which holds its state (`g`) and loads last; each
part in `scripts/architecture/` (`links`, `view`, `pointer`, `toolbar`, `legend`) adds what it does to `g`.
A new script goes in one of those lists.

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

- **Goes here:** what the workspace apps add to the rendered stack.
- **Not here:** detecting or initializing an app (`workspace/apps/`).
