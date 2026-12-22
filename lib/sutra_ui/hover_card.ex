defmodule SutraUI.HoverCard do
  @moduledoc """
  A rich preview card that appears on hover or keyboard focus.

  Composes a trigger with a floating content card. Shows on hover after a
  configurable delay, hides after a close delay. Useful for user profiles,
  item previews, or any contextual detail that shouldn't require a click.

  Placed like `SutraUI.Popover`: on the wanted `side`, flipped and shifted to stay on screen,
  and never clipped by a scrolling ancestor. The hook is extracted: merge the generated
  `phoenix-colocated/sutra_ui` hooks into your LiveSocket, as for `SutraUI.Dialog`.

  ## Examples

      <.hover_card id="user-card">
        <:trigger>
          <.button variant="link">@jane</.button>
        </:trigger>
        <div class="flex items-center gap-3">
          <.avatar src="/jane.jpg" initials="JC" />
          <div>
            <p class="font-medium">Jane Cooper</p>
            <p class="text-sm text-muted-foreground">@jane · Designer</p>
          </div>
        </div>
      </.hover_card>

      <.hover_card id="release-card" side="top" align="start">
        <:trigger>Release notes</:trigger>
        <div>
          <p class="font-medium">v0.5.0</p>
          <p class="text-sm text-muted-foreground">Date pickers and a command palette.</p>
        </div>
      </.hover_card>

  ## Attributes

  * `id` - Required. Unique identifier.
  * `side` - Side to place the card: `top`, `bottom`, `left`, `right`, or `auto`
    (dynamic viewport-aware placement). Defaults to `bottom`.
  * `align` - Alignment relative to the trigger: `start`, `center`, `end`.
    Defaults to `center`.
  * `open_delay` - Open delay in milliseconds. Defaults to `150`.
  * `close_delay` - Close delay in milliseconds. Defaults to `100`.
  * `class` - Additional CSS classes for the content card.

  ## Slots

  * `:trigger` - Required. The hover/focus target.
  * `:inner_block` - Required. The hover card content.

  ## Accessibility

  - The trigger sets `aria-expanded` and `aria-describedby` linking to the card.
  - The card uses `role="tooltip"` for non-modal descriptive preview content and
    toggles `aria-hidden`.
  - Opens on both `mouseenter` and `focusin` — keyboard users get the same
    preview as mouse users.
  - Escape key closes the card.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook

  attr(:id, :string, required: true, doc: "Unique identifier for the hover card")

  attr(:side, :string,
    default: "bottom",
    values: ~w(top bottom left right auto),
    doc: "Side to place the card — `auto` enables viewport-aware placement"
  )

  attr(:align, :string,
    default: "center",
    values: ~w(start center end),
    doc: "Alignment relative to the trigger"
  )

  attr(:open_delay, :integer, default: 150, doc: "Open delay in milliseconds")
  attr(:close_delay, :integer, default: 100, doc: "Close delay in milliseconds")
  attr(:class, :any, default: nil, doc: "Additional CSS classes for the content card")
  attr(:rest, :global, doc: "Additional HTML attributes")

  slot(:trigger, required: true, doc: "Trigger content (hover/focus target)")
  slot(:inner_block, required: true, doc: "Hover card content")

  attr(:nonce, :string, default: nil, doc: "Unused: the hook is bundled with your JavaScript")

  def hover_card(assigns) do
    ~H"""
    <div
      id={@id}
      class="hover-card"
      data-open-delay={@open_delay}
      data-close-delay={@close_delay}
      phx-hook=".HoverCard"
      {@rest}
    >
      <span
        id={"#{@id}-trigger"}
        class="hover-card-trigger"
        aria-describedby={"#{@id}-content"}
        aria-expanded="false"
      >
        {render_slot(@trigger)}
      </span>
      <div
        id={"#{@id}-content"}
        class={["hover-card-content", @class]}
        data-popover
        data-side={@side}
        data-align={@align}
        role="tooltip"
        aria-hidden="true"
      >
        {render_slot(@inner_block)}
      </div>
    </div>

    <script :type={ColocatedHook} name=".HoverCard">
      import {fit} from "sutra_ui/fit"

      export default {
        mounted() {
          this.trigger = this.el.querySelector('.hover-card-trigger');
          this.content = this.el.querySelector('.hover-card-content');
          this.side = this.content.dataset.side;

          if (!this.trigger.querySelector('a,button,input,select,textarea,[tabindex]:not([tabindex="-1"])')) {
            this.js().setAttribute(this.trigger, 'tabindex', '0');
          }

          this.open = () => {
            this.clear();
            this.timer = setTimeout(() => {
              this.toggle(true);
              this.refit();
            }, Number(this.el.dataset.openDelay));
          };
          this.close = () => {
            this.clear();
            this.timer = setTimeout(() => this.toggle(false), Number(this.el.dataset.closeDelay));
          };
          this.onKey = (e) => {
            if (e.key === 'Escape' && this.isOpen()) {
              this.clear();
              this.toggle(false);
            }
          };
          this.refit = () => {
            if (this.isOpen() && !fit(this.content, this.trigger, this.side)) this.toggle(false);
          };

          this.el.addEventListener('mouseenter', this.open);
          this.el.addEventListener('mouseleave', this.close);
          this.el.addEventListener('focusin', this.open);
          this.el.addEventListener('focusout', this.close);
          document.addEventListener('keydown', this.onKey);
          window.addEventListener('resize', this.refit);
          window.addEventListener('scroll', this.refit, { capture: true, passive: true });
        },

        updated() {
          this.refit();
        },

        destroyed() {
          this.clear();
          document.removeEventListener('keydown', this.onKey);
          window.removeEventListener('resize', this.refit);
          window.removeEventListener('scroll', this.refit, { capture: true });
        },

        clear() {
          clearTimeout(this.timer);
        },

        isOpen() {
          return this.content.getAttribute('aria-hidden') === 'false';
        },

        // Sticky, so a patch from the server leaves an open card open.
        toggle(open) {
          this.js().setAttribute(this.trigger, 'aria-expanded', String(open));
          this.js().setAttribute(this.content, 'aria-hidden', String(!open));
        }
      }
    </script>
    """
  end
end
