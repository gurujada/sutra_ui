defmodule SutraUI.FormsAndChatTest do
  use ExUnit.Case, async: true
  use Phoenix.Component
  use SutraUI

  import Phoenix.LiveViewTest, only: [rendered_to_string: 1]

  alias Phoenix.LiveView.AsyncResult

  describe "async/1" do
    defp states(result, opts \\ []) do
      assigns = %{result: result, retry: opts[:retry]}

      rendered_to_string(~H"""
      <.async :let={names} assign={@result} retry={@retry} phx-target="#here">
        <b>{Enum.join(names, " ")}</b>
        <:empty>Nobody yet</:empty>
      </.async>
      """)
    end

    test "loading, loaded and empty" do
      assert states(AsyncResult.loading()) =~ "Loading..."
      assert states(AsyncResult.loading()) =~ ~s(aria-busy="true")
      assert states(AsyncResult.ok(["Asha", "Ben"])) =~ "<b>Asha Ben</b>"
      html = states(AsyncResult.ok([]))
      assert html =~ "Nobody yet"
      refute html =~ "<b>"
    end

    test "a failure offers to try again only when there is an event for it" do
      failed = AsyncResult.failed(AsyncResult.loading(), {:error, :down})
      assert states(failed) =~ "This did not load."
      refute states(failed) =~ "Try again"
      [button] = Regex.run(~r/<button[^>]*>/, states(failed, retry: "load"))
      assert button =~ ~s(phx-click="load")
      assert button =~ ~s(phx-target="#here")
    end

    test "loading again keeps the old value; so does a failure after it" do
      again = AsyncResult.loading(AsyncResult.ok(["Asha"]))
      assert states(again) =~ "<b>Asha</b>"
      assert states(again) =~ ~s(aria-busy="true")

      html = states(AsyncResult.failed(again, {:error, :down}))
      assert html =~ "<b>Asha</b>"
      assert html =~ "This did not load."
    end
  end

  describe "rows_for/1" do
    defp rows(form, opts \\ []) do
      assigns = %{form: form, sortable: Keyword.get(opts, :sortable, true)}

      rendered_to_string(~H"""
      <.rows_for :let={line} field={@form[:lines]} label="Lines" add="Add a line" sortable={@sortable}>
        <.input field={line[:item]} label="Item" />
        <:empty>No lines</:empty>
      </.rows_for>
      """)
    end

    # As phoenix_ecto does for a list: one form per row.
    defp order(items, params \\ %{}, errors \\ []) do
      %{to_form(params, as: :order, errors: errors) | impl: __MODULE__.Rows, source: items}
    end

    defmodule Rows do
      def to_form(items, form, :lines, _opts) do
        for {item, index} <- Enum.with_index(items) do
          %{
            Phoenix.Component.to_form(%{"item" => item}, as: "#{form.name}[lines][#{index}]")
            | index: index
          }
        end
      end

      def input_value(_source, %{params: params}, field), do: params[to_string(field)]
    end

    test "names Ecto's params after the field, and posts an empty drop" do
      html = rows(order([]))
      assert html =~ ~s(name="order[lines_sort][]" value="new")
      assert html =~ ~s(<input type="hidden" name="order[lines_drop][]">)
      assert html =~ "Add a line"
      assert html =~ "No lines"
    end

    test "each row posts its place, and can be moved and removed" do
      html = rows(order(["Design", "Build"]))
      assert html =~ ~s(name="order[lines_sort][]" value="1")
      assert html =~ ~s(name="order[lines][1][item]")
      assert html =~ "Move row 2 with the arrow keys"
      assert html =~ ~r/name="order\[lines_drop\]\[\]" value="0"/
      refute rows(order(["Design"]), sortable: false) =~ "rows-for-handle"
    end

    test "the error of an empty list shows after a submit, not before anyone touched it" do
      error = [lines: {"should have at least one", []}]

      refute rows(order([], %{"_unused_lines_drop" => [""], "lines_drop" => [""]}, error)) =~
               "at least one"

      assert rows(order([], %{"lines_drop" => [""]}, error)) =~ "should have at least one"
    end
  end

  describe "chat" do
    test "a log that can hold a stream" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <.chat_log id="c" stream>
          <.chat_message id="m1" from={:user} name="Asha">Hello</.chat_message>
          <:empty>Say something</:empty>
        </.chat_log>
        """)

      assert html =~ ~s(role="log")
      assert html =~ ~s(<div id="c-messages" class="chat-messages" phx-update="stream">)
      assert html =~ ~s(id="c-empty")
      assert html =~ ~r/id="m1"[^>]*data-from="user"/
    end

    test "the composer stops instead of sending while an answer is on its way" do
      assigns = %{}
      html = rendered_to_string(~H|<.chat_composer id="w" phx-submit="send" />|)
      assert html =~ ~s(phx-submit="send")
      assert html =~ ~s(aria-label="Send")

      html =
        rendered_to_string(~H|<.chat_composer id="w" phx-submit="send" busy on_stop="stop" />|)

      assert html =~ ~r/phx-click="stop"[^>]*aria-label="Stop"/
      refute html =~ ~s(aria-label="Send")

      html = rendered_to_string(~H|<.chat_composer id="w" phx-submit="send" busy />|)
      assert html =~ ~r/data-send disabled/
    end
  end

  test "form_guard carries its words to the browser" do
    assigns = %{}
    html = rendered_to_string(~H|<.form_guard />|)
    assert html =~ ~s(data-leave="Leave")
    assert html =~ ~s(data-stay="Stay")
  end
end
