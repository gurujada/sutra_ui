defmodule SutraUI.Drawer do
  @moduledoc """
  Navigation that slides in over the page, from any side.

  It opens with `drawer_trigger/1` and closes with Escape, a click outside, or, on a phone, a
  pick. It is always an overlay: for a sidebar that stays beside the content, lay one out
  yourself and use the drawer below that width.

  ## Examples

  Basic drawer with trigger button:

  ```heex
  <.drawer_trigger for="main-drawer" />
  <.drawer id="main-drawer">
    <.drawer_group>
      <.drawer_item navigate="/">Home</.drawer_item>
      <.drawer_item navigate="/dashboard">Dashboard</.drawer_item>
    </.drawer_group>
  </.drawer>
  ```

  Open at first on wide screens:

  ```heex
  <.drawer_trigger for="app-drawer" />
  <.drawer id="app-drawer" side="left" open>
    <:header>
      <div class="flex items-center gap-2 p-2">
        <img src="/logo.svg" alt="Logo" class="w-8 h-8" />
        <span class="font-semibold">My App</span>
      </div>
    </:header>

    <.drawer_group label="Main">
      <.drawer_item navigate="/">Home</.drawer_item>
      <.drawer_item navigate="/dashboard">Dashboard</.drawer_item>
    </.drawer_group>

    <:footer>
      <.drawer_item navigate="/settings">Settings</.drawer_item>
    </:footer>
  </.drawer>
  ```

  Drawer with collapsible sections:

  ```heex
  <.drawer_trigger for="nav-drawer" />
  <.drawer id="nav-drawer">
    <.drawer_group label="Navigation">
      <.drawer_item navigate="/">Overview</.drawer_item>

      <.drawer_submenu label="Projects" open>
        <.drawer_item navigate="/projects/active">Active</.drawer_item>
        <.drawer_item navigate="/projects/archived">Archived</.drawer_item>
      </.drawer_submenu>

      <.drawer_item navigate="/team">Team</.drawer_item>
    </.drawer_group>
  </.drawer>
  ```

  Right-side drawer with custom trigger:

  ```heex
  <.drawer_trigger for="filter-drawer" variant="outline">
    <span>Toggle Filters</span>
  </.drawer_trigger>
  <.drawer id="filter-drawer" side="right">
    <.drawer_group label="Filters">
      <p>Filter options here...</p>
    </.drawer_group>
  </.drawer>
  ```

  ## Programmatic Control

  You can control the drawer state from JavaScript using custom events:

      // Toggle drawer
      document.dispatchEvent(new CustomEvent('sutra-ui:drawer', {
        detail: { id: 'main-drawer' }
      }));

      // Open drawer
      document.dispatchEvent(new CustomEvent('sutra-ui:drawer', {
        detail: { id: 'main-drawer', action: 'open' }
      }));

      // Close drawer
      document.dispatchEvent(new CustomEvent('sutra-ui:drawer', {
        detail: { id: 'main-drawer', action: 'close' }
      }));

  ## Good to know

  - The link of the page you are on gets `aria-current="page"` by itself. Set `current` for a
    section (`/users` while on `/users/1`), or `data-ignore-current` to leave a link out
  - `data-keep-mobile-drawer-open` on a link or button keeps the drawer open after a tap
  - Focus moves into the drawer and back to its trigger. While closed it is `inert`

  ## CSS Variables

  The drawer uses these CSS variables:
  - `--drawer-width`: Desktop drawer width (default: 18rem)
  - `--drawer-mobile-width`: Mobile drawer width (default: 20rem)

  Its colours are the theme's `--sidebar`, `--sidebar-foreground`, `--sidebar-accent` and
  `--sidebar-border`.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook

  @doc """
  Renders a drawer navigation component.

  ## Attributes

  - `id` (required) - Unique identifier for the drawer (required for hook)
  - `side` - Which side to position the drawer ("left", "right", "top", or "bottom"; default: "left")
  - `open` - Initial open state for desktop (default: false)
  - `mobile_open` - Initial open state for mobile (default: false)
  - `breakpoint` - Pixel width for mobile breakpoint (default: 768)
  - `label` - ARIA label for navigation (default: "Drawer navigation")
  - `class` - Additional CSS classes for the aside container

  ## Slots

  - `header` - Optional header content (rendered in nav > header)
  - `footer` - Optional footer content (rendered in nav > footer)
  - `inner_block` (required) - Main drawer content (rendered in nav > section)

  ## Toggle Button

  Use `drawer_trigger/1` to create a toggle button for the drawer:

      <.drawer_trigger for="my-drawer" />
      <.drawer id="my-drawer">
        <!-- drawer content -->
      </.drawer>
  """
  attr(:id, :string, required: true, doc: "Unique identifier for the drawer (required for hook)")

  attr(:side, :string,
    default: "left",
    values: ["left", "right", "top", "bottom"],
    doc: "Which side to position the drawer"
  )

  attr(:open, :boolean, default: false, doc: "Initial open state for desktop")
  attr(:mobile_open, :boolean, default: false, doc: "Initial open state for mobile")
  attr(:breakpoint, :integer, default: 768, doc: "Pixel width for mobile breakpoint")

  attr(:label, :string,
    default: nil,
    doc: "ARIA label for navigation (default \"Drawer navigation\")"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  slot(:header, doc: "Optional header content")
  slot(:footer, doc: "Optional footer content")
  slot(:inner_block, required: true, doc: "Main drawer content")

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  def drawer(assigns) do
    ~H"""
    <div
      id={@id}
      class={["drawer", @class]}
      data-side={@side}
      aria-hidden={to_string(!@open)}
      data-initial-open={to_string(@open)}
      data-initial-mobile-open={to_string(@mobile_open)}
      data-breakpoint={@breakpoint}
      phx-hook=".Drawer"
    >
      <div class="drawer-backdrop" aria-hidden="true"></div>
      <aside inert={!@open}>
        <nav aria-label={@label || SutraUI.Labels.get(:drawer)}>
          <header>
            {if @header != [], do: render_slot(@header), else: @label}
            <button
              type="button"
              class="drawer-close"
              data-drawer-close
              aria-label={SutraUI.Labels.get(:close)}
            >
              <svg
                xmlns="http://www.w3.org/2000/svg"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
                stroke-linejoin="round"
                aria-hidden="true"
              >
                <path d="M18 6 6 18" /><path d="m6 6 12 12" />
              </svg>
            </button>
          </header>

          <section>
            {render_slot(@inner_block)}
          </section>

          <footer :if={@footer != []}>
            {render_slot(@footer)}
          </footer>
        </nav>
      </aside>
    </div>

    <script :type={ColocatedHook} name=".Drawer" runtime nonce={@nonce}>
      {
        mounted() {
          this.initializeDrawer();
        },

        updated() {
          // The server's `open` counts when it changes; otherwise a patch leaves the state alone.
          if (this.el.dataset.initialOpen !== this.serverOpen) {
            this.serverOpen = this.el.dataset.initialOpen;
            this.setState(this.serverOpen === 'true');
          }
          this.updateState();
          this.updateCurrentPageLinks();
        },

        destroyed() {
          // Clean up event listeners
          window.removeEventListener('popstate', this.updateCurrentPageLinksHandler);
          window.removeEventListener('phx:navigate', this.updateCurrentPageLinksHandler);
          document.removeEventListener('keydown', this.keydownHandler);
          window.removeEventListener('sutra-ui:locationchange', this.updateCurrentPageLinksHandler);
          document.removeEventListener('sutra-ui:drawer', this.drawerEventHandler);
          document.removeEventListener('click', this.handleClickOutside);
          this.backdrop?.removeEventListener('click', this.backdropClickHandler);
          this.aside?.removeEventListener('click', this.asideClickHandler);
        },

        initializeDrawer() {
          const initialOpen = this.el.dataset.initialOpen !== 'false';
          const initialMobileOpen = this.el.dataset.initialMobileOpen === 'true';
          const breakpoint = parseInt(this.el.dataset.breakpoint) || 768;

          // Determine initial state based on screen size
          this.serverOpen = this.el.dataset.initialOpen;
          this.open = breakpoint > 0
            ? (window.innerWidth >= breakpoint ? initialOpen : initialMobileOpen)
            : initialOpen;

          this.breakpoint = breakpoint;
          this.drawerId = this.el.id;
          this.marked = new Set();
          this.backdrop = this.el.querySelector('.drawer-backdrop');
          this.aside = this.el.querySelector('aside');

          // Bind event handlers
          this.updateCurrentPageLinksHandler = () => this.updateCurrentPageLinks();
          this.drawerEventHandler = (event) => this.handleDrawerEvent(event);
          this.backdropClickHandler = () => this.setState(false);
          this.asideClickHandler = (event) => this.handleAsideClick(event);

          // Listen for navigation events to update current page links
          window.addEventListener('popstate', this.updateCurrentPageLinksHandler);
          window.addEventListener('phx:navigate', this.updateCurrentPageLinksHandler);
          window.addEventListener('sutra-ui:locationchange', this.updateCurrentPageLinksHandler);

          // The page behind does not scroll; what scrolls in here still does, to its end.
          this.wheel = (e) => {
            if (e.ctrlKey) return;
            for (let n = e.target; n && n !== this.el; n = n.parentElement) {
              const room = e.deltaY < 0 ? n.scrollTop > 0 : n.scrollTop + n.clientHeight < n.scrollHeight - 1;
              if (room && /auto|scroll/.test(getComputedStyle(n).overflowY)) return;
            }
            e.preventDefault();
          };
          this.el.addEventListener('wheel', this.wheel, { passive: false });

          // Listen for programmatic control events
          document.addEventListener('sutra-ui:drawer', this.drawerEventHandler);

          // Handle clicks on backdrop to close
          if (this.backdrop) {
            this.backdrop.addEventListener('click', this.backdropClickHandler);
          }

          // Handle clicks on links to close on mobile
          this.aside.addEventListener('click', this.asideClickHandler);

          this.keydownHandler = (event) => {
            if (event.key === 'Escape' && this.open) {
              event.stopPropagation();
              this.setState(false);
            }
          };
          document.addEventListener('keydown', this.keydownHandler);

          // Handle clicks outside drawer to close
          this.handleClickOutside = (event) => {
            if (this.open && !this.aside.contains(event.target) && !event.target.closest('.drawer-trigger')) {
              this.setState(false);
            }
          };
          document.addEventListener('click', this.handleClickOutside);

          // Initialize state
          this.updateState();
          this.updateCurrentPageLinks();

          // Mark as initialized
          this.el.dataset.drawerInitialized = true;
          this.el.dispatchEvent(new CustomEvent('sutra-ui:initialized'));
        },

        handleDrawerEvent(event) {
          // Ignore events for other drawers
          if (event.detail?.id && event.detail.id !== this.drawerId) return;

          switch (event.detail?.action) {
            case 'open':
              this.setState(true);
              break;
            case 'close':
              this.setState(false);
              break;
            default:
              this.setState(!this.open);
              break;
          }
        },

        handleAsideClick(event) {
          const target = event.target;
          if (target.closest('[data-drawer-close]')) {
            this.setState(false);
            return;
          }
          const isMobile = window.innerWidth < this.breakpoint;

          // On mobile, close drawer when clicking links or buttons (unless marked to keep open)
          if (isMobile && target.closest('a, button') && !target.closest('[data-keep-mobile-drawer-open]')) {
            this.setState(false);
          }
        },

        // Marks the link of the page we are on. A `current` the server set (the section a page
        // belongs to) stays; only a mark of our own is taken away.
        updateCurrentPageLinks() {
          const path = (url) => url.pathname.replace(/\/$/, '');
          this.el.querySelectorAll('a[href]').forEach((link) => {
            if (link.hasAttribute('data-ignore-current') || link.getAttribute('href').startsWith('#')) return;
            if (path(new URL(link.href)) === path(window.location)) {
              if (!link.hasAttribute('aria-current')) this.marked.add(link);
              link.setAttribute('aria-current', 'page');
            } else if (this.marked.delete(link)) {
              link.removeAttribute('aria-current');
            }
          });
        },

        setState(state) {
          if (state === this.open) return;
          this.open = state;
          const active = document.activeElement;
          if (state) this.opener = active;
          const focusWasInside = this.aside.contains(active) || active === document.body;
          this.updateState();

          // Into the drawer when it opens, back to what opened it when it closes.
          // Not onto the close button: the first thing to do in it.
          if (state) {
            const first = 'a[href], button, input, select, textarea, summary';
            (this.aside.querySelector(`section :is(${first})`) || this.aside.querySelector(first))?.focus();
          }
          else if (focusWasInside && this.opener?.isConnected) this.opener.focus();
        },

        updateState() {
          this.el.setAttribute('aria-hidden', !this.open);
          if (this.open) {
            this.aside.removeAttribute('inert');
          } else {
            this.aside.setAttribute('inert', '');
          }
          document.querySelectorAll(`.drawer-trigger[data-for="${CSS.escape(this.drawerId)}"]`).forEach(trigger => {
            trigger.setAttribute('aria-expanded', String(this.open));
          });
        }
      }
    </script>
    """
  end

  @doc """
  Renders a drawer group with an optional label/heading.

  ## Attributes

  - `label` - Optional heading text for the group
  - `class` - Additional CSS classes

  ## Examples

      <.drawer_group label="Navigation">
        <.drawer_item navigate="/">Home</.drawer_item>
        <.drawer_item navigate="/about">About</.drawer_item>
      </.drawer_group>

      <.drawer_group>
        <.drawer_item navigate="/settings">Settings</.drawer_item>
      </.drawer_group>
  """
  attr(:label, :string, default: nil, doc: "Optional heading for the group")
  attr(:class, :any, default: nil, doc: "Additional CSS classes")
  slot(:inner_block, required: true)

  def drawer_group(assigns) do
    ~H"""
    <div role="group" class={@class}>
      <h3 :if={@label}>{@label}</h3>
      <ul>
        {render_slot(@inner_block)}
      </ul>
    </div>
    """
  end

  @doc """
  Renders a drawer navigation item (link).

  ## Attributes

  - `navigate`, `patch` or `href` - Where it goes
  - `variant` - Visual variant ("default" or "outline")
  - `size` - Size variant ("default", "sm", or "lg")
  - `current` - Whether this is the current page
  - `class` - Additional CSS classes
  - `rest` - Additional HTML attributes

  ## Examples

      <.drawer_item navigate="/">Home</.drawer_item>

      <.drawer_item navigate="/dashboard" variant="outline">
        Dashboard
      </.drawer_item>

      <.drawer_item navigate="/settings" current>
        Settings
      </.drawer_item>

      <.drawer_item navigate="/profile" size="sm">
        Profile
      </.drawer_item>
  """
  attr(:navigate, :string, default: nil, doc: "LiveView navigate path")
  attr(:patch, :string, default: nil, doc: "LiveView patch path")
  attr(:href, :string, default: nil, doc: "URL; loads the page anew")

  attr(:variant, :string,
    default: "default",
    values: ["default", "outline"],
    doc: "Visual variant"
  )

  attr(:size, :string, default: "default", values: ["default", "sm", "lg"], doc: "Size variant")
  attr(:current, :boolean, default: false, doc: "Whether this is the current page")
  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global,
    include: ~w(target rel data-ignore-current data-keep-mobile-drawer-open),
    doc: "Additional HTML attributes"
  )

  slot(:inner_block, required: true)

  def drawer_item(assigns) do
    ~H"""
    <li>
      <.link
        navigate={@navigate}
        patch={@patch}
        href={@href}
        data-variant={@variant}
        data-size={@size}
        aria-current={if @current, do: "page", else: nil}
        class={@class}
        {@rest}
      >
        <span>{render_slot(@inner_block)}</span>
      </.link>
    </li>
    """
  end

  @doc """
  Renders a collapsible drawer submenu.

  ## Attributes

  - `label` (required) - Label text for the submenu
  - `open` - Whether the submenu is initially open (default: false)
  - `class` - Additional CSS classes

  ## Examples

      <.drawer_submenu label="Projects">
        <.drawer_item navigate="/projects/active">Active</.drawer_item>
        <.drawer_item navigate="/projects/archived">Archived</.drawer_item>
      </.drawer_submenu>

      <.drawer_submenu label="Admin" open>
        <.drawer_item navigate="/admin/users">Users</.drawer_item>
        <.drawer_item navigate="/admin/settings">Settings</.drawer_item>
      </.drawer_submenu>
  """
  attr(:label, :string, required: true, doc: "Label for the submenu")
  attr(:open, :boolean, default: false, doc: "Whether the submenu is initially open")
  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  slot(:inner_block, required: true)

  def drawer_submenu(assigns) do
    ~H"""
    <li>
      <details open={@open} class={@class}>
        <summary>
          <span>{@label}</span>
        </summary>
        <ul>
          {render_slot(@inner_block)}
        </ul>
      </details>
    </li>
    """
  end

  @doc """
  Renders a separator/divider in the drawer.

  ## Examples

  <.drawer_separator />
  """
  attr(:class, :any, default: nil, doc: "Additional CSS classes")
  attr(:rest, :global, doc: "Additional HTML attributes")

  def drawer_separator(assigns) do
    ~H"""
    <hr class={@class} role="separator" {@rest} />
    """
  end

  @doc """
  Renders a button to toggle the drawer open/closed.

  ## Attributes

  - `for` (required) - The ID of the drawer to toggle
  - `variant` - Visual variant. One of `primary`, `secondary`, `destructive`, `outline`, `ghost`, `link`. Defaults to `ghost`.
  - `size` - Size variant. One of `default`, `sm`, `lg`, `icon`. Defaults to `icon`, or to `default` with words in it.
  - `class` - Additional CSS classes

  ## Examples

  # Default icon button (hamburger menu)
  <.drawer_trigger for="main-drawer" />

  # Custom variant and size
  <.drawer_trigger for="main-drawer" variant="outline" size="sm" />

  # Custom content
  <.drawer_trigger for="main-drawer" variant="primary">
    <span>Menu</span>
  </.drawer_trigger>
  """
  attr(:for, :string, required: true, doc: "ID of the drawer to toggle")

  attr(:variant, :string,
    default: "ghost",
    values: ~w(primary secondary destructive outline ghost link),
    doc: "Visual style variant"
  )

  attr(:size, :string,
    default: nil,
    values: [nil | ~w(default sm lg icon)],
    doc: "Default: `icon` for the bare icon, `default` with words in it"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global, doc: "Additional HTML attributes")

  slot(:inner_block, doc: "Custom button content (defaults to hamburger icon)")

  def drawer_trigger(assigns) do
    bare? = assigns.inner_block == []

    assigns =
      assign(assigns, bare?: bare?, size: assigns.size || if(bare?, do: "icon", else: "default"))

    ~H"""
    <button
      type="button"
      class={["drawer-trigger", drawer_trigger_class(@variant, @size), @class]}
      data-for={@for}
      aria-label={@bare? && SutraUI.Labels.get(:toggle_drawer)}
      aria-controls={@for}
      aria-expanded="false"
      phx-click={Phoenix.LiveView.JS.dispatch("sutra-ui:drawer", detail: %{id: @for})}
      {@rest}
    >
      {if @bare?, do: default_trigger_icon(), else: render_slot(@inner_block)}
    </button>
    """
  end

  defp drawer_trigger_class(variant, size) do
    [base, _extra] = SutraUI.Button.button_class(variant, size, nil)
    base
  end

  defp default_trigger_icon do
    # Hamburger icon (3 horizontal lines)
    Phoenix.HTML.raw(
      ~s(<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="lucide lucide-menu" aria-hidden="true"><line x1="4" x2="20" y1="12" y2="12"/><line x1="4" x2="20" y1="6" y2="6"/><line x1="4" x2="20" y1="18" y2="18"/></svg>)
    )
  end
end
