defmodule SutraUI.Button do
  @moduledoc """
  A versatile button component with multiple variants, sizes, and navigation support.

  Buttons are the primary interactive element for triggering actions. They can render
  as `<button>`, `<a>`, or Phoenix LiveView navigation links depending on the props.

  ## Examples

      # Basic button
      <.button>Click me</.button>

      # With variant and size
      <.button variant="destructive" size="lg">Delete Account</.button>

      # Navigation button
      <.button navigate={~p"/dashboard"}>Go to Dashboard</.button>

      # Icon button (requires aria-label)
      <.button size="icon" aria-label="Settings">
        <!-- Your icon here -->
      </.button>

      # Loading state
      <.button loading phx-click="save">
        <.spinner class="mr-2" /> Saving...
      </.button>

  ## Variants

  | Variant | Usage | Appearance |
  |---------|-------|------------|
  | `primary` | Main actions | Solid background |
  | `secondary` | Secondary actions | Muted background |
  | `destructive` | Delete, remove | Red/danger color |
  | `outline` | Less emphasis | Border only |
  | `ghost` | Minimal | Transparent until hover |
  | `link` | Inline actions | Underlined text |

  ## Sizes

  | Size | Usage | Height |
  |------|-------|--------|
  | `default` | Most buttons | 36px |
  | `sm` | Compact UI | 32px |
  | `lg` | Hero sections | 40px |
  | `icon` | Icon-only | 36px square |

  Below 640 px a button is 40px high, for fingers.

  ## Navigation

  The button automatically renders as a link when navigation props are provided:

  - `navigate` - Full page navigation (new LiveView)
  - `patch` - Same LiveView navigation
  - `href` - Regular link or external URL

  ## Accessibility

  - Uses semantic `<button>` element (or `<a>` for links)
  - Loading state sets `aria-busy="true"`
  - Button rendering uses the native `disabled` attribute
  - Link rendering relies on `aria-disabled` styling and should avoid navigation props when unavailable
  - Icon-only buttons **must** have `aria-label`

  > #### Icon Buttons Need Labels {: .warning}
  >
  > When using `size="icon"`, always provide an `aria-label` for screen readers:
  >
  >     <.button size="icon" aria-label="Close dialog">
  >       <!-- Your icon here -->
  >     </.button>

  ## Related

  - `SutraUI.Spinner` - For loading states
  - [Theming Guide](theming.md) - Customize button colors
  """

  use Phoenix.Component

  @doc """
  Renders a button component.

  ## Attributes

  * `variant` - Visual style. One of `primary`, `secondary`, `destructive`, `outline`, `ghost`, `link`. Defaults to `primary`.
  * `size` - Size variant. One of `default`, `sm`, `lg`, `icon`. Defaults to `default`.
  * `type` - Button type. One of `button`, `submit`, `reset`. Defaults to `button`.
  * `loading` - Shows loading state and disables button. Defaults to `false`.
  * `disabled` - Disables the button. Defaults to `false`.
  * `navigate` - LiveView navigate path.
  * `patch` - LiveView patch path.
  * `href` - Regular link URL.
  * `class` - Additional CSS classes.

  ## Slots

  * `inner_block` - Required. The button content.
  """
  attr(:variant, :string,
    default: "primary",
    values: ~w(primary secondary destructive outline ghost link),
    doc: "Visual style variant"
  )

  attr(:size, :string,
    default: "default",
    values: ~w(default sm lg icon),
    doc: "Size variant"
  )

  attr(:type, :string,
    default: "button",
    values: ~w(button submit reset),
    doc: "Button type attribute"
  )

  attr(:loading, :boolean,
    default: false,
    doc: "Loading state - disables button and sets aria-busy"
  )

  attr(:disabled, :boolean,
    default: false,
    doc: "Disabled state"
  )

  attr(:navigate, :string,
    default: nil,
    doc: "LiveView navigate path"
  )

  attr(:patch, :string,
    default: nil,
    doc: "LiveView patch path"
  )

  attr(:href, :string,
    default: nil,
    doc: "Regular link URL"
  )

  attr(:class, :any,
    default: nil,
    doc: "Additional CSS classes"
  )

  attr(:rest, :global,
    include:
      ~w(id name value form aria-label aria-pressed aria-describedby aria-expanded aria-controls aria-haspopup phx-click phx-target phx-value-id phx-disable-with download popovertarget popovertargetaction formaction formenctype formmethod formnovalidate formtarget command commandfor method csrf_token replace target rel hreflang),
    doc: "Additional HTML attributes"
  )

  slot(:inner_block, required: true, doc: "Button content")

  def button(assigns) do
    assigns =
      assigns
      |> assign(:is_disabled, assigns.disabled || assigns.loading)
      |> assign(:aria_busy, if(assigns.loading, do: "true"))
      |> assign(:classes, button_class(assigns.variant, assigns.size, assigns.class))

    cond do
      assigns.navigate ->
        ~H"""
        <.link
          navigate={@navigate}
          class={@classes}
          aria-busy={@aria_busy}
          aria-disabled={@is_disabled && "true"}
          tabindex={@is_disabled && "-1"}
          {@rest}
        >
          {render_slot(@inner_block)}
        </.link>
        """

      assigns.patch ->
        ~H"""
        <.link
          patch={@patch}
          class={@classes}
          aria-busy={@aria_busy}
          aria-disabled={@is_disabled && "true"}
          tabindex={@is_disabled && "-1"}
          {@rest}
        >
          {render_slot(@inner_block)}
        </.link>
        """

      assigns.href ->
        ~H"""
        <.link
          href={@href}
          class={@classes}
          aria-busy={@aria_busy}
          aria-disabled={@is_disabled && "true"}
          tabindex={@is_disabled && "-1"}
          {@rest}
        >
          {render_slot(@inner_block)}
        </.link>
        """

      true ->
        ~H"""
        <button type={@type} disabled={@is_disabled} aria-busy={@aria_busy} class={@classes} {@rest}>
          {render_slot(@inner_block)}
        </button>
        """
    end
  end

  @doc false
  def button_class(variant, size, extra_class) do
    base =
      case {size, variant} do
        # Icon buttons
        {"icon", "primary"} -> "btn-icon"
        {"icon", "secondary"} -> "btn-icon-secondary"
        {"icon", "destructive"} -> "btn-icon-destructive"
        {"icon", "outline"} -> "btn-icon-outline"
        {"icon", "ghost"} -> "btn-icon-ghost"
        {"icon", "link"} -> "btn-icon-link"
        # Small buttons
        {"sm", "primary"} -> "btn-sm"
        {"sm", "secondary"} -> "btn-sm-secondary"
        {"sm", "destructive"} -> "btn-sm-destructive"
        {"sm", "outline"} -> "btn-sm-outline"
        {"sm", "ghost"} -> "btn-sm-ghost"
        {"sm", "link"} -> "btn-sm-link"
        # Large buttons
        {"lg", "primary"} -> "btn-lg"
        {"lg", "secondary"} -> "btn-lg-secondary"
        {"lg", "destructive"} -> "btn-lg-destructive"
        {"lg", "outline"} -> "btn-lg-outline"
        {"lg", "ghost"} -> "btn-lg-ghost"
        {"lg", "link"} -> "btn-lg-link"
        # Default size buttons
        {"default", "primary"} -> "btn"
        {"default", "secondary"} -> "btn-secondary"
        {"default", "destructive"} -> "btn-destructive"
        {"default", "outline"} -> "btn-outline"
        {"default", "ghost"} -> "btn-ghost"
        {"default", "link"} -> "btn-link"
      end

    [base, extra_class]
  end
end
