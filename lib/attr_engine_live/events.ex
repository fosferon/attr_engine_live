defmodule AttrEngineLive.Events do
  @moduledoc """
  Event handling helpers for AttrEngineLive components.

  Components emit standardised events (`ael-select`, `ael-update-value`,
  `ael-update-ui`, etc.). This module provides functions that parse those
  events and return structured change descriptors. Your LiveView calls these
  from `handle_event/3` and decides how to persist the changes.

  ## Usage in your LiveView

      def handle_event("ael-update-value", params, socket) do
        case AttrEngineLive.Events.parse_value_update(params) do
          {:ok, change} ->
            # change = %{block_id: "block-42", handle: "title", value: "New title"}
            socket = apply_and_persist(socket, change)
            {:noreply, socket}

          :error ->
            {:noreply, socket}
        end
      end

  This module never touches the database. That's your app's job.
  """

  @doc """
  Parses an `ael-select` event.

  Returns `{:ok, %{block_id: String.t(), handle: String.t()}}` or `:error`.
  """
  def parse_select(%{"block_id" => block_id, "handle" => handle})
      when is_binary(block_id) and is_binary(handle) do
    {:ok, %{block_id: block_id, handle: handle}}
  end

  def parse_select(_), do: :error

  @doc """
  Parses an `ael-update-value` event.

  The value comes from the input element. For selects and toggles the value
  is in `params["value"]`. For text inputs it's in `params["value"]` (set by
  phx-blur/phx-keydown via the input's value attribute on the client side).

  Returns `{:ok, %{block_id: ..., handle: ..., value: ...}}` or `:error`.
  """
  def parse_value_update(%{"block_id" => block_id, "handle" => handle, "value" => value})
      when is_binary(block_id) and is_binary(handle) do
    {:ok, %{block_id: block_id, handle: handle, value: value}}
  end

  def parse_value_update(%{"block_id" => block_id, "handle" => handle} = params)
      when is_binary(block_id) and is_binary(handle) do
    # For phx-blur on inputs, LV sends the input value differently
    {:ok, %{block_id: block_id, handle: handle, value: Map.get(params, "value")}}
  end

  def parse_value_update(_), do: :error

  @doc """
  Parses an `ael-update-ui` event.

  Returns `{:ok, %{block_id: ..., handle: ..., key: ..., value: ...}}` or `:error`.

  The `key` is the ui_config key being changed (e.g. "tag", "classes", "custom_style").
  """
  def parse_ui_update(%{"block_id" => block_id, "handle" => handle, "key" => key, "value" => value})
      when is_binary(block_id) and is_binary(handle) and is_binary(key) do
    {:ok, %{block_id: block_id, handle: handle, key: key, value: value}}
  end

  def parse_ui_update(_), do: :error

  @doc """
  Parses an `ael-pick-asset` event.

  Returns `{:ok, %{block_id: ..., handle: ...}}` or `:error`.
  The host app is responsible for showing an asset picker and then calling
  `ael-update-value` with the selected asset.
  """
  def parse_asset_pick(%{"block_id" => block_id, "handle" => handle})
      when is_binary(block_id) and is_binary(handle) do
    {:ok, %{block_id: block_id, handle: handle}}
  end

  def parse_asset_pick(_), do: :error

  @doc """
  Applies a value change to an ASD data map.

  Given the current `data` map, a `handle`, a `value`, and whether the field
  is localized, returns the updated data map.

  For localized fields, nests the value under the locale key.
  For non-localized fields, sets the value directly.
  """
  @spec apply_value_change(map(), String.t(), any(), keyword()) :: map()
  def apply_value_change(data, handle, value, opts \\ []) do
    localized = Keyword.get(opts, :localized, false)
    locale = Keyword.get(opts, :locale, "en")

    if localized do
      current = Map.get(data, handle, %{})
      locale_map = if is_map(current), do: current, else: %{}
      Map.put(data, handle, Map.put(locale_map, locale, value))
    else
      Map.put(data, handle, value)
    end
  end

  @doc """
  Applies a ui_config change to an ASD ui_config map.

  The ASD ui_config is keyed by attribute handle:

      %{"title" => %{"classes" => "text-center", "append" => true}}

  This merges the new key/value into the handle's override map.
  """
  @spec apply_ui_change(map(), String.t(), String.t(), any()) :: map()
  def apply_ui_change(asd_ui_config, handle, key, value) do
    current = Map.get(asd_ui_config, handle, %{})
    updated = Map.put(current, key, value)
    Map.put(asd_ui_config, handle, updated)
  end
end
