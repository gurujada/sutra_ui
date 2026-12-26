defmodule SutraUI.Response do
  @moduledoc """
  Renders model responses as plain text or streamed Markdown.

  Response is intentionally small: it handles the response surface and, when
  `format="markdown"`, uses MDEx to render sanitized Markdown. It does not own
  chat state, provider callbacks, or streaming transport. The parent LiveView
  passes the current text as it changes.

  ## Examples

      <.response value={@answer} />

      <.response id="answer" value={@answer} streaming reveal="word" />

      <.response value={@streamed_markdown} format="markdown" streaming />

      <.response>
        <p>Custom rendered content.</p>
      </.response>

  ## Attributes

  * `value` - Response text or Markdown. Defaults to `nil`.
  * `format` - One of `text` or `markdown`. Defaults to `text`.
  * `streaming` - Marks the response as incomplete. The parent LiveView owns this state.
  * `reveal` - One of `chunk`, `word`, `character`, or `line`. Defaults to `chunk`.
  * `sanitize` - Sanitizes Markdown HTML output. Defaults to `true`.
  * `mdex_options` - Extra MDEx options passed to the renderer.
  * `class` - Additional CSS classes.

  Animated reveal modes (`word`, `character`, `line`) require an `id` because
  Phoenix LiveView hooks need a stable DOM id. They smooth already-received
  text in the browser; the parent LiveView still owns provider streaming.
  Markdown always renders by chunk so partial Markdown can stay valid and
  sanitized.

  ## Markdown

  What models write: headings, lists, checklists, tables, strikethrough, links, code, GitHub's
  alerts (`> [!NOTE]`) and formulas. Raw HTML in it is dropped. Each code block names its language
  and has a copy button.

  **Formulas** are LaTeX between `$` or `\\(`, or `$$` or `\\[` for a line of their own, or in a
  `math` code block. [KaTeX](https://katex.org) draws them; it is not part of the library. Give it
  to the page once, in `app.js`:

      import katex from "katex"
      import {useMath} from "sutra_ui/markdown"
      useMath(katex)

  `useMath(() => import("katex"))` fetches it when the first formula appears. Its fonts and
  stylesheet are not needed: the browser draws the MathML. Without KaTeX the source of a formula
  shows.

  **Colours in code** are off. MDEx can add them once it is compiled with a highlighter: see
  [its guide](https://mdex.hexdocs.pm/syntax_highlight.html). Ask for classes, not inline styles,
  so they follow the theme and a strict Content Security Policy. Options for every response of
  the app go in the config, and `mdex_options` adds to them:

      config :sutra_ui,
        mdex_options: [syntax_highlight: [engine: :lumis, opts: [formatter: :html_linked]]]

  ## Accessibility

  - When `streaming` is true, the root sets `aria-live="polite"` unless you
    pass your own `aria-live` value, and `aria-busy="true"` unless you pass
    your own value.
  - Markdown output is sanitized by default before being marked as safe HTML.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook

  @animated_reveals ~w(character word line)

  @extensions [
    table: true,
    strikethrough: true,
    tasklist: true,
    autolink: true,
    alerts: true,
    math_dollars: true,
    math_latex: true
  ]

  @math_mark ~r/\x{E000}([di])([\w=-]*)\x{E001}/u

  # The boxes of a checklist are the only inputs let through: raw HTML never gets this far.
  @sanitize Keyword.merge(MDEx.Document.default_sanitize_options(),
              add_tags: ["input"],
              add_tag_attributes: %{"input" => ["checked", "disabled"]},
              add_tag_attribute_values: %{"input" => %{"type" => ["checkbox"]}}
            )

  attr(:id, :string,
    default: nil,
    doc: "Stable DOM id. Required for animated reveal modes."
  )

  attr(:value, :string, default: nil, doc: "Response text or Markdown")

  attr(:format, :string,
    default: "text",
    values: ~w(text markdown),
    doc: "Response format"
  )

  attr(:streaming, :boolean,
    default: false,
    doc:
      "Marks the response as incomplete; closes Markdown left open at the end (MDEx `auto_close`)"
  )

  attr(:reveal, :string,
    default: "chunk",
    values: ~w(chunk word character line),
    doc: "How newly received text appears"
  )

  attr(:sanitize, :boolean,
    default: true,
    doc: "Sanitize Markdown HTML output"
  )

  attr(:mdex_options, :any,
    default: [],
    doc: "Additional MDEx options"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global,
    include: ~w(role aria-label aria-labelledby aria-live aria-busy),
    doc: "Additional HTML attributes"
  )

  slot(:inner_block, doc: "Optional custom response content")

  def response(assigns) do
    assigns =
      assigns
      |> assign(:rest, response_attrs(assigns.rest, assigns.streaming))
      |> assign(:streaming_attr, if(assigns.streaming, do: "true"))
      |> assign(:hook, response_hook(assigns))
      |> assign(:markdown_html, markdown_html(assigns))

    ~H"""
    <div
      id={@id}
      class={["response", @class]}
      data-format={@format}
      data-reveal={@reveal}
      data-streaming={@streaming_attr}
      phx-hook={@hook}
      {@rest}
    >
      <div :if={@format == "markdown" and @value != nil} class="response-markdown">
        {Phoenix.HTML.raw(@markdown_html)}
      </div>
      <span :if={@format == "text" and @value != nil} class="response-text" data-response-content>{@value}</span>
      <div :if={@value == nil and @inner_block != []} class="response-content">
        {render_slot(@inner_block)}
      </div>
      <%!-- Markdown ends in a block, so its cursor is drawn in CSS at the end of the last line. --%>
      <span
        :if={@streaming and @markdown_html in [nil, ""]}
        class="response-cursor"
        aria-hidden="true"
      ></span>
    </div>

    <script :type={ColocatedHook} name=".Response">
      // Formulas and copy buttons are not tied to this hook, or to an id: loading it is enough.
      import "sutra_ui/markdown"
      export default {
        mounted() {
          this.visibleText = "";
          this.queue = "";
          this.timer = null;
          this.sync({ initial: true });
        },

        updated() {
          this.sync();
        },

        destroyed() {
          this.stop();
        },

        sync(options = {}) {
          const target = this.el.querySelector("[data-response-content]");
          if (!target) return;

          const reveal = this.el.dataset.reveal || "chunk";
          const streaming = this.el.dataset.streaming === "true";
          const nextText = target.textContent || "";
          const canReveal = this.canReveal(reveal);

          if (!canReveal || (options.initial && !streaming)) {
            this.stop();
            this.visibleText = nextText;
            this.queue = "";
            target.textContent = nextText;
            return;
          }

          if (nextText.startsWith(this.visibleText)) {
            this.queue = nextText.slice(this.visibleText.length);
          } else {
            this.visibleText = "";
            this.queue = nextText;
          }

          target.textContent = this.visibleText;
          this.play();
        },

        canReveal(reveal) {
          if (!["character", "word", "line"].includes(reveal)) return false;
          return !window.matchMedia("(prefers-reduced-motion: reduce)").matches;
        },

        play() {
          if (this.timer) return;

          const tick = () => {
            const target = this.el.querySelector("[data-response-content]");
            if (!target || !this.queue) {
              this.stop();
              return;
            }

            const reveal = this.el.dataset.reveal || "chunk";
            const unit = this.takeUnit(this.queue, reveal);

            this.visibleText += unit;
            this.queue = this.queue.slice(unit.length);
            target.textContent = this.visibleText;

            this.timer = window.setTimeout(tick, this.delayFor(reveal));
          };

          this.timer = window.setTimeout(tick, 0);
        },

        stop() {
          if (this.timer) {
            window.clearTimeout(this.timer);
            this.timer = null;
          }
        },

        takeUnit(text, reveal) {
          if (reveal === "character") {
            return Array.from(text)[0] || "";
          }

          if (reveal === "line") {
            const index = text.indexOf("\n");
            return index === -1 ? text : text.slice(0, index + 1);
          }

          const match = text.match(/^(\s*\S+\s*)/);
          return match ? match[0] : text;
        },

        delayFor(reveal) {
          if (reveal === "character") return 18;
          if (reveal === "line") return 120;
          return 70;
        }
      }
    </script>
    """
  end

  defp response_attrs(rest, true) do
    rest
    |> Map.put_new(:"aria-live", "polite")
    |> Map.put_new(:"aria-busy", "true")
  end

  defp response_attrs(rest, false), do: rest

  defp response_hook(%{format: "text", reveal: reveal, id: id})
       when reveal in @animated_reveals and is_binary(id) and id != "" do
    "SutraUI.Response.Response"
  end

  defp response_hook(_assigns), do: nil

  defp markdown_html(%{format: "markdown", value: value} = assigns) when is_binary(value) do
    given =
      Keyword.merge(
        Application.get_env(:sutra_ui, :mdex_options, []),
        normalize_options(assigns.mdex_options)
      )

    options =
      given
      |> Keyword.put(:extension, Keyword.merge(@extensions, given[:extension] || []))
      |> Keyword.put(:auto_close, assigns.streaming)
      |> put_sanitize(assigns.sanitize)

    MDEx.new(options)
    |> MDEx.Document.put_markdown(if(assigns.streaming, do: whole_rows(value), else: value))
    |> MDEx.Document.append_steps(sutra_math: &mark_math/1)
    |> MDEx.to_html!()
    |> draw_math()
    |> frame_code()
  end

  defp markdown_html(_assigns), do: nil

  # A table is one once the line under its head is there, and a row once its line has ended.
  # Until then they are a line of bars, so they wait. Not in code, where `|>` starts a line.
  defp whole_rows(markdown) do
    fences = ~r/^ *(?:```|~~~)/m |> Regex.scan(markdown) |> length()
    if rem(fences, 2) == 0, do: hold_table(markdown), else: markdown
  end

  defp hold_table(markdown) do
    markdown
    |> String.replace(~r/(^|\n)[ ]*\|[^\n]*\z/, "\\1")
    |> String.replace(~r/(^|\n[ ]*\n)[ ]*\|[^\n]*\n\z/, "\\1")
  end

  # A formula goes through the sanitizer as text between two characters nobody writes, and
  # becomes an element after it. Written by hand, they would make a formula and nothing else.
  defp mark_math(document) do
    document
    |> MDEx.Document.update_nodes(MDEx.Math, fn math ->
      %MDEx.Text{literal: math_mark(math.literal, math.display_math)}
    end)
    |> MDEx.Document.update_nodes(MDEx.CodeBlock, fn
      %{info: "math"} = block ->
        %MDEx.Paragraph{nodes: [%MDEx.Text{literal: math_mark(block.literal, true)}]}

      block ->
        block
    end)
  end

  defp math_mark(source, display?),
    do: "\u{E000}#{if display?, do: "d", else: "i"}#{Base.url_encode64(source)}\u{E001}"

  # Inside a tag (the `alt` of a picture) a formula stays its source.
  defp draw_math(html) do
    Regex.replace(~r/<[a-zA-Z](?:"[^"]*"|[^">])*>|\x{E000}[di][\w=-]*\x{E001}/u, html, fn
      "<" <> _ = tag -> Regex.replace(@math_mark, tag, fn _, _, source -> math_source(source) end)
      mark -> Regex.replace(@math_mark, mark, &math_element/3)
    end)
  end

  defp math_element(_mark, mode, source) do
    display = if mode == "d", do: ~s( data-display=""), else: ""
    ~s(<sutra-math class="response-math"#{display}>#{math_source(source)}</sutra-math>)
  end

  defp math_source(encoded) do
    with {:ok, source} <- Base.url_decode64(encoded), true <- String.valid?(source) do
      source |> String.trim() |> Plug.HTML.html_escape()
    else
      _ -> ""
    end
  end

  # A bar over each code block: its language, and a button that copies it.
  defp frame_code(html) do
    Regex.replace(~r{<pre(?: [^>]*)?><code(?: [^>]*)?>.*?</code></pre>}s, html, fn block ->
      language =
        case Regex.run(~r/class="[^"]*language-([^"\s]+)/, block) do
          [_, language] -> language
          nil -> ""
        end

      copy = Plug.HTML.html_escape(SutraUI.Labels.get(:chat_copy))
      copied = Plug.HTML.html_escape(SutraUI.Labels.get(:chat_copied))

      ~s(<div class="response-code"><div class="response-code-head"><span>#{language}</span>) <>
        ~s(<button type="button" data-copy-code><span data-idle>#{copy}</span>) <>
        ~s(<span data-done role="status">#{copied}</span></button></div>#{block}</div>)
    end)
  end

  defp normalize_options(options) when is_map(options), do: Enum.into(options, [])
  defp normalize_options(options) when is_list(options), do: options
  defp normalize_options(_options), do: []

  defp put_sanitize(options, true), do: Keyword.put_new(options, :sanitize, @sanitize)

  defp put_sanitize(options, false) do
    options
    |> Keyword.put(:sanitize, nil)
    |> Keyword.put_new(:render, unsafe: true)
  end
end
