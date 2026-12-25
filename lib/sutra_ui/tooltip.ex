defmodule SutraUI.Tooltip do
  @moduledoc """
  A popup that displays information related to an element when hovered.

  It goes above its element, or below when there is no room, and stays inside the window and
  out of scrolling containers that would cut it off.

      <.tooltip id="add-tip" tooltip="Add to library">
        <.button size="icon" aria-label="Add"><.icon name="lucide-plus" /></.button>
      </.tooltip>

      <.tooltip id="save-tip" tooltip="Saves a draft" side="right">
        <.button>Save</.button>
      </.tooltip>

  ## Accessibility

  - Shows on hover and on keyboard focus, and hides with Escape
  - The control inside is described by it (`aria-describedby`). It is not the control's name:
    an icon button still needs its `aria-label`
  - On a phone there is no hover: do not put anything there that people need
  """

  use Phoenix.Component
  alias Phoenix.LiveView.ColocatedHook

  @doc """
  Renders a tooltip component.
  """
  attr(:id, :string, required: true, doc: "Unique identifier for the tooltip")
  attr(:tooltip, :string, required: true, doc: "The text content to display in the tooltip")

  attr(:side, :string,
    default: "auto",
    values: ~w(top bottom left right auto),
    doc: "The side to position the tooltip (auto for dynamic positioning)"
  )

  attr(:align, :string,
    default: "center",
    values: ~w(start center end),
    doc: "The alignment of the tooltip"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global, doc: "Additional HTML attributes")

  slot(:inner_block, required: true, doc: "The element that triggers the tooltip on hover")

  attr(:nonce, :string, default: nil, doc: "Unused: the hook ships with the app's bundle")

  def tooltip(assigns) do
    ~H"""
    <span
      id={@id}
      data-side={@side}
      class={["tooltip-trigger", @class]}
      phx-hook=".Tooltip"
      {@rest}
    >
      {render_slot(@inner_block)}
      <span
        id={"#{@id}-content"}
        role="tooltip"
        class="tooltip-content"
        data-side={if @side == "auto", do: "top", else: @side}
        data-align={@align}
        aria-hidden="true"
      >
        {@tooltip}
      </span>
    </span>

    <script :type={ColocatedHook} name=".Tooltip">
      import {fit} from "sutra_ui/fit"

      export default {
        mounted() {
          this.content = this.el.querySelector(':scope > [role="tooltip"]');
          this.describe();

          // Sticky, so a patch from the server leaves a shown tooltip shown.
          this.toggle = (show) => this.js().setAttribute(this.content, 'aria-hidden', String(!show));
          this.show = () => {
            this.toggle(true);
            this.refit();
          };
          this.hide = () => this.toggle(false);
          this.refit = () => {
            const side = this.el.dataset.side === 'auto' ? 'top' : this.el.dataset.side;
            if (this.isShown() && !fit(this.content, this.el, side)) this.hide();
          };
          this.onKey = (e) => {
            if (e.key === 'Escape' && this.isShown()) this.hide();
          };

          this.el.addEventListener('mouseenter', this.show);
          this.el.addEventListener('mouseleave', this.hide);
          this.el.addEventListener('focusin', this.show);
          this.el.addEventListener('focusout', this.hide);
          document.addEventListener('keydown', this.onKey);
          window.addEventListener('scroll', this.refit, { capture: true, passive: true });
        },

        updated() {
          this.describe();
          this.refit();
        },

        destroyed() {
          document.removeEventListener('keydown', this.onKey);
          window.removeEventListener('scroll', this.refit, { capture: true });
        },

        isShown() {
          return this.content.getAttribute('aria-hidden') === 'false';
        },

        // Screen readers read the description of what has the focus, so it goes on the control.
        describe() {
          const control = this.el.querySelector('a,button,input,select,textarea,[tabindex]');
          if (control && !control.hasAttribute('aria-describedby')) {
            this.js().setAttribute(control, 'aria-describedby', this.content.id);
          }
        }
      }
    </script>
    """
  end
end
