defmodule SutraUI.DocsExamplesTest do
  @moduledoc """
  Compiles every HEEx example of the docs: guides, cheatsheets, skill, README and moduledocs. A
  component, attribute, slot or value that does not exist fails here.
  """
  use ExUnit.Case, async: true

  @markdown ["README.md", "usage_rules.md", "SKILL.md"] ++
              Path.wildcard("{skill,guides}/*.md") ++ Path.wildcard("cheatsheets/*.cheatmd")

  # They go in 0.6.
  @deprecated_files ~w(lib/sutra_ui/simple_form.ex lib/sutra_ui/filter_bar.ex)

  # Components of the reader's own app, and Phoenix's.
  @others ~w(icon my_icon my_component product_card shipping_fields payment_fields order_review form link live_component inputs_for focus_wrap live_title)a

  defmodule Stubs do
    @moduledoc false
    defmacro sigil_p(path, _modifiers), do: path
  end

  for file <- @markdown do
    test "the examples of #{file} compile" do
      check(unquote(file), fences(File.read!(unquote(file))))
    end
  end

  for {files, i} <-
        "lib/**/*.ex"
        |> Path.wildcard()
        |> Kernel.--(@deprecated_files)
        |> Enum.chunk_every(12)
        |> Enum.with_index(1) do
    test "the examples in the moduledocs compile (#{i})" do
      for file <- unquote(files), do: check(file, docs(File.read!(file)))
    end
  end

  defp check(file, examples) do
    problems =
      for {line, code} <- examples, problem <- compile(code), do: "#{file}:#{line} #{problem}"

    assert problems == [], Enum.join(problems, "\n\n")
  end

  defp fences(text, first \\ 1) do
    ~r/^( *(?:> ?)?)```heex\n(.*?)^ *(?:> ?)?```/ms
    |> Regex.scan(text, return: :index)
    |> Enum.map(fn [_, indent, {at, size}] ->
      prefix = binary_part(text, elem(indent, 0), elem(indent, 1))
      code = text |> binary_part(at, size) |> unindent(prefix)
      {first + lines_before(text, at), code}
    end)
  end

  # Indented blocks of a @moduledoc or @doc that start with a tag.
  defp docs(source) do
    ~r/@(?:module)?doc """\n(.*?)\n *"""/s
    |> Regex.scan(source, return: :index)
    |> Enum.flat_map(fn [_, {at, size}] ->
      text = binary_part(source, at, size)
      first = 1 + lines_before(source, at)

      blocks =
        ~r/(?:^ {6}.*\n?|^\s*\n)+/m
        |> Regex.scan(text, return: :index)
        |> Enum.map(fn [{at, size}] ->
          {first + lines_before(text, at), text |> binary_part(at, size) |> unindent("      ")}
        end)
        |> Enum.filter(fn {_line, code} ->
          code =~ ~r/\A\s*(#[^\n]*\n\s*)?<[.:A-Z%]/ and
            not (code =~ ~r/^\s*(def|use|import) |~H/m)
        end)
        |> Enum.map(fn {line, code} -> {line, String.replace(code, ~r/^\s*# .*$/m, "")} end)

      blocks ++ fences(text, first)
    end)
  end

  defp unindent(text, prefix),
    do: text |> String.split("\n") |> Enum.map_join("\n", &String.replace_prefix(&1, prefix, ""))

  defp lines_before(text, at),
    do: text |> binary_part(0, at) |> String.split("\n") |> length() |> Kernel.-(1)

  defp compile(code) do
    stubs =
      for name <-
            @others -- [:form, :link, :live_component, :inputs_for, :focus_wrap, :live_title],
          code =~ "<.#{name}",
          do: "def #{name}(assigns), do: ~H\"\"\n"

    module = """
    defmodule SutraUI.DocsExample#{System.unique_integer([:positive])} do
      use Phoenix.Component
      use SutraUI
      import SutraUI.DocsExamplesTest.Stubs, warn: false
      alias Phoenix.LiveView.JS, warn: false
      #{stubs}
      def render(assigns) do
        ~H\"\"\"
    #{code |> String.replace("\\\#{", "\#{") |> String.replace(~r/^/m, "        ")}
        \"\"\"
      end
    end
    """

    {error, diagnostics} =
      Code.with_diagnostics([log: false], fn ->
        try do
          Code.compile_string(module)
          []
        rescue
          error -> [Exception.message(error)]
        end
      end)

    messages = error ++ Enum.map(diagnostics, & &1.message)
    Enum.filter(messages, &reports?(&1, code))
  end

  # A plain function, such as `status_color(user)`, is the reader's own.
  defp reports?(message, code) do
    case Regex.run(~r/undefined function (\w+)\//, message) do
      [_, name] -> code =~ "<.#{name}"
      nil -> not (message =~ "unused" or message =~ "cannot compile module")
    end
  end
end
