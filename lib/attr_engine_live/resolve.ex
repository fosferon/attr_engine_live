defmodule AttrEngineLive.Resolve do
  @moduledoc """
  Transforms AttrEngine cascade output into component-ready assigns.

  Takes the resolved `attrs_meta` from `AttrEngine.Cascade.resolve_attrs_meta/1`
  plus the ASD data and produces a list of maps ready to feed into
  `AttrEngineLive.Components` for rendering.

  This is the bridge between AttrEngine's data structures and LiveView's
  component model. It makes no database calls and holds no state.

  ## Usage

      attrs_meta = AttrEngine.Cascade.resolve_attrs_meta(attribute_set_id)
      attrs_meta = AttrEngine.Cascade.apply_asd_overrides(attrs_meta, asd_ui_config)

      resolved = AttrEngineLive.Resolve.for_block(
        attrs_meta,
        asd_data,
        set_ui_config,
        locale: "en",
        mode: :edit,
        block_id: "block-42"
      )

      # resolved => %{
      #   block: %{tag: "section", class: "hero w-full", style: "", id: "hero-42", ...},
      #   attrs: [
      #     %{handle: "title", type: :string, value: "Welcome", tag: "h2",
      #       classes: "text-3xl font-bold", style: "", editable: true,
      #       widget: :text_input, localized: true, ...},
      #     ...
      #   ]
      # }
  """

  alias AttrEngine.Locale

  @doc """
  Resolves a full block into component-ready assigns.

  Returns a map with `:block` (container assigns) and `:attrs` (list of
  per-attribute assigns), ready to pass into LiveView components.

  ## Options

  - `:locale` — target locale for value resolution (required for localized fields)
  - `:mode` — `:display` or `:edit` (default: `:display`)
  - `:block_id` — unique identifier for this block instance
  - `:block_type` — block type handle string
  """
  @spec for_block([map()], map(), map(), keyword()) :: map()
  def for_block(attrs_meta, data, set_ui_config, opts \\ []) do
    locale = Keyword.get(opts, :locale, "en")
    mode = Keyword.get(opts, :mode, :display)
    block_id = Keyword.get(opts, :block_id)
    block_type = Keyword.get(opts, :block_type)

    resolved_data = resolve_data(data, locale)

    attrs =
      attrs_meta
      |> Enum.map(&resolve_attr(&1, resolved_data, mode, block_id))

    block = resolve_block_container(set_ui_config, block_id, block_type, mode)

    %{block: block, attrs: attrs}
  end

  @doc """
  Resolves from a PG function flat context map.

  When your app uses a PG function like `resolve_block_context` that returns
  a flat JSONB map with `{handle}`, `{handle}_tag`, `{handle}_class`, etc.,
  this reconstructs the structured attrs list that components need.

  Requires the `attrs_meta` list (from `AttrEngine.Cascade.resolve_attrs_meta/1`)
  to know the attribute types and handles. The PG-resolved values override the
  Elixir-resolved ones.

  ## Usage

      pg_context = your_repo.query("SELECT resolve_block_context($1,$2,$3,$4)", [...])
      attrs_meta = AttrEngine.Cascade.resolve_attrs_meta(attribute_set_id)

      resolved = AttrEngineLive.Resolve.from_pg_context(pg_context, attrs_meta,
        mode: :edit, block_id: "block-42"
      )
  """
  @spec from_pg_context(map(), [map()], keyword()) :: map()
  def from_pg_context(pg_context, attrs_meta, opts \\ []) do
    mode = Keyword.get(opts, :mode, :display)
    block_id = Keyword.get(opts, :block_id)
    block_type = Keyword.get(opts, :block_type)

    attrs =
      attrs_meta
      |> Enum.map(fn %{handle: handle} = meta ->
        %{
          handle: handle,
          type: meta.type,
          value: Map.get(pg_context, handle, ""),
          tag: Map.get(pg_context, "#{handle}_tag", default_tag(meta.type)),
          classes: Map.get(pg_context, "#{handle}_class", ""),
          style: Map.get(pg_context, "#{handle}_style", ""),
          mode: mode,
          editable: mode == :edit,
          widget: widget_for_type(meta.type, meta.data_config),
          localized: Map.get(meta.data_config, "localized", false),
          role: Map.get(meta.data_config, "role"),
          options: Map.get(meta.data_config, "options"),
          block_id: block_id,
          sort: Map.get(meta, :sort, 0),
          data_config: meta.data_config,
          ui_config: meta.ui_config
        }
      end)

    block = %{
      tag: Map.get(pg_context, "block_tag", "section"),
      class: Map.get(pg_context, "block_class", ""),
      style: Map.get(pg_context, "block_style", ""),
      id: Map.get(pg_context, "block_id", block_id),
      block_type: block_type,
      block_id: block_id,
      mode: mode
    }

    %{block: block, attrs: attrs}
  end

  @doc """
  Resolves a single attribute into component-ready assigns.

  Useful when you need to re-resolve a single attribute after an edit,
  without recomputing the entire block.
  """
  @spec for_attr(map(), any(), atom()) :: map()
  def for_attr(attr_meta, value, mode \\ :display) do
    resolve_attr(attr_meta, %{attr_meta.handle => value}, mode, nil)
  end

  # --- Private ---

  defp resolve_attr(%{handle: handle, type: type, ui_config: ui, data_config: dc} = meta, data, mode, block_id) do
    value = Map.get(data, handle)

    %{
      handle: handle,
      type: type,
      value: value,
      tag: Map.get(ui, "tag", default_tag(type)),
      classes: Map.get(ui, "classes", ""),
      style: Map.get(ui, "custom_style", ""),
      mode: mode,
      editable: mode == :edit,
      widget: widget_for_type(type, dc),
      localized: Map.get(dc, "localized", false),
      role: Map.get(dc, "role"),
      options: Map.get(dc, "options"),
      block_id: block_id,
      sort: Map.get(meta, :sort, 0),
      data_config: dc,
      ui_config: ui
    }
  end

  defp resolve_block_container(set_ui_config, block_id, block_type, mode) do
    %{
      tag: Map.get(set_ui_config, "tag", "section"),
      class: Map.get(set_ui_config, "class", ""),
      style: Map.get(set_ui_config, "style", ""),
      id: Map.get(set_ui_config, "id", block_id),
      block_type: block_type,
      block_id: block_id,
      mode: mode
    }
  end

  defp resolve_data(data, locale) when is_map(data) do
    Locale.resolve_deep_heuristic(data, locale)
  end

  defp resolve_data(_, _), do: %{}

  defp default_tag(:text), do: "div"
  defp default_tag(:editorjs), do: "div"
  defp default_tag(:asset), do: "figure"
  defp default_tag(_), do: "span"

  defp widget_for_type(:string, _), do: :text_input
  defp widget_for_type(:text, _), do: :textarea
  defp widget_for_type(:number, _), do: :number_input
  defp widget_for_type(:integer, _), do: :number_input
  defp widget_for_type(:boolean, _), do: :toggle
  defp widget_for_type(:select, _), do: :select
  defp widget_for_type(:asset, _), do: :asset_picker
  defp widget_for_type(:editorjs, _), do: :rich_text
  defp widget_for_type(:json, _), do: :json_editor
  defp widget_for_type(_, _), do: :text_input
end
