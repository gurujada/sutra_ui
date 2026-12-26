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
    test "what a message answers, and the text its copy button takes" do
      assigns = %{}

      html =
        rendered_to_string(
          ~H|<.chat_message id="m" copy="**Hi**"><:quote>Before</:quote>Hi</.chat_message>|
        )

      assert html =~ ~r/class="chat-quote">\s*Before/
      assert html =~ ~s(data-copy="**Hi**")
    end

    test "what is being answered or edited stands over the box, with a cross" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <.chat_composer id="w" phx-submit="send" value="Old">
          <:context on_close="stop-editing">Editing</:context>
        </.chat_composer>
        """)

      assert html =~ "Editing"
      assert html =~ ~s(phx-click="stop-editing")
      assert html =~ ~s(data-value="Old")
    end

    test "a message can be on its way, refused, copied and joined to the one before" do
      assigns = %{}

      html =
        rendered_to_string(
          ~H|<.chat_message id="m" from="user" state="failed" on_retry="again" copy>Hi</.chat_message>|
        )

      assert html =~ "Not sent"
      [retry] = Regex.run(~r/<button[^>]*phx-click="again"[^>]*>/, html)
      assert retry =~ ~s(phx-value-id="m")
      assert html =~ "data-copy"

      html =
        rendered_to_string(~H|<.chat_message from="user" state={:sending}>Hi</.chat_message>|)

      assert html =~ ~s(data-state="sending")
      refute html =~ "Not sent"

      html =
        rendered_to_string(~H|<.chat_message from="asha" name="Asha" joined>Hi</.chat_message>|)

      refute html =~ "chat-name"
    end

    test "older messages are asked for only while there are more" do
      assigns = %{}
      html = rendered_to_string(~H|<.chat_log id="c" on_older="older">
  x<:typing>Asha is typing</:typing>
</.chat_log>|)
      assert html =~ ~s(data-older="older")
      assert html =~ "chat-older"
      assert html =~ "Asha is typing"

      html = rendered_to_string(~H|<.chat_log id="c" on_older={false}>x</.chat_log>|)
      refute html =~ "data-older"
      refute html =~ "chat-older"
      refute html =~ "chat-dots"
    end

    test "the composer says why a message was refused, and what is wrong with a file" do
      assigns = %{
        upload: %Phoenix.LiveView.UploadConfig{
          name: :files,
          ref: "phx-1",
          cid: :unregistered,
          max_entries: 1,
          max_file_size: 10,
          accept: :any,
          errors: [{"0", :too_large}],
          entries: [
            %Phoenix.LiveView.UploadEntry{
              ref: "0",
              upload_ref: "phx-1",
              upload_config: :files,
              client_name: "a.pdf",
              client_type: "application/pdf",
              progress: 40
            }
          ]
        }
      }

      html =
        rendered_to_string(
          ~H|<.chat_composer id="w" phx-submit="send" error="Too long" upload={@upload} />|
        )

      assert html =~ "Too long"
      assert html =~ ~s(data-error="true")
      assert html =~ "File exceeds size limit"
      assert html =~ ~s(phx-drop-target="phx-1")
      assert html =~ ~s(data-pct="40")
      [remove] = Regex.run(~r/<button[^>]*phx-click="cancel-upload"[^>]*>/, html)
      assert remove =~ ~s(phx-value-ref="0")
      assert remove =~ ~s(aria-label="Remove a.pdf")
    end

    test "a divider names the day" do
      assigns = %{}

      assert rendered_to_string(~H|<.chat_divider id="d">Today</.chat_divider>|) =~
               ~s(role="separator")
    end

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
