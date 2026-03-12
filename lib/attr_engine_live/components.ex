defmodule AttrEngineLive.Components do
  @moduledoc """
  LiveView function components for rendering attribute sets.

  Two primary components:

  - `block/1` — renders a full block (container + attributes)
  - `attr/1` — renders a single attribute in display or edit mode

  In display mode, elements render as plain HTML with `data-*` attributes
  for editor targeting. In edit mode, each attribute gains click-to-edit
  affordances and inline controls.

  ## Events emitted

  Edit-mode components emit these events to the parent LiveView:

  - `"ael-select"` — element clicked in display; params: `%{"block_id" => ..., "handle" => ...}`
  - `"ael-update-value"` — value changed; params: `%{"block_id" => ..., "handle" => ..., "value" => ...}`
  - `"ael-update-ui"` — ui_config changed; params: `%{"block_id" => ..., "handle" => ..., "key" => ..., "value" => ...}`

  The parent LiveView is responsible for persisting these changes.
  """

  use Phoenix.Component
  import Phoenix.HTML, only: [raw: 1]

  # ──────────────────────────────────────────────
  # Block component
  # ──────────────────────────────────────────────

  @doc """
  Renders a full block: container wrapper around a list of resolved attributes.

  ## Attrs

  - `resolved` (required) — the map returned by `AttrEngineLive.Resolve.for_block/4`
  - `selected` — handle of the currently selected attribute (highlights it)
  - `children` — inner content slot for child blocks
  """
  attr :resolved, :map, required: true
  attr :selected, :string, default: nil
  slot :children

  def block(assigns) do
    block = assigns.resolved.block
    attrs = assigns.resolved.attrs

    assigns =
      assigns
      |> assign(:block, block)
      |> assign(:attrs, attrs)

    ~H"""
    <.dynamic_tag
      tag_name={@block.tag}
      id={@block.id}
      class={block_classes(@block)}
      style={@block.style}
      data-block-id={@block.block_id}
      data-block-type={@block.block_type}
      data-ael-mode={@block.mode}
    >
      <.attr
        :for={a <- visible_attrs(@attrs)}
        resolved={a}
        selected={@selected == a.handle}
      />
      {render_slot(@children)}
    </.dynamic_tag>
    """
  end

  # ──────────────────────────────────────────────
  # Attribute component — dispatch on mode
  # ──────────────────────────────────────────────

  @doc """
  Renders a single resolved attribute.

  In display mode: semantic HTML element with data attributes.
  In edit mode: wrapped with click-to-select and inline edit affordance.
  """
  attr :resolved, :map, required: true
  attr :selected, :boolean, default: false

  def attr(%{resolved: %{role: "container"}} = assigns) do
    # Container role attributes contribute classes to the block wrapper,
    # they don't render as visible elements
    ~H""
  end

  def attr(%{resolved: %{role: "container_inner"}} = assigns) do
    ~H""
  end

  def attr(%{resolved: %{mode: :edit}} = assigns) do
    ~H"""
    <div
      class={["ael-attr-wrap group relative", @selected && "ael-selected"]}
      data-block-id={@resolved.block_id}
      data-handle={@resolved.handle}
      phx-click="ael-select"
      phx-value-block_id={@resolved.block_id}
      phx-value-handle={@resolved.handle}
    >
      <.attr_display resolved={@resolved} />
      <div
        :if={@selected}
        class="ael-edit-controls"
        phx-click-away="ael-deselect"
      >
        <.attr_edit resolved={@resolved} />
      </div>
    </div>
    """
  end

  def attr(assigns) do
    ~H"""
    <.attr_display resolved={@resolved} />
    """
  end

  # ──────────────────────────────────────────────
  # Display rendering — type dispatch
  # ──────────────────────────────────────────────

  attr :resolved, :map, required: true

  defp attr_display(%{resolved: %{value: nil}} = assigns), do: ~H""
  defp attr_display(%{resolved: %{value: ""}} = assigns), do: ~H""

  defp attr_display(%{resolved: %{type: type}} = assigns) when type in [:string, :select, :number, :integer] do
    ~H"""
    <.dynamic_tag
      tag_name={@resolved.tag}
      class={@resolved.classes}
      style={@resolved.style}
      data-handle={@resolved.handle}
    >
      {display_value(@resolved)}
    </.dynamic_tag>
    """
  end

  defp attr_display(%{resolved: %{type: :text}} = assigns) do
    ~H"""
    <.dynamic_tag
      tag_name={@resolved.tag}
      class={@resolved.classes}
      style={@resolved.style}
      data-handle={@resolved.handle}
    >
      {raw(@resolved.value)}
    </.dynamic_tag>
    """
  end

  defp attr_display(%{resolved: %{type: :boolean, value: true}} = assigns) do
    ~H"""
    <.dynamic_tag
      tag_name={@resolved.tag}
      class={@resolved.classes}
      style={@resolved.style}
      data-handle={@resolved.handle}
    />
    """
  end

  defp attr_display(%{resolved: %{type: :boolean}} = assigns), do: ~H""

  defp attr_display(%{resolved: %{type: :asset}} = assigns) do
    ~H"""
    <img
      :if={asset_url(@resolved.value)}
      src={asset_url(@resolved.value)}
      alt={asset_alt(@resolved.value)}
      class={@resolved.classes}
      style={@resolved.style}
      loading="lazy"
      data-handle={@resolved.handle}
    />
    """
  end

  defp attr_display(%{resolved: %{type: :editorjs}} = assigns) do
    ~H"""
    <.dynamic_tag
      tag_name={@resolved.tag}
      class={@resolved.classes}
      style={@resolved.style}
      data-handle={@resolved.handle}
    >
      {raw(render_rich_text(@resolved.value))}
    </.dynamic_tag>
    """
  end

  defp attr_display(assigns) do
    ~H"""
    <.dynamic_tag
      tag_name={@resolved.tag}
      class={@resolved.classes}
      style={@resolved.style}
      data-handle={@resolved.handle}
    >
      {display_value(@resolved)}
    </.dynamic_tag>
    """
  end

  # ──────────────────────────────────────────────
  # Edit controls — widget dispatch
  # ──────────────────────────────────────────────

  attr :resolved, :map, required: true

  defp attr_edit(%{resolved: %{widget: :text_input}} = assigns) do
    ~H"""
    <div class="ael-field">
      <label class="ael-label">{@resolved.handle}</label>
      <input
        type="text"
        value={@resolved.value || ""}
        phx-blur="ael-update-value"
        phx-value-block_id={@resolved.block_id}
        phx-value-handle={@resolved.handle}
        phx-keydown="ael-update-value"
        phx-key="Enter"
        class="ael-input"
      />
      <.ui_controls resolved={@resolved} />
    </div>
    """
  end

  defp attr_edit(%{resolved: %{widget: :textarea}} = assigns) do
    ~H"""
    <div class="ael-field">
      <label class="ael-label">{@resolved.handle}</label>
      <textarea
        phx-blur="ael-update-value"
        phx-value-block_id={@resolved.block_id}
        phx-value-handle={@resolved.handle}
        rows="4"
        class="ael-input ael-textarea"
      >{@resolved.value || ""}</textarea>
      <.ui_controls resolved={@resolved} />
    </div>
    """
  end

  defp attr_edit(%{resolved: %{widget: :number_input}} = assigns) do
    ~H"""
    <div class="ael-field">
      <label class="ael-label">{@resolved.handle}</label>
      <input
        type="number"
        value={@resolved.value}
        phx-blur="ael-update-value"
        phx-value-block_id={@resolved.block_id}
        phx-value-handle={@resolved.handle}
        class="ael-input"
      />
      <.ui_controls resolved={@resolved} />
    </div>
    """
  end

  defp attr_edit(%{resolved: %{widget: :toggle}} = assigns) do
    ~H"""
    <div class="ael-field ael-field-inline">
      <label class="ael-label">{@resolved.handle}</label>
      <button
        type="button"
        phx-click="ael-update-value"
        phx-value-block_id={@resolved.block_id}
        phx-value-handle={@resolved.handle}
        phx-value-value={to_string(!@resolved.value)}
        class={["ael-toggle", @resolved.value && "ael-toggle-on"]}
      >
        <span class="ael-toggle-knob" />
      </button>
    </div>
    """
  end

  defp attr_edit(%{resolved: %{widget: :select}} = assigns) do
    ~H"""
    <div class="ael-field">
      <label class="ael-label">{@resolved.handle}</label>
      <select
        phx-change="ael-update-value"
        phx-value-block_id={@resolved.block_id}
        phx-value-handle={@resolved.handle}
        class="ael-input"
      >
        <option :for={opt <- @resolved.options || []} value={opt} selected={opt == @resolved.value}>
          {opt}
        </option>
      </select>
      <.ui_controls resolved={@resolved} />
    </div>
    """
  end

  defp attr_edit(%{resolved: %{widget: :asset_picker}} = assigns) do
    ~H"""
    <div class="ael-field">
      <label class="ael-label">{@resolved.handle}</label>
      <div class="ael-asset-preview">
        <img :if={asset_url(@resolved.value)} src={asset_url(@resolved.value)} class="ael-asset-thumb" />
        <button
          type="button"
          phx-click="ael-pick-asset"
          phx-value-block_id={@resolved.block_id}
          phx-value-handle={@resolved.handle}
          class="ael-btn"
        >
          Choose...
        </button>
      </div>
    </div>
    """
  end

  defp attr_edit(%{resolved: %{widget: :rich_text}} = assigns) do
    ~H"""
    <div class="ael-field">
      <label class="ael-label">{@resolved.handle}</label>
      <div
        class="ael-richtext-slot"
        id={"ael-rt-#{@resolved.block_id}-#{@resolved.handle}"}
        data-block-id={@resolved.block_id}
        data-handle={@resolved.handle}
        phx-hook="AelRichText"
      >
        {raw(render_rich_text(@resolved.value))}
      </div>
    </div>
    """
  end

  defp attr_edit(assigns) do
    ~H"""
    <div class="ael-field">
      <label class="ael-label">{@resolved.handle}</label>
      <input
        type="text"
        value={to_string(@resolved.value || "")}
        phx-blur="ael-update-value"
        phx-value-block_id={@resolved.block_id}
        phx-value-handle={@resolved.handle}
        class="ael-input"
      />
    </div>
    """
  end

  # ──────────────────────────────────────────────
  # UI config controls (tag, classes, style)
  # ──────────────────────────────────────────────

  attr :resolved, :map, required: true

  defp ui_controls(assigns) do
    ~H"""
    <details class="ael-ui-controls">
      <summary class="ael-ui-toggle">Presentation</summary>
      <div class="ael-ui-fields">
        <div class="ael-ui-field">
          <label class="ael-ui-label">tag</label>
          <select
            phx-change="ael-update-ui"
            phx-value-block_id={@resolved.block_id}
            phx-value-handle={@resolved.handle}
            phx-value-key="tag"
            class="ael-ui-input"
          >
            <option :for={t <- tag_options(@resolved.type)} value={t} selected={t == @resolved.tag}>
              {t}
            </option>
          </select>
        </div>
        <div class="ael-ui-field">
          <label class="ael-ui-label">classes</label>
          <input
            type="text"
            value={@resolved.classes}
            phx-blur="ael-update-ui"
            phx-value-block_id={@resolved.block_id}
            phx-value-handle={@resolved.handle}
            phx-value-key="classes"
            class="ael-ui-input"
          />
        </div>
        <div class="ael-ui-field">
          <label class="ael-ui-label">style</label>
          <input
            type="text"
            value={@resolved.style}
            phx-blur="ael-update-ui"
            phx-value-block_id={@resolved.block_id}
            phx-value-handle={@resolved.handle}
            phx-value-key="custom_style"
            class="ael-ui-input"
          />
        </div>
      </div>
    </details>
    """
  end

  # ──────────────────────────────────────────────
  # Helpers
  # ──────────────────────────────────────────────

  defp visible_attrs(attrs) do
    Enum.reject(attrs, fn a -> a.role in ["container", "container_inner"] end)
  end

  defp block_classes(block) do
    Enum.join(Enum.reject([block.class, block.mode == :edit && "ael-editable"], &(!&1)), " ")
  end

  defp display_value(%{type: :number, value: v}) when is_number(v), do: to_string(v)
  defp display_value(%{type: :integer, value: v}) when is_integer(v), do: to_string(v)
  defp display_value(%{value: v}) when is_binary(v), do: v
  defp display_value(%{value: v}) when is_number(v), do: to_string(v)
  defp display_value(_), do: ""

  defp asset_url(%{"url" => url}), do: url
  defp asset_url(url) when is_binary(url), do: url
  defp asset_url(_), do: nil

  defp asset_alt(%{"alt" => alt}), do: alt
  defp asset_alt(_), do: ""

  defp render_rich_text(value) when is_map(value) do
    case Application.get_env(:attr_engine, :rich_text_renderer) do
      nil -> ""
      renderer ->
        case renderer.render(value) do
          {:ok, html} -> html
          _ -> ""
        end
    end
  end

  defp render_rich_text(_), do: ""

  defp tag_options(:string), do: ~w(span p h1 h2 h3 h4 h5 h6 div label)
  defp tag_options(:text), do: ~w(div p section article)
  defp tag_options(:editorjs), do: ~w(div section article)
  defp tag_options(_), do: ~w(span div p)
end
