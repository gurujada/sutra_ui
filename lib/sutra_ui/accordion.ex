defmodule SutraUI.Accordion do
  @moduledoc """
  A vertically stacked set of interactive headings that reveal content.

  Accordions are useful for organizing content into collapsible sections,
  reducing visual clutter while keeping content accessible.

  ## Examples

      <.accordion>
        <:item title="Section 1" value="item-1">
          Content for section 1
        </:item>
        <:item title="Section 2" value="item-2">
          Content for section 2
        </:item>
      </.accordion>

      # Single mode (only one open at a time)
      <.accordion type="single">
        <:item title="FAQ 1" value="faq-1">Answer 1</:item>
        <:item title="FAQ 2" value="faq-2">Answer 2</:item>
      </.accordion>

  ## Accessibility

  - Uses ARIA attributes for accordion disclosure state
  - Keyboard navigation with Enter/Space to toggle
  - `aria-expanded` indicates open/closed state
  - `aria-controls` links trigger to content panel
  """

  use Phoenix.Component
  alias Phoenix.LiveView.JS

  @doc """
  Renders an accordion component.
  """
  attr(:type, :string,
    default: "single",
    values: ~w(single multiple),
    doc: "Whether one or multiple items can be open"
  )

  attr(:default_value, :any,
    default: nil,
    doc: "The value(s) of items to open by default"
  )

  attr(:id, :string, default: nil, doc: "Unique identifier used to scope accordion state")
  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global, doc: "Additional HTML attributes")

  slot :item, required: true, doc: "Accordion items" do
    attr(:value, :string, required: true, doc: "Unique identifier for the item")
    attr(:title, :string, required: true, doc: "The header text")
    attr(:disabled, :boolean, doc: "Whether the item is disabled")
  end

  def accordion(assigns) do
    default_value = assigns.default_value

    default_open =
      cond do
        is_list(default_value) -> default_value
        is_binary(default_value) -> [default_value]
        true -> []
      end

    assigns =
      assigns
      |> assign(:default_open, default_open)
      |> assign(:id, assigns.id || stable_id(assigns.item))

    ~H"""
    <div id={@id} class={["accordion", @class]} data-type={@type} {@rest}>
      <%= for item <- @item do %>
        <div
          class={["accordion-item", item[:disabled] && "accordion-disabled"]}
          data-state={if item.value in @default_open, do: "open", else: "closed"}
          id={"#{@id}-item-#{item.value}"}
        >
          <h3 class="accordion-header">
            <button
              id={"#{@id}-trigger-#{item.value}"}
              type="button"
              class="accordion-trigger"
              aria-expanded={if item.value in @default_open, do: "true", else: "false"}
              aria-controls={"#{@id}-content-#{item.value}"}
              disabled={item[:disabled]}
              phx-click={toggle_item(@id, item.value, @type)}
            >
              <span>{item.title}</span>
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
                class="accordion-chevron size-4"
                aria-hidden="true"
              >
                <path d="m6 9 6 6 6-6" />
              </svg>
            </button>
          </h3>
          <div
            id={"#{@id}-content-#{item.value}"}
            class={["accordion-content", item.value not in @default_open && "hidden"]}
            role="region"
            aria-labelledby={"#{@id}-trigger-#{item.value}"}
          >
            <div class="accordion-content-inner">
              {render_slot([item])}
            </div>
          </div>
        </div>
      <% end %>
    </div>
    """
  end

  # The same on every render: a new id would close what is open.
  defp stable_id(items), do: "accordion-#{:erlang.phash2(Enum.map(items, & &1.value))}"

  defp toggle_item(root_id, value, "single") do
    JS.set_attribute({"aria-expanded", "false"},
      to: "##{root_id} .accordion-trigger:not(##{root_id}-trigger-#{value})"
    )
    |> JS.set_attribute({"data-state", "closed"},
      to: "##{root_id} .accordion-item:not(##{root_id}-item-#{value})"
    )
    |> JS.hide(to: "##{root_id} .accordion-content:not(##{root_id}-content-#{value})")
    |> toggle_target_item(root_id, value)
  end

  defp toggle_item(root_id, value, _type), do: toggle_target_item(%JS{}, root_id, value)

  defp toggle_target_item(js, root_id, value) do
    JS.toggle_attribute(js, {"aria-expanded", "true", "false"},
      to: "##{root_id} ##{root_id}-item-#{value} .accordion-trigger"
    )
    |> JS.toggle_attribute({"data-state", "open", "closed"},
      to: "##{root_id} ##{root_id}-item-#{value}"
    )
    |> JS.toggle(to: "##{root_id} ##{root_id}-content-#{value}")
  end
end
