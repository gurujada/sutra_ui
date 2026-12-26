defmodule SutraUI.ResponseTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias SutraUI.Response

  describe "response/1" do
    test "renders plain text by default" do
      assigns = %{value: "Hello\nworld"}

      html =
        rendered_to_string(~H"""
        <Response.response value={@value} />
        """)

      assert html =~ "response"
      assert html =~ "response-text"
      assert html =~ "Hello"
      assert html =~ "world"
      assert html =~ ~s(data-format="text")
      assert html =~ ~s(data-reveal="chunk")
      assert html =~ ~r/<span[^>]*class="response-text"[^>]*>Hello\nworld<\/span>/
    end

    test "renders streamed markdown with MDEx" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response value="**Install" format="markdown" streaming />
        """)

      assert html =~ "response-markdown"
      assert html =~ "<strong>Install</strong>"
      assert html =~ ~s(data-streaming="true")
      assert html =~ ~s(aria-live="polite")
      assert html =~ ~s(aria-busy="true")
      # The cursor sits at the end of the last line (CSS), not on a line of its own.
      refute html =~ "response-cursor"

      assert File.read!("priv/static/sutra_ui.css") =~
               ~s(.response[data-streaming="true"] .response-markdown)
    end

    test "markdown rendering uses current MDEx options (no deprecation warning)" do
      assigns = %{}

      warnings =
        ExUnit.CaptureIO.capture_io(:stderr, fn ->
          for _ <- 1..2 do
            rendered_to_string(~H"""
            <Response.response value="**Open" format="markdown" streaming />
            <Response.response value="**Done**" format="markdown" />
            """)
          end
        end)

      assert warnings == ""
    end

    test "renders animated reveal hook for text responses with an id" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response id="answer" value="Loading" streaming reveal="word" />
        """)

      assert html =~ ~s(id="answer")
      assert html =~ ~s(data-reveal="word")
      assert html =~ ~s(phx-hook="SutraUI.Response.Response")
      assert html =~ ~s(data-response-content)
    end

    test "does not attach reveal hook without a stable id" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response value="Loading" streaming reveal="character" />
        """)

      assert html =~ ~s(data-reveal="character")
      refute html =~ ~s(phx-hook="SutraUI.Response.Response")
    end

    test "keeps markdown reveal chunk-rendered" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response
          id="markdown-answer"
          value="**Loading**"
          format="markdown"
          streaming
          reveal="word"
        />
        """)

      assert html =~ "response-markdown"
      assert html =~ ~s(data-reveal="word")
      refute html =~ ~s(phx-hook="SutraUI.Response.Response")
    end

    test "sanitizes markdown html by default" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response value="<em>safe</em> <script>alert(1)</script> **ok**" format="markdown" />
        """)

      assert html =~ "safe"
      assert html =~ "<strong>ok</strong>"
      refute html =~ "<script>"
    end

    test "can render trusted markdown without sanitizing" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response value="<mark>trusted</mark>" format="markdown" sanitize={false} />
        """)

      assert html =~ "<mark>trusted</mark>"
    end

    test "tables, checklists, strikethrough, alerts and links are Markdown too" do
      html =
        markdown("""
        | a | b |
        |---|--:|
        | 1 | 2 |

        - [x] done
        - [ ] to do

        ~~old~~ https://example.com

        > [!WARNING]
        > Careful
        """)

      assert html =~ "<table>"
      assert html =~ ~r/<input[^>]*checked[^>]*>/
      assert html =~ "<del>old</del>"
      assert html =~ ~s(href="https://example.com")
      assert html =~ "markdown-alert-warning"
    end

    test "a table that is being written shows no loose bars" do
      written = "Here:\n\n| a | b |\n|---|---|\n| 1 | 2 |\n| 3 |"

      for length <- 7..String.length(written) do
        text =
          written
          |> String.slice(0, length)
          |> markdown(streaming: true)
          |> String.replace(~r/<[^>]*>/, "")

        refute text =~ "|", "after #{length} characters"
      end

      assert markdown("| not a table", streaming: false) =~ "| not a table"
    end

    test "code that is being written keeps a line that starts with a bar" do
      assert markdown("```elixir\nlist\n|> Enum.ma", streaming: true) =~ "Enum.ma"
    end

    test "only a checklist's boxes get past the sanitizer as inputs" do
      refute markdown(~s(<input type="text" name="password"> <input type="checkbox">)) =~ "<input"
    end

    test "a code block names its language and has a copy button" do
      html = markdown("```elixir\nx = 1\n```")
      assert html =~ ~s(<div class="response-code-head"><span>elixir</span>)
      assert html =~ "data-copy-code"
      refute markdown("some `code` in a line") =~ "data-copy-code"
    end

    test "formulas, in each way of writing them" do
      assert markdown("It is $x^2$.") =~ ~s(<sutra-math class="response-math">x^2</sutra-math>)

      assert markdown(~S"It is \(x^2\).") =~
               ~s(<sutra-math class="response-math">x^2</sutra-math>)

      for source <- ["$$\nx^2\n$$", ~S"\[x^2\]", "```math\nx^2\n```"] do
        assert markdown(source) =~
                 ~s(<sutra-math class="response-math" data-display="">x^2</sutra-math>)
      end

      assert markdown("From $5 to $10") =~ "From $5 to $10"
      refute markdown("`$x$`") =~ "sutra-math"
    end

    test "a formula cannot bring markup along" do
      html = markdown("$<img src=x onerror=alert(1)>$ ![a $x\"y$ b](https://example.com/a.png)")
      assert html =~ "&lt;img src=x"
      assert html =~ ~r/<img[^>]*alt="a x&quot;y b"/
      refute html =~ "<img src=x"

      forged = "\u{E000}i" <> Base.url_encode64("<b>\xFF") <> "\u{E001}"
      assert forged |> markdown() |> String.valid?()
    end

    test "options for the whole app" do
      Application.put_env(:sutra_ui, :mdex_options, extension: [table: false])
      on_exit(fn -> Application.delete_env(:sutra_ui, :mdex_options) end)
      refute markdown("| a |\n|---|\n| 1 |") =~ "<table>"
    end

    test "renders custom slot content when no value is provided" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response>
          <p>Custom body</p>
        </Response.response>
        """)

      assert html =~ "response-content"
      assert html =~ "<p>Custom body</p>"
    end

    test "does not override explicit aria-live" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response value="Loading" streaming aria-live="assertive" />
        """)

      assert html =~ ~s(aria-live="assertive")
      refute html =~ ~s(aria-live="polite")
    end

    test "passes classes to the response root" do
      assigns = %{}

      html =
        rendered_to_string(~H"""
        <Response.response value="Styled" class="text-muted-foreground" />
        """)

      assert html =~ "text-muted-foreground"
    end
  end

  defp markdown(value, opts \\ []) do
    assigns = %{value: value, streaming: opts[:streaming] || false}

    rendered_to_string(~H"""
    <Response.response value={@value} format="markdown" streaming={@streaming} />
    """)
  end
end
