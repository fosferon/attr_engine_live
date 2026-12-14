defmodule AttrEngineLive.ResolveTest do
  use ExUnit.Case, async: true

  alias AttrEngineLive.Resolve

  defp meta(handle, type, opts \\ []) do
    %{
      handle: handle,
      type: type,
      data_config: Keyword.get(opts, :data_config, %{}),
      ui_config: Keyword.get(opts, :ui_config, %{}),
      sort: Keyword.get(opts, :sort, 0)
    }
  end

  describe "for_block/4" do
    test "resolves localized values, ui_config and widgets for each attribute, in order" do
      attrs_meta = [
        meta("title", :string,
          data_config: %{"localized" => true},
          ui_config: %{"tag" => "h2", "classes" => "big", "custom_style" => "color: red"}
        ),
        meta("body", :text),
        meta("hero", :asset)
      ]

      data = %{"title" => %{"en" => "Hello", "el" => "Γεια"}, "body" => "Text"}

      %{attrs: [title, body, hero]} =
        Resolve.for_block(attrs_meta, data, %{}, locale: "el", mode: :edit, block_id: "b1")

      assert title.value == "Γεια"
      assert {title.tag, title.classes, title.style} == {"h2", "big", "color: red"}
      assert title.widget == :text_input
      assert title.localized == true
      assert title.editable == true
      assert title.block_id == "b1"

      assert {body.value, body.tag, body.widget} == {"Text", "div", :textarea}
      assert {hero.value, hero.tag, hero.widget} == {nil, "figure", :asset_picker}
    end

    test "display mode is not editable" do
      %{attrs: [attr]} = Resolve.for_block([meta("t", :string)], %{"t" => "x"}, %{})
      assert attr.mode == :display
      refute attr.editable
    end

    test "the block container takes the set's ui_config, with defaults" do
      %{block: block} =
        Resolve.for_block([], %{}, %{"tag" => "article", "class" => "card"},
          block_id: "b7",
          block_type: "card"
        )

      assert block == %{
               tag: "article",
               class: "card",
               style: "",
               id: "b7",
               block_type: "card",
               block_id: "b7",
               mode: :display
             }

      assert %{block: %{tag: "section", class: "", id: nil}} = Resolve.for_block([], %{}, %{})
    end

    test "data that is not a map resolves every value to nil" do
      %{attrs: [attr]} = Resolve.for_block([meta("t", :string)], nil, %{})
      assert attr.value == nil
    end

    test "a type name with no widget of its own (kept as a string by AttrEngine) edits as text" do
      %{attrs: [attr]} = Resolve.for_block([meta("phone", "tel")], %{"phone" => "123"}, %{})
      assert {attr.type, attr.widget, attr.tag} == {"tel", :text_input, "span"}
    end
  end

  test "widgets follow the type" do
    widgets =
      for type <- [:string, :text, :number, :integer, :boolean, :select, :asset, :editorjs, :json],
          do: Resolve.for_attr(meta("f", type), nil).widget

    assert widgets ==
             [
               :text_input,
               :textarea,
               :number_input,
               :number_input,
               :toggle,
               :select,
               :asset_picker,
               :rich_text,
               :json_editor
             ]
  end

  test "for_attr/3 resolves one attribute from its value" do
    attr = Resolve.for_attr(meta("count", :integer, sort: 3), 5, :edit)
    assert {attr.value, attr.widget, attr.sort, attr.editable} == {5, :number_input, 3, true}
  end

  test "from_pg_context/3 reads the flat handle, _tag, _class and _style keys" do
    context = %{
      "title" => "Hello",
      "title_tag" => "h1",
      "title_class" => "big",
      "block_tag" => "header",
      "block_class" => "top"
    }

    %{block: block, attrs: [title, body]} =
      Resolve.from_pg_context(context, [meta("title", :string), meta("body", :editorjs)],
        mode: :edit,
        block_id: "b1"
      )

    assert {title.value, title.tag, title.classes, title.style} == {"Hello", "h1", "big", ""}
    assert {body.value, body.tag, body.widget} == {"", "div", :rich_text}
    assert {block.tag, block.class, block.id, block.mode} == {"header", "top", "b1", :edit}
  end
end
