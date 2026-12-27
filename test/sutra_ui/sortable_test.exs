defmodule SutraUI.SortableTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest
  import SutraUI.Sortable

  @pages [%{id: 7, title: "One"}, %{id: 9, title: "Two <b>"}]

  defp list(assigns) do
    assigns = Map.merge(%{items: @pages, item_id: nil, item_label: nil, disabled: false}, assigns)

    ~H"""
    <.sortable
      :let={page}
      id="pages"
      items={@items}
      item_id={@item_id}
      item_label={@item_label}
      disabled={@disabled}
      on_move="move"
      class="flex"
      item_class="w-40"
      aria-label="Pages"
    >
      {page.title}
    </.sortable>
    """
    |> rendered_to_string()
    |> LazyHTML.from_fragment()
  end

  defp values(html, selector, name),
    do: html |> LazyHTML.query(selector) |> LazyHTML.attribute(name)

  test "each item has its id, its handle and what is in it" do
    html = list(%{})

    assert values(html, "#pages", "data-order") == [~s(["7","9"])]
    assert values(html, "#pages", "data-on-move") == ["move"]
    assert values(html, "#pages", "aria-label") == ["Pages"]
    assert values(html, ".sortable-item", "id") == ["pages-7", "pages-9"]
    assert values(html, ".sortable-item", "data-id") == ["7", "9"]

    assert values(html, ".sortable.flex > .sortable-item.w-40 > button[data-handle]", "type")
           |> length() == 2

    assert html |> LazyHTML.query("#pages-7 .sortable-body") |> LazyHTML.text() =~ "One"
  end

  test "the handle says what it moves" do
    assert values(list(%{}), "[data-handle]", "aria-label") |> hd() == "Move with the arrow keys"

    assert values(list(%{item_label: & &1.title}), "[data-handle]", "aria-label") ==
             ["Move One with the arrow keys", "Move Two <b> with the arrow keys"]
  end

  test "another id, and no handles when it is only shown" do
    html = list(%{item_id: & &1.title, disabled: true})
    assert values(html, ".sortable-item", "data-id") == ["One", "Two <b>"]
    assert values(html, "[data-handle]", "type") == []
  end

  test "an empty list" do
    assert values(list(%{items: []}), "#pages", "data-order") == ["[]"]
  end

  test "a stream keeps its own dom ids and has no order to compare" do
    stream = Phoenix.LiveView.LiveStream.new(:pages, make_ref() |> inspect(), @pages, [])
    html = list(%{items: stream})

    assert values(html, "#pages", "phx-update") == ["stream"]
    assert values(html, "#pages", "data-order") == []
    assert values(html, ".sortable-item", "id") == ["pages-7", "pages-9"]
    assert values(html, ".sortable-item", "data-id") == ["7", "9"]
  end
end
