defmodule SutraUI.Pagination do
  @moduledoc ~S"""
  Page numbers with previous and next.

  ## Examples

      # The page lives in the URL: links that open in a new tab, and Back works
      <.pagination page={@page} total_pages={@total_pages} path={&~p"/posts?page=#{&1}"} />

      # Or an event, which gets %{"page" => "3"}
      <.pagination page={@page} total_pages={@total_pages} on_page_change="page_changed" />

      <.pagination
        page={@page}
        total_pages={@total_pages}
        sibling_count={2}
      >
        <:previous>Previous</:previous>
        <:next>Next</:next>
      </.pagination>

  ### Without a total

  When counting every row is too slow, leave `total_pages` out and say whether another page
  exists. Fetch one row more than the page shows to know. The component then renders previous,
  the current page and next.

      <.pagination page={@page} has_next={@has_next} on_page_change="page_changed" />

  ## Accessibility

  - Uses `<nav>` element with `aria-label="Pagination"`
  - Current page marked with `aria-current="page"`
  - Disabled buttons properly marked
  """

  use Phoenix.Component

  alias SutraUI.Labels

  @doc """
  Renders a pagination component.
  """
  attr(:page, :integer, required: true, doc: "Current page number (1-indexed)")

  attr(:total_pages, :integer,
    default: nil,
    doc: "Total number of pages; leave it out when it is not known and pass `has_next`"
  )

  attr(:has_next, :boolean,
    default: false,
    doc: "Whether a page follows this one; read only without `total_pages`"
  )

  attr(:sibling_count, :integer,
    default: 1,
    doc: "Number of sibling pages to show on each side of current page"
  )

  attr(:path, :any,
    default: nil,
    doc:
      "A function from a page number to its path. The pages become patch links, so the URL holds the page"
  )

  attr(:on_page_change, :string,
    default: nil,
    doc: "Event name to send when page changes (sends page number)"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global,
    include: ~w(id),
    doc: "Additional HTML attributes"
  )

  slot(:previous, doc: "Custom content for previous button")
  slot(:next, doc: "Custom content for next button")

  def pagination(assigns) do
    assigns =
      assign(assigns,
        pages: pages(assigns),
        last?: last?(assigns),
        control: %{
          path: assigns.path,
          event: assigns.on_page_change,
          target: assigns.rest[:"phx-target"]
        }
      )

    ~H"""
    <nav aria-label={Labels.get(:pagination)} class={["pagination", @class]} {@rest}>
      <ul class="pagination-list">
        <li>
          <.page_control
            class="pagination-btn pagination-prev"
            page={@page - 1}
            disabled={@page <= 1}
            aria-label={Labels.get(:previous_page)}
            {@control}
          >
            <%= if @previous != [] do %>
              {render_slot(@previous)}
            <% else %>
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
                <path d="m15 18-6-6 6-6" />
              </svg>
            <% end %>
          </.page_control>
        </li>

        <%= for page_item <- @pages do %>
          <%= case page_item do %>
            <% :ellipsis -> %>
              <li>
                <span class="pagination-ellipsis" aria-hidden="true">...</span>
              </li>
            <% {:current, page_num} -> %>
              <li>
                <span
                  class="pagination-btn pagination-page pagination-active"
                  aria-current="page"
                  aria-label={Labels.get(:current_page, page: page_num)}
                >
                  {page_num}
                </span>
              </li>
            <% page_num -> %>
              <li>
                <.page_control
                  class={["pagination-btn pagination-page", page_num == @page && "pagination-active"]}
                  page={page_num}
                  aria-current={page_num == @page && "page"}
                  {@control}
                >
                  {page_num}
                </.page_control>
              </li>
          <% end %>
        <% end %>

        <li>
          <.page_control
            class="pagination-btn pagination-next"
            page={@page + 1}
            disabled={@last?}
            aria-label={Labels.get(:next_page)}
            {@control}
          >
            <%= if @next != [] do %>
              {render_slot(@next)}
            <% else %>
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
                <path d="m9 18 6-6-6-6" />
              </svg>
            <% end %>
          </.page_control>
        </li>
      </ul>
    </nav>
    """
  end

  attr(:page, :integer, required: true)
  attr(:path, :any, required: true)
  attr(:event, :string, required: true)
  attr(:target, :any, required: true)
  attr(:class, :any, required: true)
  attr(:disabled, :boolean, default: false)
  attr(:rest, :global)
  slot(:inner_block, required: true)

  defp page_control(%{path: path, disabled: false} = assigns) when is_function(path, 1) do
    ~H"""
    <.link patch={@path.(@page)} class={@class} {@rest}>{render_slot(@inner_block)}</.link>
    """
  end

  defp page_control(assigns) do
    ~H"""
    <button
      type="button"
      class={@class}
      disabled={@disabled}
      phx-click={@event}
      phx-value-page={@page}
      phx-target={@target}
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  # Without a total there is nothing to jump to: only the current page, as text.
  defp pages(%{total_pages: nil, page: page}), do: [{:current, page}]

  defp pages(assigns),
    do: generate_pages(assigns.page, assigns.total_pages, assigns.sibling_count)

  defp last?(%{total_pages: nil, has_next: has_next}), do: not has_next
  defp last?(%{total_pages: total, page: page}), do: page >= total

  # Generate page numbers with ellipsis
  defp generate_pages(_current, total, _siblings) when total <= 7 do
    Enum.to_list(1..total)
  end

  defp generate_pages(current, total, siblings) do
    left_sibling = max(current - siblings, 1)
    right_sibling = min(current + siblings, total)

    show_left_ellipsis = left_sibling > 2
    show_right_ellipsis = right_sibling < total - 1

    cond do
      !show_left_ellipsis && show_right_ellipsis ->
        left_range = Enum.to_list(1..(3 + 2 * siblings))
        left_range ++ [:ellipsis, total]

      show_left_ellipsis && !show_right_ellipsis ->
        right_range = Enum.to_list((total - (2 + 2 * siblings))..total)
        [1, :ellipsis] ++ right_range

      show_left_ellipsis && show_right_ellipsis ->
        middle_range = Enum.to_list(left_sibling..right_sibling)
        [1, :ellipsis] ++ middle_range ++ [:ellipsis, total]

      true ->
        Enum.to_list(1..total)
    end
  end
end
