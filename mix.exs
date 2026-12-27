defmodule SutraUI.MixProject do
  use Mix.Project

  @version "0.5.0"
  @source_url "https://github.com/gurujada/sutra_ui"

  def project do
    [
      app: :sutra_ui,
      version: @version,
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      elixirc_paths: elixirc_paths(Mix.env()),
      compilers: [:phoenix_live_view] ++ Mix.compilers(),

      # Hex
      description:
        "Sutra UI - We define the rules, so you don't have to. A Phoenix LiveView component library with 63 components and CSS-first theming.",
      package: package(),

      # Docs
      name: "Sutra UI",
      docs: docs(),
      source_url: @source_url
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:phoenix_live_view, "~> 1.2"},
      {:phoenix_html, "~> 4.0"},
      {:mdex, "~> 0.14"},
      # The parser. MDEx brought it along until 0.16.
      {:mdex_native, ">= 0.2.13 and < 1.0.0"},
      # Dev/Test
      {:ex_doc, "~> 0.31", only: :dev, runtime: false},
      {:esbuild, "~> 0.10", only: :dev, runtime: false},
      {:tz, "~> 0.28", only: :test},
      {:lazy_html, "~> 0.1", only: :test},
      {:jason, "~> 1.0", optional: true},
      {:ecto, "~> 3.12", optional: true}
    ]
  end

  defp aliases do
    [
      # Maintainers only: builds assets/js into priv/static (committed, shipped on Hex).
      "assets.build": ["run assets/build.exs"]
    ]
  end

  defp package do
    [
      maintainers: ["Chivukula Virinchi"],
      licenses: ["MIT"],
      links: %{
        "GitHub" => @source_url,
        "Docs" => "https://hexdocs.pm/sutra_ui",
        "Demo" => "https://sutraui.gurujada.com"
      },
      files:
        ~w(lib priv package.json guides cheatsheets .formatter.exs mix.exs README.md LICENSE CHANGELOG.md usage_rules.md SKILL.md skill)
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      source_url: @source_url,
      extras: [
        "README.md": [title: "Overview"],
        "guides/installation.md": [title: "Installation"],
        "guides/theming.md": [title: "Theming"],
        "guides/accessibility.md": [title: "Accessibility"],
        "guides/colocated-hooks.md": [title: "JavaScript Hooks"],
        "cheatsheets/components.cheatmd": [title: "Components Cheatsheet"],
        "cheatsheets/forms.cheatmd": [title: "Forms Cheatsheet"],
        "usage_rules.md": [title: "LLM Usage Rules"],
        "CHANGELOG.md": [title: "Changelog"]
      ],
      groups_for_extras: [
        Guides: ~r/guides\/.*/,
        Cheatsheets: ~r/cheatsheets\/.*/,
        Reference: ~r/(usage_rules|CHANGELOG).*/
      ],
      groups_for_modules: [
        Foundation: [
          SutraUI.Button,
          SutraUI.Badge,
          SutraUI.Spinner,
          SutraUI.Kbd,
          SutraUI.Time,
          SutraUI.Labels
        ],
        "Form Controls": [
          SutraUI.Label,
          SutraUI.Input,
          SutraUI.Textarea,
          SutraUI.Checkbox,
          SutraUI.Switch,
          SutraUI.RadioGroup,
          SutraUI.Select,
          SutraUI.Slider,
          SutraUI.RangeSlider,
          SutraUI.LiveSelect,
          SutraUI.InputOTP,
          SutraUI.FormGuard,
          SutraUI.RowsFor,
          SutraUI.Sortable,
          SutraUI.DatePicker,
          SutraUI.DateRules,
          SutraUI.FileUpload,
          SutraUI.SimpleForm,
          SutraUI.InputGroup,
          SutraUI.FieldError,
          SutraUI.FilterBar
        ],
        Layout: [
          SutraUI.Card,
          SutraUI.Header,
          SutraUI.Table,
          SutraUI.Item,
          SutraUI.Drawer,
          SutraUI.Stepper,
          SutraUI.StepperWizard,
          SutraUI.TreeView
        ],
        Feedback: [
          SutraUI.Alert,
          SutraUI.Progress,
          SutraUI.Skeleton,
          SutraUI.Empty,
          SutraUI.LoadingState,
          SutraUI.Async,
          SutraUI.Flash,
          SutraUI.Toast,
          SutraUI.Toast.Group
        ],
        Overlay: [
          SutraUI.Dialog,
          SutraUI.Confirm,
          SutraUI.Popover,
          SutraUI.Tooltip,
          SutraUI.HoverCard,
          SutraUI.DropdownMenu,
          SutraUI.ContextMenu,
          SutraUI.Command
        ],
        "Command Palette": [
          SutraUI.Commands,
          SutraUI.Commands.Action,
          SutraUI.Commands.Live,
          SutraUI.Commands.Match,
          SutraUI.Commands.Palette
        ],
        Navigation: [
          SutraUI.Tabs,
          SutraUI.Accordion,
          SutraUI.Breadcrumb,
          SutraUI.Pagination,
          SutraUI.TabNav
        ],
        Display: [
          SutraUI.Avatar,
          SutraUI.Carousel,
          SutraUI.Calendar,
          SutraUI.Timeline,
          SutraUI.Marquee,
          SutraUI.Separator,
          SutraUI.ThemeSwitcher
        ],
        AI: [
          SutraUI.Chat,
          SutraUI.Response,
          SutraUI.Activity
        ],
        Testing: [
          SutraUI.Test,
          SutraUI.Test.Dates,
          SutraUI.Commands.Test,
          SutraUI.Confirm.Test,
          SutraUI.Toast.Test
        ]
      ],
      nest_modules_by_prefix: [SutraUI]
    ]
  end
end
