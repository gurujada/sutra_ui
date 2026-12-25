defmodule SutraUI.FilterBar do
  @moduledoc """
  **Deprecated**, removed in SutraUI 0.6. It was a form in a grid; write that instead:

      # before
      <.filter_bar on_change="filter" on_clear="clear" show_clear={@filtered?}>
        <:filter><.input name="search" value={@search} /></:filter>
        <:filter><.input type="select" name="status" value={@status} options={@statuses} /></:filter>
      </.filter_bar>

      # after
      <.form for={%{}} phx-change="filter" class="grid items-end gap-3 sm:grid-cols-3">
        <.input name="search" value={@search} />
        <.input type="select" name="status" value={@status} options={@statuses} />
        <.button :if={@filtered?} variant="ghost" phx-click="clear">Clear</.button>
      </.form>

  The handlers stay as they are. For the filters of a table, see
  [LiveTable](https://hexdocs.pm/live_table).
  """

  use Phoenix.Component

  @doc """
  Renders a filter bar with consistent layout and styling.

  **Deprecated:** filtering moves to LiveTable 0.5 (filter chips). Removed in SutraUI 0.6.

  ## Attributes

  * `on_change` - Required. The phx-change event name.
  * `on_clear` - Optional. The phx-click event name for the clear button.
  * `show_clear` - Whether to show the clear filters button. Defaults to `false`.
  * `cols` - Number of columns in the grid (1-6). Defaults to `3`.
  * `class` - Additional CSS classes.

  ## Slots

  * `filter` - Required. One or more filter input elements.
  """
  attr(:on_change, :string,
    required: true,
    doc: "The phx-change event name"
  )

  attr(:on_clear, :string,
    default: nil,
    doc: "The phx-click event name for clear button"
  )

  attr(:show_clear, :boolean,
    default: false,
    doc: "Whether to show clear filters button"
  )

  attr(:cols, :integer,
    default: 3,
    doc: "Number of columns in the grid (1-6)"
  )

  attr(:class, :any,
    default: nil,
    doc: "Additional CSS classes"
  )

  slot(:filter,
    required: true,
    doc: "Filter input elements"
  )

  @deprecated "use a <.form> in a grid, as in the module docs; filter_bar is removed in SutraUI 0.6"
  def filter_bar(assigns) do
    grid_class = grid_cols_class(assigns.cols)
    assigns = assign(assigns, :grid_class, grid_class)

    ~H"""
    <div class={["filter-bar", @class]}>
      <.form for={%{}} phx-change={@on_change} class={["filter-bar-grid", @grid_class]}>
        <div :for={filter <- @filter} class="filter-bar-item">
          {render_slot(filter)}
        </div>
      </.form>

      <div :if={@show_clear && @on_clear} class="filter-bar-actions">
        <button
          type="button"
          phx-click={@on_clear}
          class="filter-bar-clear"
        >
          <svg
            xmlns="http://www.w3.org/2000/svg"
            width="24"
            height="24"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
            class="size-4"
            aria-hidden="true"
          >
            <path d="M18 6 6 18" /><path d="m6 6 12 12" />
          </svg>
          Clear
        </button>
      </div>
    </div>
    """
  end

  defp grid_cols_class(cols) do
    case cols do
      1 -> "filter-bar-cols-1"
      2 -> "filter-bar-cols-2"
      3 -> "filter-bar-cols-3"
      4 -> "filter-bar-cols-4"
      5 -> "filter-bar-cols-5"
      6 -> "filter-bar-cols-6"
      _ -> "filter-bar-cols-3"
    end
  end
end
