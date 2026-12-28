defmodule SutraUI.Activity do
  @moduledoc """
  Shows visible progress for agent work, jobs, and multi-step background tasks.

  Activity is a status list, not a transcript of private reasoning. Use it for
  safe, user-facing progress such as "Searching docs", "Reading files", or
  "Drafting answer".

  ## Examples

      <.activity>
        <:item status="complete">
          Searched documentation
        </:item>
        <:item status="running">
          Drafting answer
        </:item>
        <:item status="pending">
          Preparing summary
        </:item>
      </.activity>

      <.activity>
        <.activity_item status="running">
          <:marker>
            <span class="grid size-6 place-items-center rounded-full bg-primary text-primary-foreground">
              <svg viewBox="0 0 24 24" class="size-3" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">
                <circle cx="11" cy="11" r="8" />
                <path d="m21 21-4.3-4.3" />
              </svg>
            </span>
          </:marker>

          Searching local files
        </.activity_item>
      </.activity>

  For events that already happened, use `SutraUI.Timeline`: the same marker and line, with a
  time at the end of the first line and no status.

  ## Attributes

  * `compact` - Reduces spacing for dense surfaces. Defaults to `false`.
  * `class` - Additional CSS classes.

  ## Slot Attributes

  The `:item` slot accepts:

  * `status` - One of `pending`, `running`, `complete`, `error`. Defaults to `pending`.
  * `time` - Short text at the end of the row, such as a duration or a time.
  * `id` - Optional DOM id, useful when rendering LiveView streams.
  * `class` - Additional classes for the item.

  ## Slots

  * `:item` - Activity row content.
  * `:marker` - Optional custom marker rendered for each `:item`. Receives the
    current item slot attrs as the slot argument.

  For fully custom rows, render `activity_item/1` inside `activity/1`.

  ## Accessibility

  - Renders an ordered list with a default `aria-label="Activity"`.
  - Each status is an icon, a colour and a screen-reader word ("Done"), never colour alone.
    Markers and connector lines are decorative.
  - Pass your own `aria-label` or `aria-labelledby` when the surrounding page
    needs a more specific accessible name.
  """

  use Phoenix.Component

  attr(:compact, :boolean, default: false, doc: "Uses compact spacing")
  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global,
    include: ~w(id aria-label aria-labelledby),
    doc: "Additional HTML attributes"
  )

  slot :item do
    attr(:status, :string, values: ~w(pending running complete error), doc: "Item status")
    attr(:time, :string, doc: "Short text at the end of the row")
    attr(:id, :string, doc: "Optional DOM id")
    attr(:class, :any, doc: "Additional classes for the item")
  end

  slot(:marker, doc: "Custom marker rendered for each item.")
  slot(:inner_block, doc: "Custom activity items rendered with activity_item/1")

  def activity(assigns) do
    assigns =
      assigns
      |> assign_new(:item, fn -> [] end)
      |> assign_new(:marker, fn -> [] end)
      |> assign(:rest, activity_attrs(assigns.rest))

    ~H"""
    <ol class={["activity", @compact && "activity-compact", @class]} {@rest}>
      <.activity_row
        :for={item <- @item}
        id={item[:id]}
        status={item[:status] || "pending"}
        time={item[:time]}
        class={item[:class]}
        marker={@marker}
        marker_context={item}
      >
        {render_slot(item)}
      </.activity_row>
      {render_slot(@inner_block)}
    </ol>
    """
  end

  defp activity_attrs(rest), do: Map.put_new(rest, :"aria-label", SutraUI.Labels.get(:activity))

  attr(:id, :string, default: nil, doc: "Optional DOM id")

  attr(:status, :string,
    default: "pending",
    values: ~w(pending running complete error),
    doc: "Item status"
  )

  attr(:time, :string, default: nil, doc: "Short text at the end of the row")
  attr(:class, :any, default: nil, doc: "Additional classes for the item")
  attr(:rest, :global, doc: "Additional HTML attributes")

  slot(:marker, doc: "Custom marker for this item")
  slot(:inner_block, required: true, doc: "Activity item content")

  def activity_item(assigns) do
    assigns = assign_new(assigns, :marker, fn -> [] end)

    ~H"""
    <.activity_row
      id={@id}
      status={@status}
      time={@time}
      class={@class}
      marker={@marker}
      marker_context={%{status: @status}}
      {@rest}
    >
      {render_slot(@inner_block)}
    </.activity_row>
    """
  end

  attr(:id, :string, default: nil)
  attr(:status, :string, default: "pending")
  attr(:time, :string, default: nil)
  attr(:class, :any, default: nil)
  attr(:marker, :any, default: [])
  attr(:marker_context, :any, default: nil)
  attr(:rest, :global)

  slot(:inner_block, required: true)

  defp activity_row(assigns) do
    ~H"""
    <li
      id={@id}
      class={["activity-item", @class]}
      data-status={@status}
      {@rest}
    >
      <div class="activity-marker" aria-hidden={@marker == [] && "true"}>
        <%= if @marker != [] do %>
          {render_slot(@marker, @marker_context || %{status: @status})}
        <% else %>
          <span class="activity-marker-icon"><.status_icon status={@status} /></span>
        <% end %>
        <span class="activity-line" aria-hidden="true"></span>
      </div>

      <div class="activity-content">
        <span class="sr-only">{status_word(@status)}: </span>
        {render_slot(@inner_block)}
      </div>
      <span :if={@time} class="activity-time">{@time}</span>
    </li>
    """
  end

  defp status_icon(%{status: "pending"} = assigns), do: ~H|<span class="activity-dot"></span>|

  defp status_icon(assigns) do
    ~H"""
    <svg
      xmlns="http://www.w3.org/2000/svg"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      stroke-width="2.5"
      stroke-linecap="round"
      stroke-linejoin="round"
    >
      <path :if={@status == "running"} d="M21 12a9 9 0 1 1-6.219-8.56" />
      <path :if={@status == "complete"} d="M20 6 9 17l-5-5" />
      <path :if={@status == "error"} d="M18 6 6 18M6 6l12 12" />
    </svg>
    """
  end

  defp status_word("running"), do: SutraUI.Labels.get(:status_running)
  defp status_word("complete"), do: SutraUI.Labels.get(:status_complete)
  defp status_word("error"), do: SutraUI.Labels.get(:status_error)
  defp status_word(_pending), do: SutraUI.Labels.get(:status_pending)
end
