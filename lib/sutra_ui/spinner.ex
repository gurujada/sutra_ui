defmodule SutraUI.Spinner do
  @moduledoc """
  A loading indicator component.

  The spinner provides visual feedback for loading states and exposes status
  semantics for assistive technology.

  ## Sizes

  - `sm` - Small (12px)
  - `default` - Default (16px)
  - `lg` - Large (24px)
  - `xl` - Extra large (32px)

  ## Accessibility

  The component includes loading status attributes:
  - `role="status"` indicates a live region
  - `aria-label` provides screen reader description
  - Visually hidden text for screen readers when no text slot is provided

  ## Examples

      # Basic spinner
      <.spinner />

      # With custom label
      <.spinner label="Processing..." />

      # Different sizes
      <.spinner size="sm" />
      <.spinner size="lg" />

      # With visible text
      <.spinner>
        <:text>Loading data...</:text>
      </.spinner>

      # In a button
      <.button disabled>
        <.spinner size="sm" />
        Processing...
      </.button>
  """

  use Phoenix.Component

  @doc """
  Renders a spinner component.

  ## Attributes

  * `size` - Size variant. One of `sm`, `default`, `lg`, `xl`. Defaults to `default`.
  * `label` - Accessibility label for screen readers. Defaults to `"Loading"`.
  * `class` - Additional CSS classes.

  ## Slots

  * `text` - Optional visible text to display next to the spinner.
  """
  attr(:size, :string,
    default: "default",
    values: ~w(sm default lg xl),
    doc: "Size variant"
  )

  attr(:label, :string,
    default: nil,
    doc: "Accessibility label for screen readers (default \"Loading\")"
  )

  attr(:class, :any,
    default: nil,
    doc: "Additional CSS classes"
  )

  attr(:rest, :global,
    include: ~w(id),
    doc: "Additional HTML attributes"
  )

  slot(:text, doc: "Optional visible text to display")

  def spinner(assigns) do
    ~H"""
    <div
      class={["spinner", @class]}
      role="status"
      aria-label={@label || SutraUI.Labels.get(:loading)}
      {@rest}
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
        class={["animate-spin", size_class(@size)]}
        aria-hidden="true"
      >
        <path d="M21 12a9 9 0 1 1-6.219-8.56" />
      </svg>
      <span :if={@text != []} class="spinner-text">
        {render_slot(@text)}
      </span>
      <span :if={@text == []} class="sr-only">{@label || SutraUI.Labels.get(:loading)}</span>
    </div>
    """
  end

  @doc """
  Renders just the spinner icon without wrapper.

  Useful in tight spaces like buttons where you need maximum layout control.

  ## Examples

      <.button disabled>
        <.spinner_icon size="sm" />
        Loading...
      </.button>
  """
  attr(:size, :string,
    default: "default",
    values: ~w(sm default lg xl),
    doc: "Size variant"
  )

  attr(:label, :string,
    default: nil,
    doc: "Accessibility label for screen readers (default \"Loading\")"
  )

  attr(:class, :any,
    default: nil,
    doc: "Additional CSS classes"
  )

  attr(:rest, :global, doc: "Additional HTML attributes")

  def spinner_icon(assigns) do
    ~H"""
    <span role="status" aria-label={@label || SutraUI.Labels.get(:loading)} {@rest}>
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
        class={["animate-spin", size_class(@size), @class]}
        aria-hidden="true"
      >
        <path d="M21 12a9 9 0 1 1-6.219-8.56" />
      </svg>
    </span>
    """
  end

  defp size_class("sm"), do: "size-3"
  defp size_class("default"), do: "size-4"
  defp size_class("lg"), do: "size-6"
  defp size_class("xl"), do: "size-8"
end
