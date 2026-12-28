defmodule SutraUI.AtomNameTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest

  # `name={:price}` is a string in HTML, so it worked before the components derived ids from it.
  for type <- ~w(text number textarea checkbox switch select range date datetime-local time) do
    test "an input of type #{type} takes an atom as its name" do
      html =
        render_component(&SutraUI.Input.input/1, %{
          type: unquote(type),
          name: :price,
          value: nil,
          label: "Price",
          options: [{"A", "a"}]
        })

      assert html =~ ~s(name="price)
    end
  end

  test "the pickers and the select take an atom as their name" do
    for fun <- [
          &SutraUI.DatePicker.date_picker/1,
          &SutraUI.DatePicker.date_range_picker/1,
          &SutraUI.DatePicker.time_picker/1
        ] do
      assert render_component(fun, %{name: :due, label: "Due"}) =~ "due"
    end

    assert render_component(&SutraUI.Select.select/1, %{name: :due, options: [{"A", "a"}]}) =~
             ~s(name="due")
  end
end
