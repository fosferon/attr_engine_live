defmodule AttrEngineLive.ComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias AttrEngineLive.{Components, Resolve}

  defp resolved(mode) do
    Resolve.for_block(
      [%{handle: "title", type: :string, data_config: %{}, ui_config: %{"tag" => "h2"}}],
      %{"title" => "Welcome"},
      %{"tag" => "section", "class" => "hero"},
      mode: mode,
      block_id: "b1"
    )
  end

  test "a block renders its container and the attribute value in display mode" do
    assigns = %{resolved: resolved(:display)}

    html =
      rendered_to_string(~H"""
      <Components.block resolved={@resolved} />
      """)

    assert html =~ ~s(class="hero")
    assert html =~ "Welcome"
    assert html =~ "<h2"
  end

  test "in edit mode an attribute is selectable, and shows its input once selected" do
    [attr] = resolved(:edit).attrs
    assigns = %{attr: attr}

    unselected =
      rendered_to_string(~H"""
      <Components.attr resolved={@attr} />
      """)

    assert unselected =~ ~s(phx-click="ael-select")
    refute unselected =~ "<input"

    selected =
      rendered_to_string(~H"""
      <Components.attr resolved={@attr} selected={true} />
      """)

    assert selected =~ "ael-selected"
    assert selected =~ "<input"
    assert selected =~ ~s(value="Welcome")
  end
end
