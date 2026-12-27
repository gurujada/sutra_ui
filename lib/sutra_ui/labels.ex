defmodule SutraUI.Labels do
  @groups [
    {"General",
     [
       close: "Close",
       loading: "Loading",
       loading_message: "Loading...",
       load_failed: "This did not load.",
       retry: "Try again",
       search: "Search...",
       no_results: "No results found",
       select_placeholder: "Select...",
       remove: "Remove",
       clear_selection: "Clear selection"
     ]},
    {"Navigation",
     [
       breadcrumb: "Breadcrumb",
       pagination: "Pagination",
       previous_page: "Go to previous page",
       next_page: "Go to next page",
       current_page: "Page %{page}",
       drawer: "Drawer navigation",
       toggle_drawer: "Toggle drawer",
       tab_nav: "Tab navigation",
       steps: "Steps",
       go_to_step: "Go to step %{index}",
       tree: "Tree view",
       activity: "Activity",
       status_pending: "Pending",
       status_running: "In progress",
       status_complete: "Done",
       status_error: "Failed",
       carousel: "Carousel",
       slide: "Slide %{index} of %{count}",
       previous_slide: "Previous slide",
       next_slide: "Next slide",
       go_to_slide: "Go to slide %{index}",
       toggle_theme: "Toggle theme"
     ]},
    {"Calendar",
     [
       calendar_months:
         "January February March April May June July August September October November December",
       calendar_weekdays: "Sun Mon Tue Wed Thu Fri Sat"
     ]},
    {"Chat",
     [
       chat: "Conversation",
       chat_latest: "Go to the newest message",
       chat_placeholder: "Write a message",
       chat_send: "Send",
       chat_stop: "Stop",
       chat_new: "%{count} new",
       chat_sending: "Sending",
       chat_not_sent: "Not sent",
       chat_copy: "Copy",
       chat_copied: "Copied",
       chat_attach: "Attach a file"
     ]},
    {"Forms",
     [
       add_row: "Add",
       move_row: "Move row %{index} with the arrow keys",
       move_item: "Move with the arrow keys",
       move_named: "Move %{name} with the arrow keys",
       moved_to: "Now %{index} of %{count}",
       remove_row: "Remove row %{index}",
       minimum_value: "Minimum value",
       maximum_value: "Maximum value",
       otp_digit: "Digit %{index} of %{count}",
       upload_prompt: "Drop files here or click to browse",
       upload_remove: "Remove %{name}",
       uploading: "Uploading %{name}",
       upload_too_large: "File exceeds size limit",
       upload_too_large_limit: "File exceeds %{size} MB limit",
       upload_too_many: "Too many files selected",
       upload_not_accepted: "File type not accepted",
       upload_not_accepted_types: "File type not accepted. Allowed: %{types}",
       upload_failed: "Upload failed",
       upload_invalid: "Invalid file"
     ]},
    {"Unsaved forms",
     [
       unsaved_title: "Leave without saving?",
       unsaved: "What you typed here is not saved.",
       unsaved_leave: "Leave",
       unsaved_stay: "Stay"
     ]},
    {"Toasts and confirmations",
     [
       notifications: "Notifications",
       more_toasts: "+%{count} more",
       connection_lost: "Can't reach the server. Trying to reconnect…",
       info: "Info",
       success: "Success",
       warning: "Warning",
       error: "Error",
       confirm_title: "Are you sure?",
       confirm: "Confirm",
       confirm_keep: "Keep it",
       working: "Working…"
     ]},
    {"Presence",
     [
       online: "online",
       away: "away",
       offline: "offline"
     ]},
    {"Dates",
     [
       previous_month: "Previous month",
       next_month: "Next month",
       previous_year: "Previous year",
       next_year: "Next year",
       previous_years: "Previous years",
       next_years: "Next years",
       month_button: "Month, %{month}",
       year_button: "Year, %{year}",
       months_of: "Months of %{year}",
       years: "Years",
       times: "Times",
       presets: "Presets",
       day: "Day",
       month: "Month",
       year: "Year",
       hour: "Hour",
       minute: "Minute",
       empty_segment: "Empty",
       day_placeholder: "dd",
       month_placeholder: "mm",
       year_placeholder: "yyyy",
       hour_placeholder: "hh",
       minute_placeholder: "mm",
       date: "Date",
       time: "Time",
       range: "Range",
       date_and_time: "Date and time",
       date_part: "%{label}, date",
       time_part: "%{label}, time",
       start_date: "%{label}, start date",
       end_date: "%{label}, end date",
       choose_date: "Choose date",
       choose_dates: "Choose dates",
       choose_time: "Choose time",
       choose_a_date: "Choose a date",
       choose_a_range: "Choose a range of days",
       choose_a_time: "Choose a time",
       pick_first_day: "Pick the first day",
       pick_last_day: "%{start}, pick the last day",
       one_day: "1 day",
       days: "%{count} days",
       your_time: "your time",
       not_before: "Not before %{date}",
       not_after: "Not after %{date}",
       day_unavailable: "Not available",
       weekday_unavailable: "Not available on this weekday",
       range_reversed: "The end is before the start",
       at_least_days: "At least %{count} days",
       at_most_days: "At most %{count} days",
       every_minutes: "Every %{count} minutes",
       clock_gap:
         "%{time} does not exist on %{day} in %{zone}: clocks jump forward (%{before} to %{after}). Pick another time.",
       clock_twice: "%{time} happens twice on %{day} in %{zone}: clocks go back. Which one?",
       preset_today: "Today",
       preset_tomorrow: "Tomorrow",
       preset_next_monday: "Next Monday",
       preset_end_of_week: "End of week",
       preset_end_of_month: "End of month",
       preset_last_7_days: "Last 7 days",
       preset_last_30_days: "Last 30 days",
       preset_this_week: "This week",
       preset_this_month: "This month",
       preset_last_month: "Last month"
     ]},
    {"Command palette",
     [
       command_placeholder: "Type a command or search...",
       command_empty: "No results found.",
       command_palette: "Command palette",
       commands: "Commands",
       palette_trail: "Where you are",
       palette_open: "Open the command palette",
       keyboard_shortcuts: "Keyboard shortcuts",
       recent: "Recent",
       more: "More",
       destructive: "(destructive)",
       cancel: "Cancel",
       confirm_key: "confirm",
       back_key: "go back",
       type_then_enter: "Type, then press Enter",
       type_value_enter: "Type a value and press Enter",
       type_value: "Type a value first",
       searching: "Searching…",
       results_none: "No results",
       results_one: "1 result",
       results: "%{count} results",
       unavailable: "Not available",
       command_failed: "That did not work",
       search_failed: "Search failed",
       command_gone: "That is no longer available",
       not_allowed: "You are not allowed to do that",
       pick_choice: "Pick one of the choices",
       pick_result: "Pick one of the results",
       text_too_long: "Use at most %{count} characters"
     ]}
  ]
  @defaults @groups |> Enum.flat_map(&elem(&1, 1)) |> Map.new()

  @moduledoc """
  The words Sutra UI writes itself: "Close", "Previous month", "Uploading…".

  They are English by default. Change them once for the whole app instead of passing an
  attribute to every component. An attribute (`label`, `placeholder`, `empty_text`, ...) still
  wins where a component has one.

  ## One language

      # config/config.exs
      config :sutra_ui,
        labels: %{
          close: "Cerrar",
          previous_month: "Mes anterior",
          results: "%{count} resultados"
        }

  Leave out what you do not want to change. `%{...}` marks a value Sutra UI fills in.

  ## With Gettext

  Name a function of one argument. It is called with each label's key when a component renders,
  so the words follow the process's locale; return `nil` to keep the English.

      config :sutra_ui, labels: {MyAppWeb.SutraLabels, :label}

      defmodule MyAppWeb.SutraLabels do
        use Gettext, backend: MyAppWeb.Gettext

        def label(:close), do: gettext("Close")
        def label(:previous_month), do: gettext("Previous month")
        def label(_key), do: nil
      end

  Return texts that have a `%{...}` value with it still in place: Gettext does that when you
  pass `gettext("%{count} results", count: "%{count}")`.

  The date pickers and the command palette draw part of themselves in the browser; they receive
  your words with the page. Dates and relative times ("5 Oct 2026", "3 minutes ago") are not
  labels: see `SutraUI.Time`.

  ## Keys

  #{for {group, labels} <- @groups do
    rows = for {key, text} <- labels, do: "| `#{inspect(key)}` | #{text} |\n"
    "\n### #{group}\n\n| Key | English |\n|-----|---------|\n#{rows}"
  end}
  """

  # The keys the browser modules read (assets/js/shared/labels.js).
  @browser %{
    dates:
      Enum.find_value(@groups, fn {name, labels} -> name == "Dates" && Keyword.keys(labels) end) ++
        [:close],
    commands:
      Enum.find_value(@groups, fn {name, labels} ->
        name == "Command palette" && Keyword.keys(labels)
      end)
  }

  @doc """
  The words for `key`, with its `%{...}` values filled in.

      iex> SutraUI.Labels.get(:close)
      "Close"

      iex> SutraUI.Labels.get(:results, count: 3)
      "3 results"
  """
  @spec get(atom(), Enumerable.t()) :: String.t()
  def get(key, bindings \\ []) do
    default = Map.fetch!(@defaults, key)

    Enum.reduce(bindings, configured(key) || default, fn {name, value}, text ->
      String.replace(text, "%{#{name}}", to_string(value))
    end)
  end

  @doc "Every key with its English words."
  @spec defaults() :: %{atom() => String.t()}
  def defaults, do: @defaults

  # The app's own words for a browser module, as JSON for its `data-labels`; nil when there are
  # none (the module holds the English).
  @doc false
  def browser(module) do
    changed =
      for key <- Map.fetch!(@browser, module),
          text = configured(key),
          text != @defaults[key],
          into: %{},
          do: {key, text}

    if changed != %{}, do: Phoenix.json_library().encode!(changed)
  end

  @doc false
  def browser_keys(module), do: Map.fetch!(@browser, module)

  defp configured(key) do
    case Application.get_env(:sutra_ui, :labels) do
      nil -> nil
      {module, function} -> apply(module, function, [key])
      labels -> labels[key]
    end
  end
end
