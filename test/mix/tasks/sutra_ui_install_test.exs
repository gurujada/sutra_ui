defmodule Mix.Tasks.SutraUi.InstallTest do
  use ExUnit.Case, async: false

  import ExUnit.CaptureIO

  setup do
    tmp_dir =
      Path.join([
        System.tmp_dir!(),
        "sutra_ui_install_test_#{System.unique_integer([:positive])}"
      ])

    File.rm_rf!(tmp_dir)
    File.mkdir_p!(Path.join(tmp_dir, "lib"))

    on_exit(fn ->
      Mix.Task.reenable("sutra_ui.install")
      File.rm_rf!(tmp_dir)
    end)

    {:ok, tmp_dir: tmp_dir}
  end

  test "injects use SutraUI into html_helpers without touching verified_routes", %{
    tmp_dir: tmp_dir
  } do
    web_path = Path.join(tmp_dir, "lib/sutra_ui_web.ex")

    File.write!(web_path, """
    defmodule SutraUiWeb do
      def verified_routes do
        quote do
          use Phoenix.VerifiedRoutes,
            endpoint: SutraUiWeb.Endpoint,
            router: SutraUiWeb.Router,
            statics: SutraUiWeb.static_paths()
        end
      end

      defp html_helpers do
        quote do
          import Phoenix.Component
          unquote(verified_routes())
        end
      end
    end
    """)

    File.cd!(tmp_dir, fn ->
      capture_io(fn ->
        Mix.Tasks.SutraUi.Install.run(["--no-css"])
      end)
    end)

    updated = File.read!(web_path)

    assert updated =~
             "  def verified_routes do\n    quote do\n      use Phoenix.VerifiedRoutes,\n"

    assert updated =~
             "  defp html_helpers do\n    quote do\n      use SutraUI\n      import Phoenix.Component\n"
  end

  test "reports manual core_components cleanup without deleting the file", %{tmp_dir: tmp_dir} do
    web_path = Path.join(tmp_dir, "lib/sutra_ui_web.ex")
    core_components_path = Path.join(tmp_dir, "lib/sutra_ui_web/components/core_components.ex")

    File.mkdir_p!(Path.dirname(core_components_path))

    File.write!(web_path, """
    defmodule SutraUiWeb do
      defp html_helpers do
        quote do
          import SutraUiWeb.CoreComponents
        end
      end
    end
    """)

    File.write!(core_components_path, "defmodule SutraUiWeb.CoreComponents do\nend\n")

    output =
      File.cd!(tmp_dir, fn ->
        capture_io(fn ->
          Mix.Tasks.SutraUi.Install.run(["--no-css"])
        end)
      end)

    assert File.exists?(core_components_path)
    assert output =~ "Manual steps required"
    assert output =~ "rm lib/sutra_ui_web/components/core_components.ex"
    assert output =~ "import SutraUiWeb.CoreComponents"
  end

  describe "app.js" do
    @phoenix_app_js """
    import {Socket} from "phoenix"
    import {LiveSocket} from "phoenix_live_view"
    import {hooks as colocatedHooks} from "phoenix-colocated/my_app"

    const liveSocket = new LiveSocket("/live", Socket, {
      longPollFallbackMs: 2500,
      params: {_csrf_token: csrfToken},
      hooks: {...colocatedHooks},
    })
    """

    test "merges the hooks into the app's own, once", %{tmp_dir: tmp_dir} do
      write_js(tmp_dir, @phoenix_app_js)
      install(tmp_dir)
      js = read_js(tmp_dir)

      assert js =~
               ~s(from "phoenix_live_view"\nimport {hooks as sutraUiHooks} from "phoenix-colocated/sutra_ui"\n)

      assert js =~ "hooks: {...sutraUiHooks, ...colocatedHooks},"

      assert install(tmp_dir) =~ "Hooks already in"
      assert read_js(tmp_dir) == js
    end

    test "adds hooks to a LiveSocket that has none", %{tmp_dir: tmp_dir} do
      write_js(tmp_dir, """
      import {LiveSocket} from "phoenix_live_view";
      let liveSocket = new LiveSocket("/live", Socket, {params: {}})
      """)

      install(tmp_dir)

      assert read_js(tmp_dir) == """
             import {LiveSocket} from "phoenix_live_view";
             import {hooks as sutraUiHooks} from "phoenix-colocated/sutra_ui";
             let liveSocket = new LiveSocket("/live", Socket, {
               hooks: {...sutraUiHooks},params: {}})
             """
    end

    test "leaves a file it does not understand alone and says what to add", %{tmp_dir: tmp_dir} do
      js = """
      import {LiveSocket} from "phoenix_live_view"
      const liveSocket = new LiveSocket("/live", Socket, {hooks})
      """

      write_js(tmp_dir, js)
      assert install(tmp_dir) =~ "please add the hooks to your LiveSocket"
      assert read_js(tmp_dir) == js
    end

    test "--dry-run and --no-js change nothing", %{tmp_dir: tmp_dir} do
      write_js(tmp_dir, @phoenix_app_js)
      assert install(tmp_dir, ["--dry-run"]) =~ "Would update assets/js/app.js"
      install(tmp_dir, ["--no-js"])
      assert read_js(tmp_dir) == @phoenix_app_js
    end
  end

  test "says what to add when esbuild has no NODE_PATH for the build", %{tmp_dir: tmp_dir} do
    config = Path.join(tmp_dir, "config/config.exs")
    File.mkdir_p!(Path.dirname(config))

    File.write!(config, ~s|config :esbuild, my_app: [env: %{"NODE_PATH" => "../deps"}]|)
    assert install(tmp_dir) =~ "esbuild cannot find Sutra UI's hooks"

    File.write!(
      config,
      ~s|config :esbuild, my_app: [env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}]|
    )

    refute install(tmp_dir) =~ "esbuild cannot find"
  end

  test "says to remove daisyUI only when it is there", %{tmp_dir: tmp_dir} do
    css = Path.join(tmp_dir, "assets/css/app.css")
    File.mkdir_p!(Path.dirname(css))

    File.write!(css, ~s(@import "tailwindcss";\n@plugin "../vendor/daisyui" {\n}\n))
    assert install(tmp_dir) =~ "Remove daisyUI"

    # Phoenix's comments about it may stay.
    File.write!(css, ~s(@import "tailwindcss";\n/* see github.com/saadeghi/daisyui */\n))
    refute install(tmp_dir) =~ "daisyUI"
  end

  test "names what goes in the layouts", %{tmp_dir: tmp_dir} do
    output = install(tmp_dir)
    assert output =~ "<.toast_group flash={@flash} live />"
    assert output =~ "<.confirm_host />"
    assert output =~ "theme_script"
  end

  defp install(dir, args \\ []) do
    File.cd!(dir, fn ->
      capture_io(fn -> Mix.Tasks.SutraUi.Install.run(["--no-css", "--no-web" | args]) end)
    end)
  end

  defp write_js(dir, content) do
    File.mkdir_p!(Path.join(dir, "assets/js"))
    File.write!(Path.join(dir, "assets/js/app.js"), content)
  end

  defp read_js(dir), do: File.read!(Path.join(dir, "assets/js/app.js"))
end
