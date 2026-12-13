# AttrEngineLive

Phoenix LiveView components for [AttrEngine](https://github.com/fosferon/attr_engine)
attribute sets: render a resolved attribute set in display mode, or in edit mode
with inline controls chosen from each field's `data_config.type`.

```
AttrEngine          cascade, locale, render (no Phoenix dependency)
    ↓
AttrEngineLive      LiveView components (this library)
    ↓
Your application    pages, routing, persistence
```

AttrEngineLive makes no database calls and holds no state. It turns AttrEngine's
resolved metadata into component assigns, renders them, and emits standard
events; your LiveView decides what to persist.

## Installation

```elixir
def deps do
  [
    {:attr_engine_live, github: "fosferon/attr_engine_live"}
  ]
end
```

## Usage

Resolve a block from AttrEngine's cascade output:

```elixir
attrs_meta =
  attribute_set_id
  |> AttrEngine.Cascade.resolve_attrs_meta()
  |> AttrEngine.Cascade.apply_asd_overrides(asd_ui_config)

resolved =
  AttrEngineLive.Resolve.for_block(attrs_meta, asd_data, set_ui_config,
    locale: "en",
    mode: :edit,
    block_id: "block-42"
  )
```

Render it:

```heex
<AttrEngineLive.Components.block resolved={@resolved} selected={@selected} />
```

Handle the events edit mode emits (`"ael-select"`, `"ael-update-value"`,
`"ael-update-ui"`):

```elixir
def handle_event("ael-update-value", params, socket) do
  case AttrEngineLive.Events.parse_value_update(params) do
    {:ok, %{block_id: _, handle: _, value: _} = change} ->
      {:noreply, apply_and_persist(socket, change)}

    :error ->
      {:noreply, socket}
  end
end
```

`AttrEngineLive.Events.apply_value_change/4` and `apply_ui_change/4` apply a
parsed change to the block's data or per-instance `ui_config`.

## Modules

- `AttrEngineLive.Resolve` — AttrEngine cascade output → component-ready assigns
- `AttrEngineLive.Components` — `block/1` and `attr/1` function components
- `AttrEngineLive.Events` — parse emitted events into change descriptors

## License

MIT. See [LICENSE](LICENSE).
