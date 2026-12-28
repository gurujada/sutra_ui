defmodule SutraUI.ThemeSwitcher do
  @moduledoc """
  A component that allows users to toggle between light and dark themes.

  The theme switcher dispatches `sutra-ui:set-theme` events. With
  `theme_script/1` in the root layout, theme preference is persisted in
  localStorage and system preference is used as the initial fallback.

  ## Theme Management

  The theme switcher integrates with a theme system that:
  - Persists theme preference in localStorage (key: 'sutra-ui:theme')
  - Applies theme before page load to prevent flash of unstyled content
  - Respects system preferences (prefers-color-scheme) as fallback

  The component dispatches `sutra-ui:set-theme` events to integrate with this system.

  ## Examples

      # Basic theme switcher
      <.theme_switcher id="theme-toggle" />

      # With custom tooltip
      <.theme_switcher id="theme-toggle" tooltip="Switch theme" />

      # With custom tooltip position
      <.theme_switcher id="theme-toggle" tooltip="Switch theme" tooltip_side="left" />

      # Different button variants
      <.theme_switcher id="theme-toggle" variant="ghost" />
      <.theme_switcher id="theme-toggle" size="sm" />

      # Different icon size
      <.theme_switcher id="theme-toggle" icon_class="size-5" />

      # Custom classes
      <.theme_switcher id="theme-toggle" class="ml-auto" />

  ## Theme Initialization

  Render `theme_script/1` in your root layout's `<head>` to prevent a flash of the wrong
  theme before the page paints:

      <SutraUI.ThemeSwitcher.theme_script nonce={@csp_nonce} />

  It sets the `dark` class from `localStorage` (key `sutra-ui:theme`, falling back to the
  system preference) and saves the choice when the switcher dispatches `sutra-ui:set-theme`.
  Pass `nonce` when your Content-Security-Policy uses nonces (see the JavaScript Hooks guide).
  """

  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook

  @doc """
  Renders a theme switcher button.

  The button displays a sun icon in dark mode and a moon icon in light mode.
  Clicking the button toggles between themes.

  ## Attributes

  - `id` (required) - Unique identifier for the theme switcher. Required for the JavaScript hook.
  - `variant` - Button variant: "primary", "secondary", "destructive", "outline", "ghost", "link". Defaults to "outline".
  - `size` - Button size: "default", "sm", "lg", "icon". Defaults to "icon".
  - `tooltip` - Optional tooltip text shown on hover. The button's `aria-label`
    falls back to "Toggle theme" when no tooltip is provided.
  - `tooltip_side` - Tooltip position: "top", "bottom", "left", "right". Defaults to "bottom".
  - `icon_class` - CSS class for icon sizing (e.g., "size-4", "size-5"). Defaults to "size-4".
  - `class` - Additional CSS classes to apply to the button.
  - `rest` - Additional HTML attributes passed to the button element.
  """
  attr(:id, :string, required: true, doc: "Unique identifier (required for JavaScript hook)")

  attr(:variant, :string,
    default: "outline",
    values: ~w(primary secondary destructive outline ghost link),
    doc: "The visual variant of the button"
  )

  attr(:size, :string,
    default: "icon",
    values: ~w(default sm lg icon),
    doc: "The size variant of the button"
  )

  attr(:tooltip, :string,
    default: nil,
    doc: "Optional tooltip text displayed on hover"
  )

  attr(:tooltip_side, :string,
    default: "bottom",
    values: ~w(top bottom left right),
    doc: "Position of the tooltip relative to the button"
  )

  attr(:icon_class, :any,
    default: "size-4",
    doc: "CSS class for icon sizing (e.g., size-4, size-5)"
  )

  attr(:class, :any,
    default: nil,
    doc: "Additional CSS classes"
  )

  attr(:rest, :global,
    include: ~w(aria-label),
    doc: "Additional HTML attributes"
  )

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  def theme_switcher(assigns) do
    ~H"""
    <button
      type="button"
      id={@id}
      phx-hook=".ThemeSwitcher"
      data-tooltip={@tooltip}
      data-side={@tooltip_side}
      aria-label={@tooltip || SutraUI.Labels.get(:toggle_theme)}
      class={[button_class(@variant, @size), @class]}
      {@rest}
    >
      <span class="theme-switcher-dark">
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
          class={@icon_class}
          aria-hidden="true"
        >
          <circle cx="12" cy="12" r="4" /><path d="M12 2v2" /><path d="M12 20v2" /><path d="m4.93 4.93 1.41 1.41" /><path d="m17.66 17.66 1.41 1.41" /><path d="M2 12h2" /><path d="M20 12h2" /><path d="m6.34 17.66-1.41 1.41" /><path d="m19.07 4.93-1.41 1.41" />
        </svg>
      </span>
      <span class="theme-switcher-light">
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
          class={@icon_class}
          aria-hidden="true"
        >
          <path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z" />
        </svg>
      </span>
    </button>

    <script :type={ColocatedHook} name=".ThemeSwitcher" runtime nonce={@nonce}>
      {
        mounted() {
          // Handle click events to toggle theme
          // Check current theme and toggle to the opposite
          this.clickHandler = () => {
            const isDark = document.documentElement.classList.contains('dark');
            const newTheme = isDark ? 'light' : 'dark';

            // Switch with transitions off. Otherwise elements with colour transitions,
            // such as table rows and buttons, fade into the new theme after the page.
            // An attribute and a rule in sutra_ui.css, not an injected style element: `style-src 'self'` blocks that.
            const root = document.documentElement;
            root.setAttribute('data-theme-switching', '');
            window.dispatchEvent(new CustomEvent('sutra-ui:set-theme', { detail: { theme: newTheme } }));
            getComputedStyle(document.body).color;
            setTimeout(() => root.removeAttribute('data-theme-switching'), 1);
          };

          this.el.addEventListener('click', this.clickHandler);
        },

        destroyed() {
          this.el.removeEventListener('click', this.clickHandler);
        }
      }
    </script>
    """
  end

  # Generate the appropriate CSS class based on variant and size combination
  # Follows the same pattern as the button component
  defp button_class(variant, size) do
    case {size, variant} do
      # Default size
      {"default", "primary"} -> "btn"
      {"default", variant} -> "btn-#{variant}"
      # Small size
      {"sm", "primary"} -> "btn-sm"
      {"sm", variant} -> "btn-sm-#{variant}"
      # Large size
      {"lg", "primary"} -> "btn-lg"
      {"lg", variant} -> "btn-lg-#{variant}"
      # Icon size
      {"icon", "primary"} -> "btn-icon"
      {"icon", variant} -> "btn-icon-#{variant}"
    end
  end

  @doc """
  Renders the pre-paint theme script for the root layout's `<head>`.

  It applies the saved theme (or the system preference) before first paint and
  stores the theme the `theme_switcher/1` selects, under the `sutra-ui:theme` key.

  ## Attributes

  - `nonce` - CSP nonce for the inline script. Omit it when the policy allows
    `'unsafe-inline'` scripts.

  ## Examples

      <head>
        <SutraUI.ThemeSwitcher.theme_script nonce={@csp_nonce} />
      </head>
  """
  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline script")

  def theme_script(assigns) do
    ~H"""
    <script nonce={@nonce}>
      (function() {
        var theme = localStorage.getItem('sutra-ui:theme') ||
          (window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');
        var show = function(name) { document.documentElement.classList.toggle('dark', name === 'dark'); };
        show(theme);

        window.addEventListener('sutra-ui:set-theme', function(e) {
          var name = e.detail && e.detail.theme;
          show(name);
          localStorage.setItem('sutra-ui:theme', name);
        });
        // Chosen in another tab.
        window.addEventListener('storage', function(e) {
          if (e.key === 'sutra-ui:theme') show(e.newValue);
        });
      })();
    </script>
    """
  end
end
