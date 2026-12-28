defmodule Mix.Tasks.SutraUi.Install do
  @shortdoc "Installs Sutra UI into your Phoenix application"

  @moduledoc """
  Installs Sutra UI into your Phoenix application.

      $ mix sutra_ui.install

  This task will:

  1. Add the CSS import to your `assets/css/app.css`
  2. Add `use SutraUI` to your web module's `html_helpers`
  3. Merge Sutra UI's hooks into the LiveSocket of your `assets/js/app.js`
  4. Check that esbuild can find them (`NODE_PATH` in `config/config.exs`) and say what to add
     if it cannot

  It prints what is left to do by hand:

  1. Delete `lib/my_app_web/components/core_components.ex` and its import, once `icon/1` has a
     module of its own
  2. Remove daisyUI, which a new Phoenix app comes with, from `app.css`
  3. Add the toast group, the confirm host, the form guard and the theme script to your layouts

  Running it again changes nothing that is already in place.

  ## Colocated Hooks

  Sutra UI uses Phoenix 1.8+ colocated hooks. Some load at runtime. The dialog, select, date
  pickers, toasts, confirmations and command palette are extracted hooks: they come from the
  generated `phoenix-colocated/sutra_ui` bundle and do nothing until `app.js` merges it.

  ## Options

  * `--no-css` - Skip CSS setup
  * `--no-web` - Skip web module setup
  * `--no-js` - Skip the `app.js` hooks and the esbuild check
  * `--dry-run` - Show what would be changed without making changes

  """

  use Mix.Task

  @requirements ["app.config"]

  @impl Mix.Task
  def run(args) do
    {opts, _, _} =
      OptionParser.parse(args,
        strict: [
          no_css: :boolean,
          no_web: :boolean,
          no_js: :boolean,
          dry_run: :boolean
        ]
      )

    dry_run? = Keyword.get(opts, :dry_run, false)

    app_name = Mix.Project.config()[:app]
    web_module = web_module_name(app_name)
    web_file = Macro.underscore(web_module) <> ".ex"

    unless Keyword.get(opts, :no_css), do: setup_css(dry_run?)
    unless Keyword.get(opts, :no_web), do: setup_web_module(web_module, dry_run?)

    unless Keyword.get(opts, :no_js) do
      setup_js(dry_run?)
      check_node_path()
    end

    core_components_path =
      Path.join(["lib", Macro.underscore(web_module), "components", "core_components.ex"])

    core_components_warning =
      if File.exists?(core_components_path) do
        """

        #{IO.ANSI.yellow()}⚠  Manual steps required:#{IO.ANSI.reset()}

          1. Delete core_components.ex (Sutra UI replaces it). Phoenix's layouts.ex uses
             <.icon>, so move icon/1 to a module of your own first:

             rm #{core_components_path}

          2. Remove its import from lib/#{web_file}:

             # Remove this line:
             import #{web_module}.CoreComponents
        """
      else
        ""
      end

    Mix.shell().info("""

    #{IO.ANSI.green()}✓ Sutra UI installed#{IO.ANSI.reset()}
    #{core_components_warning}#{daisy_warning()}
      In the layout your LiveViews use, in place of `flash_group`:

         <.toast_group flash={@flash} live />
         <.confirm_host />
         <.form_guard />

      In the <head> of root.html.heex, in place of Phoenix's theme script:

         <SutraUI.ThemeSwitcher.theme_script />

    Next: Start your server with `mix phx.server`

    Every step: https://hexdocs.pm/sutra_ui/installation.html
    """)
  end

  # Phoenix 1.8 ships daisyUI. It has the same class names and wins over the component styles, and
  # Phoenix's own `dark` variant replaces the one for the `dark` class.
  defp daisy_warning do
    css = "assets/css/app.css"

    if File.exists?(css) and
         File.read!(css) =~ ~r/^\s*@(plugin "[^"]*daisyui|custom-variant dark)/m do
      """

      #{IO.ANSI.yellow()}⚠  Remove daisyUI from #{css}:#{IO.ANSI.reset()} it uses the same class names.

         - the @plugin "../vendor/daisyui" block
         - the @plugin "../vendor/daisyui-theme" blocks
         - the line starting with @custom-variant dark
      """
    else
      ""
    end
  end

  defp setup_css(dry_run?) do
    css_path = "assets/css/app.css"

    if File.exists?(css_path) do
      content = File.read!(css_path)

      if String.contains?(content, "sutra_ui") do
        Mix.shell().info("#{IO.ANSI.yellow()}[skip]#{IO.ANSI.reset()} CSS already configured")
      else
        css_additions = """

        /* Sutra UI: Add source path for Tailwind to scan */
        @source "../../deps/sutra_ui/lib";

        /* Sutra UI: Import component styles */
        @import "../../deps/sutra_ui/priv/static/sutra_ui.css";
        """

        # Insert after the first @import "tailwindcss" line
        new_content =
          if String.contains?(content, "@import \"tailwindcss\"") do
            String.replace(
              content,
              ~r/@import "tailwindcss"[^;]*;/,
              "\\0#{css_additions}",
              global: false
            )
          else
            # Fallback: prepend to file
            css_additions <> "\n" <> content
          end

        if dry_run? do
          Mix.shell().info(
            "#{IO.ANSI.blue()}[dry-run]#{IO.ANSI.reset()} Would update #{css_path}"
          )

          Mix.shell().info("  Adding @source and @import for sutra_ui")
        else
          File.write!(css_path, new_content)
          Mix.shell().info("#{IO.ANSI.green()}[updated]#{IO.ANSI.reset()} #{css_path}")
        end
      end
    else
      Mix.shell().info(
        "#{IO.ANSI.yellow()}[skip]#{IO.ANSI.reset()} #{css_path} not found - please add manually"
      )
    end
  end

  defp setup_web_module(web_module, dry_run?) do
    web_path = find_web_module_path(web_module)

    if web_path && File.exists?(web_path) do
      content = File.read!(web_path)

      if String.contains?(content, "use SutraUI") do
        Mix.shell().info(
          "#{IO.ANSI.yellow()}[skip]#{IO.ANSI.reset()} Web module already has Sutra UI"
        )
      else
        new_content = inject_sutra_ui(content)

        if new_content != content do
          if dry_run? do
            Mix.shell().info(
              "#{IO.ANSI.blue()}[dry-run]#{IO.ANSI.reset()} Would update #{web_path}"
            )

            Mix.shell().info("  Adding use SutraUI to html_helpers")
          else
            File.write!(web_path, new_content)
            Mix.shell().info("#{IO.ANSI.green()}[updated]#{IO.ANSI.reset()} #{web_path}")
          end
        else
          Mix.shell().info(
            "#{IO.ANSI.yellow()}[skip]#{IO.ANSI.reset()} Could not find html_helpers in #{web_path}"
          )
        end
      end
    else
      Mix.shell().info(
        "#{IO.ANSI.yellow()}[skip]#{IO.ANSI.reset()} Web module not found - please add `use SutraUI` manually"
      )
    end
  end

  @hooks_import ~s|import {hooks as sutraUiHooks} from "phoenix-colocated/sutra_ui"|

  defp setup_js(dry_run?) do
    path = "assets/js/app.js"

    cond do
      not File.exists?(path) ->
        js_by_hand("#{path} not found")

      File.read!(path) =~ "phoenix-colocated/sutra_ui" ->
        Mix.shell().info("#{IO.ANSI.yellow()}[skip]#{IO.ANSI.reset()} Hooks already in #{path}")

      true ->
        case merge_hooks(File.read!(path)) do
          {:ok, _content} when dry_run? ->
            Mix.shell().info("#{IO.ANSI.blue()}[dry-run]#{IO.ANSI.reset()} Would update #{path}")
            Mix.shell().info("  Merging Sutra UI's hooks into the LiveSocket")

          {:ok, content} ->
            File.write!(path, content)
            Mix.shell().info("#{IO.ANSI.green()}[updated]#{IO.ANSI.reset()} #{path}")

          :error ->
            js_by_hand("Could not find the LiveSocket's options in #{path}")
        end
    end
  end

  # Both edits or none: the import after LiveView's own, and the hooks first in the LiveSocket's
  # `hooks`, so the app's own win on a clash.
  defp merge_hooks(content) do
    import_line = ~r/^import\s*\{[^}]*\bLiveSocket\b[^}]*\}\s*from\s*["']phoenix_live_view["'];?/m
    socket = ~r/new LiveSocket\([^{]*\{/

    with [found] <- Regex.run(import_line, content),
         [head, options] <- Regex.split(socket, content, parts: 2),
         [opening] <- Regex.run(socket, content) do
      ending = if String.ends_with?(found, ";"), do: ";", else: ""

      options =
        case Regex.split(~r/^(?=\s*hooks:\s*\{)/m, options, parts: 2) do
          [before, hooks] ->
            before <>
              String.replace(hooks, ~r/hooks:\s*\{\s*/, "hooks: {...sutraUiHooks, ",
                global: false
              )

          [_no_hooks] ->
            if options =~ ~r/\bhooks\b/, do: nil, else: "\n  hooks: {...sutraUiHooks}," <> options
        end

      if options do
        head =
          String.replace(head, found, found <> "\n" <> @hooks_import <> ending, global: false)

        options = String.replace(options, "{...sutraUiHooks, }", "{...sutraUiHooks}")
        {:ok, head <> opening <> options}
      else
        :error
      end
    else
      _ -> :error
    end
  end

  defp js_by_hand(reason) do
    Mix.shell().info("""
    #{IO.ANSI.yellow()}[skip]#{IO.ANSI.reset()} #{reason} - please add the hooks to your LiveSocket:

         #{@hooks_import}

         const liveSocket = new LiveSocket("/live", Socket, {
           // what you have, and:
           hooks: {...sutraUiHooks, ...colocatedHooks}
         })
    """)
  end

  # The extracted hooks import modules of this package, which esbuild finds through `deps`.
  defp check_node_path do
    path = "config/config.exs"

    if File.exists?(path) do
      config = File.read!(path)

      if config =~ ~r/config :esbuild\b/ and
           not (config =~ ~r/NODE_PATH.*deps.*build_path/s) do
        Mix.shell().info("""
        #{IO.ANSI.yellow()}⚠  esbuild cannot find Sutra UI's hooks yet.#{IO.ANSI.reset()} Set this in #{path}, in your esbuild profile:

             env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
        """)
      end
    end
  end

  defp web_module_name(app_name) do
    app_name
    |> to_string()
    |> Macro.camelize()
    |> Kernel.<>("Web")
  end

  defp find_web_module_path(web_module) do
    # Convert MyAppWeb to my_app_web
    file_name =
      web_module
      |> Macro.underscore()
      |> Kernel.<>(".ex")

    # Look in lib/
    path = Path.join("lib", file_name)

    if File.exists?(path) do
      path
    else
      # Try lib/app_name_web.ex pattern
      nil
    end
  end

  defp inject_sutra_ui(content) do
    Regex.replace(
      ~r/(defp html_helpers\b.*?do\s+quote do)(\r?\n)([ \t]*)/s,
      content,
      fn _, prefix, newline, indent ->
        "#{prefix}#{newline}#{indent}use SutraUI#{newline}#{indent}"
      end,
      global: false
    )
  end
end
