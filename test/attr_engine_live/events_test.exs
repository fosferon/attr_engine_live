defmodule AttrEngineLive.EventsTest do
  use ExUnit.Case, async: true

  alias AttrEngineLive.Events

  describe "parsers" do
    test "parse_select takes a block id and a handle" do
      assert Events.parse_select(%{"block_id" => "b1", "handle" => "title"}) ==
               {:ok, %{block_id: "b1", handle: "title"}}

      assert Events.parse_select(%{"block_id" => "b1"}) == :error
      assert Events.parse_select(%{"block_id" => 1, "handle" => "title"}) == :error
    end

    test "parse_value_update keeps the value, and a missing value becomes nil" do
      assert Events.parse_value_update(%{"block_id" => "b1", "handle" => "t", "value" => "x"}) ==
               {:ok, %{block_id: "b1", handle: "t", value: "x"}}

      assert Events.parse_value_update(%{"block_id" => "b1", "handle" => "t"}) ==
               {:ok, %{block_id: "b1", handle: "t", value: nil}}

      assert Events.parse_value_update(%{"handle" => "t", "value" => "x"}) == :error
    end

    test "parse_ui_update needs a string key" do
      params = %{"block_id" => "b1", "handle" => "t", "key" => "classes", "value" => "a b"}

      assert Events.parse_ui_update(params) ==
               {:ok, %{block_id: "b1", handle: "t", key: "classes", value: "a b"}}

      assert Events.parse_ui_update(%{params | "key" => :classes}) == :error
    end

    test "parse_asset_pick takes a block id and a handle" do
      assert Events.parse_asset_pick(%{"block_id" => "b1", "handle" => "img"}) ==
               {:ok, %{block_id: "b1", handle: "img"}}

      assert Events.parse_asset_pick(%{}) == :error
    end
  end

  describe "apply_value_change/4" do
    test "sets a plain field directly" do
      assert Events.apply_value_change(%{"a" => 1}, "title", "Hi") == %{"a" => 1, "title" => "Hi"}
    end

    test "nests a localized field under the locale and keeps the other locales" do
      data = %{"title" => %{"en" => "Hello", "el" => "Γεια"}}

      assert Events.apply_value_change(data, "title", "Hi", localized: true, locale: "en") ==
               %{"title" => %{"en" => "Hi", "el" => "Γεια"}}
    end

    test "a localized field that held a plain value becomes a locale map" do
      assert Events.apply_value_change(%{"title" => "old"}, "title", "Γεια",
               localized: true,
               locale: "el"
             ) == %{"title" => %{"el" => "Γεια"}}
    end
  end

  test "apply_ui_change/4 merges one key into the handle's override map" do
    config = %{"title" => %{"tag" => "h2"}}

    assert Events.apply_ui_change(config, "title", "classes", "big") ==
             %{"title" => %{"tag" => "h2", "classes" => "big"}}

    assert Events.apply_ui_change(%{}, "body", "tag", "p") == %{"body" => %{"tag" => "p"}}
  end
end
