defmodule SutraUI.DropdownMenu do
  @moduledoc """
  A dropdown menu component that displays a list of actions or options.

  The dropdown menu provides a trigger button that opens a popover menu
  with common keyboard navigation support:

  - Click to open/close the menu
  - Arrow keys (Up/Down) for navigation
  - Home/End keys to jump to first/last item
  - Enter/Space to activate items
  - Escape to close the menu
  - Mouse hover to highlight items
  - Automatic closure when clicking outside

  ## Requirements

  - A unique `id` attribute is **required** for the JavaScript hook
  - The hook places the menu beside its trigger and keeps it on screen

  ## Examples

      # Basic dropdown menu
      <.dropdown_menu id="user-menu">
        <:trigger>Options</:trigger>
        <.dropdown_item href="/profile">Profile</.dropdown_item>
        <.dropdown_item navigate={~p"/settings"}>Settings</.dropdown_item>
        <.dropdown_separator />
        <.dropdown_item href={~p"/logout"} method="delete" variant="destructive">Logout</.dropdown_item>
      </.dropdown_menu>

      # With icons and shortcuts
      <.dropdown_menu id="file-menu">
        <:trigger>File</:trigger>
        <.dropdown_item navigate="/new" shortcut="Ctrl+N">New</.dropdown_item>
        <.dropdown_item phx-click="open" shortcut="Ctrl+O">Open</.dropdown_item>
      </.dropdown_menu>

      # With groups and labels
      <.dropdown_menu id="settings-menu">
        <:trigger>Settings</:trigger>
        <.dropdown_label>Account</.dropdown_label>
        <.dropdown_item href="/profile">Profile</.dropdown_item>
        <.dropdown_item href="/billing">Billing</.dropdown_item>
        <.dropdown_separator />
        <.dropdown_label>Danger Zone</.dropdown_label>
        <.dropdown_item phx-click="delete_account" variant="destructive">Delete Account</.dropdown_item>
      </.dropdown_menu>

      # With disabled items
      <.dropdown_menu id="edit-menu">
        <:trigger>Edit</:trigger>
        <.dropdown_item phx-click="cut">Cut</.dropdown_item>
        <.dropdown_item phx-click="copy">Copy</.dropdown_item>
        <.dropdown_item disabled>Paste</.dropdown_item>
      </.dropdown_menu>

      # Custom positioning
      <.dropdown_menu id="actions-menu" side="top" align="end">
        <:trigger>Actions</:trigger>
        <.dropdown_item phx-click="action1">Action 1</.dropdown_item>
        <.dropdown_item phx-click="action2">Action 2</.dropdown_item>
      </.dropdown_menu>

  ## Accessibility

  - The trigger button has `aria-haspopup="menu"` and `aria-expanded` attributes
  - The menu has `role="menu"` and is referenced by `aria-controls`
  - Menu items have `role="menuitem"`
  - The active item is tracked via `aria-activedescendant`
  - Disabled items have `aria-disabled="true"`
  - Keyboard navigation follows the common WAI-ARIA menu interactions
  """

  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook

  @doc """
  Renders a dropdown menu component.

  ## Attributes

  - `id` - Required. Unique identifier for the dropdown (needed for JS hook)
  - `side` - Which side the dropdown opens on. Values: `top`, `bottom`, `left`, `right`. Default: `bottom`
  - `align` - Alignment relative to trigger. Values: `start`, `center`, `end`. Default: `start`
  - `class` - Additional CSS classes for the container
  - `trigger_class` - Additional CSS classes for the trigger button
  - `menu_class` - Additional CSS classes for the menu
  - `chevron` - Show the chevron beside the trigger content. Default: `true`. Pass `false`
    for an icon-only trigger (a trigger whose only content is an icon and an `sr-only`
    label also hides it through CSS)

  ## Slots

  - `trigger` - Required. Content for the trigger button
  - `inner_block` - Required. Menu content (use `dropdown_item/1`,
    `dropdown_separator/1`, and `dropdown_label/1`)
  """
  attr(:id, :string, required: true, doc: "Unique identifier (required for hook)")
  attr(:class, :any, default: nil, doc: "Additional CSS classes for the container")

  attr(:side, :string,
    default: "bottom",
    values: ~w(top bottom left right),
    doc: "Popover position relative to trigger"
  )

  attr(:align, :string,
    default: "start",
    values: ~w(start end center),
    doc: "Popover alignment"
  )

  attr(:trigger_class, :any,
    default: nil,
    doc: "Additional CSS classes for the trigger button"
  )

  attr(:menu_class, :any, default: nil, doc: "Additional CSS classes for the menu")

  attr(:chevron, :boolean,
    default: true,
    doc: "Show the chevron beside the trigger content (false for icon-only triggers)"
  )

  attr(:rest, :global, doc: "Additional HTML attributes for the container")

  slot(:trigger, required: true, doc: "Content for the trigger button")
  slot(:inner_block, required: true, doc: "Menu items and content")

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  def dropdown_menu(assigns) do
    ~H"""
    <div
      id={@id}
      class={["dropdown-menu", @class]}
      phx-hook=".DropdownMenu"
      {@rest}
    >
      <button
        type="button"
        id={"#{@id}-trigger"}
        class={["dropdown-menu-trigger", @trigger_class]}
        aria-haspopup="menu"
        aria-controls={"#{@id}-menu"}
        aria-expanded="false"
      >
        {render_slot(@trigger)}
        <svg
          :if={@chevron}
          xmlns="http://www.w3.org/2000/svg"
          width="24"
          height="24"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
          stroke-linecap="round"
          stroke-linejoin="round"
          class="dropdown-menu-chevron size-4"
          aria-hidden="true"
        >
          <path d="m6 9 6 6 6-6" />
        </svg>
      </button>
      <div
        id={"#{@id}-popover"}
        data-popover
        data-side={@side}
        data-align={@align}
        class="dropdown-menu-popover"
        aria-hidden="true"
      >
        <div
          role="menu"
          id={"#{@id}-menu"}
          class={["dropdown-menu-content", @menu_class]}
          aria-labelledby={"#{@id}-trigger"}
        >
          {render_slot(@inner_block)}
        </div>
      </div>
    </div>

    <script :type={ColocatedHook} name=".DropdownMenu" runtime nonce={@nonce}>
      {
        mounted() {
          this.initDropdownMenu();
        },

        updated() {
          this.updateMenuItems();
          this.refit();
        },

        destroyed() {
          this.fitObserver?.disconnect();
          window.removeEventListener('resize', this.resizeHandler);
          window.removeEventListener('scroll', this.scrollHandler, { capture: true });
          cancelAnimationFrame(this.scrollFrame);
          if (this.documentClickHandler) {
            document.removeEventListener('click', this.documentClickHandler);
          }
          if (this.popoverEventHandler) {
            document.removeEventListener('sutra-ui:popover', this.popoverEventHandler);
          }
          this.trigger?.removeEventListener('click', this.triggerClickHandler);
          this.el.removeEventListener('keydown', this.keydownHandler);
          this.menu?.removeEventListener('mousemove', this.mouseMoveHandler);
          this.menu?.removeEventListener('mouseleave', this.mouseLeaveHandler);
          this.menu?.removeEventListener('click', this.menuClickHandler);
        },

        initDropdownMenu() {
          this.trigger = this.el.querySelector(':scope > button');
          this.popover = this.el.querySelector(':scope > [data-popover]');
          this.menu = this.popover?.querySelector('[role="menu"]');

          if (!this.trigger || !this.menu || !this.popover) {
            console.error('Dropdown menu initialization failed', this.el);
            return;
          }

          this.wantedSide = this.popover.getAttribute('data-side');
          this.menuItems = [];
          this.activeIndex = -1;

          this.triggerClickHandler = () => this.handleTriggerClick();
          this.keydownHandler = (e) => this.handleKeydown(e);
          this.mouseMoveHandler = (e) => this.handleMouseMove(e);
          this.mouseLeaveHandler = () => this.handleMouseLeave();
          this.menuClickHandler = (e) => this.handleMenuClick(e);

          this.trigger.addEventListener('click', this.triggerClickHandler);
          this.el.addEventListener('keydown', this.keydownHandler);
          this.menu.addEventListener('mousemove', this.mouseMoveHandler);
          this.menu.addEventListener('mouseleave', this.mouseLeaveHandler);
          this.menu.addEventListener('click', this.menuClickHandler);

          this.documentClickHandler = (event) => {
            if (!this.el.contains(event.target)) {
              this.closePopover();
            }
          };
          document.addEventListener('click', this.documentClickHandler);

          this.popoverEventHandler = (event) => {
            if (event.detail.source !== this.el) {
              this.closePopover(false);
            }
          };
          document.addEventListener('sutra-ui:popover', this.popoverEventHandler);

          // Fit the menu inside the viewport each time it opens (and when the window changes).
          this.fitObserver = new MutationObserver(() => {
            this.refit();
          });
          this.fitObserver.observe(this.popover, { attributes: true, attributeFilter: ['aria-hidden'] });
          this.resizeHandler = () => {
            this.refit();
          };
          window.addEventListener('resize', this.resizeHandler);
          // The menu is fixed: follow the trigger when the page or a scrolling ancestor moves.
          this.scrollHandler = (e) => {
            if (!this.isOpen() || this.popover.contains(e.target)) return;
            cancelAnimationFrame(this.scrollFrame);
            this.scrollFrame = requestAnimationFrame(() => this.refit());
          };
          window.addEventListener('scroll', this.scrollHandler, { capture: true, passive: true });
        },

        isOpen() {
          return this.trigger?.getAttribute('aria-expanded') === 'true';
        },

        // Re-place the open menu; close it when its trigger has scrolled out of view.
        refit() {
          if (this.isOpen() && !this.fit(this.popover, this.trigger, this.wantedSide)) this.closePopover(false);
        },

        // fit:start (the same code is in popover.ex and dropdown_menu.ex; a test keeps them equal)
        // Place the open card with position: fixed from the trigger's rectangle, so a scrolling or
        // overflow-hidden ancestor cannot clip it; flip, shift and cap it to stay on screen.
        // Returns false when the trigger has scrolled out of view. CSSOM only, never a style
        // attribute.
        fit(content, trigger, wanted) {
          if (!content || !trigger) return false;
          const margin = 8;
          const gap = 4;
          const vw = document.documentElement.clientWidth;
          const vh = document.documentElement.clientHeight;
          const t = trigger.getBoundingClientRect();
          const scrolled = content.scrollTop;

          // The visible part of the trigger: the viewport minus what scrolling ancestors clip.
          let clip = { left: 0, top: 0, right: vw, bottom: vh };
          for (let p = trigger.parentElement; p && p !== document.body && p !== document.documentElement; p = p.parentElement) {
            const cs = getComputedStyle(p);
            if (cs.overflowX === 'visible' && cs.overflowY === 'visible') continue;
            const r = p.getBoundingClientRect();
            clip = { left: Math.max(clip.left, r.left), top: Math.max(clip.top, r.top), right: Math.min(clip.right, r.right), bottom: Math.min(clip.bottom, r.bottom) };
          }
          const visible = t.right > clip.left && t.left < clip.right && t.bottom > clip.top && t.top < clip.bottom;

          content.style.position = 'fixed';
          content.style.margin = '0px';
          content.style.translate = 'none';
          content.style.right = 'auto';
          content.style.bottom = 'auto';
          content.style.left = '0px';
          content.style.top = '0px';
          content.style.transitionProperty = 'opacity, scale, display, visibility';
          content.style.minWidth = t.width + 'px';
          content.style.maxWidth = (vw - 2 * margin) + 'px';
          content.style.maxHeight = '';
          if (wanted && wanted !== 'auto') content.setAttribute('data-side', wanted);

          let w = content.offsetWidth;
          const h = content.offsetHeight;
          const below = vh - margin - t.bottom - gap;
          const above = t.top - gap - margin;
          let side = content.getAttribute('data-side') || 'bottom';
          if (side === 'bottom' && h > below && (h <= above || above > below)) side = 'top';
          else if (side === 'top' && h > above && (h <= below || below > above)) side = 'bottom';
          else if (side === 'right' && t.right + gap + w > vw - margin && t.left - gap - w >= margin) side = 'left';
          else if (side === 'left' && t.left - gap - w < margin && t.right + gap + w <= vw - margin) side = 'right';
          content.setAttribute('data-side', side);

          const align = content.getAttribute('data-align') || 'start';
          let left;
          let top;
          if (side === 'bottom' || side === 'top') {
            const room = content.hasAttribute('data-whole') ? vh - 2 * margin : Math.max(side === 'bottom' ? below : above, 120);
            content.style.maxHeight = room + 'px';
            w = content.offsetWidth;
            left = align === 'end' ? t.right - w : align === 'center' ? t.left + (t.width - w) / 2 : t.left;
            top = side === 'bottom' ? t.bottom + gap : t.top - gap - Math.min(h, room);
            top = Math.max(margin, Math.min(top, vh - margin - Math.min(h, room)));
          } else {
            left = side === 'right' ? t.right + gap : t.left - gap - w;
            top = align === 'end' ? t.bottom - h : align === 'center' ? t.top + (t.height - h) / 2 : t.top;
            top = Math.max(margin, Math.min(top, vh - margin - h));
          }
          left = Math.max(margin, Math.min(left, vw - margin - w));
          content.style.left = left + 'px';
          content.style.top = top + 'px';

          // An ancestor with a transform makes `fixed` relative to itself: measure and correct. The
          // box's own open animation scales it around its centre, which is allowed for.
          const r = content.getBoundingClientRect();
          const dx = r.left - (left + (content.offsetWidth - r.width) / 2);
          const dy = r.top - (top + (content.offsetHeight - r.height) / 2);
          if (Math.abs(dx) > 0.5) content.style.left = (left - dx) + 'px';
          if (Math.abs(dy) > 0.5) content.style.top = (top - dy) + 'px';
          content.scrollTop = scrolled;
          return visible;
        },
        // fit:end

        updateMenuItems() {
          if (!this.menu) return;
          this.menuItems = Array.from(
            this.menu.querySelectorAll('[role^="menuitem"]')
          ).filter(item => item.getAttribute('aria-disabled') !== 'true');
        },

        closePopover(focusOnTrigger = true) {
          if (this.trigger.getAttribute('aria-expanded') === 'false') return;
          // Through LiveView's JS so a patch keeps the state (plain attributes are reset).
          this.js().setAttribute(this.trigger, 'aria-expanded', 'false');
          this.trigger.removeAttribute('aria-activedescendant');
          this.js().setAttribute(this.popover, 'aria-hidden', 'true');

          if (focusOnTrigger) {
            this.trigger.focus();
          }

          this.setActiveItem(-1);
        },

        openPopover(initialSelection = false) {
          document.dispatchEvent(new CustomEvent('sutra-ui:popover', {
            detail: { source: this.el }
          }));

          this.js().setAttribute(this.trigger, 'aria-expanded', 'true');
          this.js().setAttribute(this.popover, 'aria-hidden', 'false');
          this.updateMenuItems();

          if (this.menuItems.length > 0 && initialSelection) {
            if (initialSelection === 'first') {
              this.setActiveItem(0);
            } else if (initialSelection === 'last') {
              this.setActiveItem(this.menuItems.length - 1);
            }
          }
        },

        setActiveItem(index) {
          if (this.activeIndex > -1 && this.menuItems[this.activeIndex]) {
            this.menuItems[this.activeIndex].classList.remove('active');
          }
          this.activeIndex = index;
          if (this.activeIndex > -1 && this.menuItems[this.activeIndex]) {
            const activeItem = this.menuItems[this.activeIndex];
            activeItem.classList.add('active');
            if (activeItem.id) {
              this.trigger.setAttribute('aria-activedescendant', activeItem.id);
            }
          } else {
            this.trigger.removeAttribute('aria-activedescendant');
          }
        },

        handleTriggerClick() {
          const isExpanded = this.trigger.getAttribute('aria-expanded') === 'true';
          if (isExpanded) {
            this.closePopover();
          } else {
            this.openPopover(false);
          }
        },

        handleKeydown(event) {
          const isExpanded = this.trigger.getAttribute('aria-expanded') === 'true';

          if (event.key === 'Escape') {
            if (isExpanded) {
              // A dialog around it hears the next Escape, not this one.
              event.stopPropagation();
              this.closePopover();
            }
            return;
          }

          if (!isExpanded) {
            if (['Enter', ' '].includes(event.key)) {
              event.preventDefault();
              this.openPopover(false);
            } else if (event.key === 'ArrowDown') {
              event.preventDefault();
              this.openPopover('first');
            } else if (event.key === 'ArrowUp') {
              event.preventDefault();
              this.openPopover('last');
            }
            return;
          }

          // On to what comes next: the menu does not stay open behind.
          if (event.key === 'Tab') {
            this.closePopover(false);
            return;
          }

          if (this.menuItems.length === 0) return;

          let nextIndex = this.activeIndex;

          switch (event.key) {
            case 'ArrowDown':
              event.preventDefault();
              nextIndex = this.activeIndex === -1 ? 0 : Math.min(this.activeIndex + 1, this.menuItems.length - 1);
              break;
            case 'ArrowUp':
              event.preventDefault();
              nextIndex = this.activeIndex === -1 ? this.menuItems.length - 1 : Math.max(this.activeIndex - 1, 0);
              break;
            case 'Home':
              event.preventDefault();
              nextIndex = 0;
              break;
            case 'End':
              event.preventDefault();
              nextIndex = this.menuItems.length - 1;
              break;
            case 'Enter':
            case ' ':
              event.preventDefault();
              if (this.activeIndex > -1) {
                const item = this.menuItems[this.activeIndex];
                const clickable = item.querySelector('a, button') || item;
                clickable.click();
              }
              this.closePopover();
              return;
          }

          if (nextIndex !== this.activeIndex) {
            this.setActiveItem(nextIndex);
          }
        },

        handleMouseMove(event) {
          const menuItem = event.target.closest('[role^="menuitem"]');
          if (menuItem && this.menuItems.includes(menuItem)) {
            const index = this.menuItems.indexOf(menuItem);
            if (index !== this.activeIndex) {
              this.setActiveItem(index);
            }
          }
        },

        handleMouseLeave() {
          this.setActiveItem(-1);
        },

        handleMenuClick(event) {
          const item = event.target.closest('[role^="menuitem"]');
          if (!item || item.getAttribute('aria-disabled') === 'true') return;
          // A link inside the item is smaller than the item: a click beside its text counts too.
          const inner = item.querySelector('a, button');
          if (inner && !inner.contains(event.target)) inner.click();
          this.closePopover();
        }
      }
    </script>
    """
  end

  @doc """
  Renders a menu item wrapper.

  The inner content can be any element - `<a>`, `<button>`, `<.link>`, etc.

  ## Attributes

  - `variant` - Visual variant. Values: `default`, `destructive`. Default: `default`
  - `disabled` - Whether the item is disabled. Default: `false`
  - `shortcut` - Keyboard shortcut to display (e.g., "Ctrl+N")
  - `class` - Additional CSS classes

  ## Examples

      <.dropdown_item href="/profile">Profile</.dropdown_item>
      <.dropdown_item shortcut="Ctrl+S"><button phx-click="save">Save</button></.dropdown_item>
      <.dropdown_item phx-click="delete" variant="destructive">Delete</.dropdown_item>
      <.dropdown_item disabled>Unavailable</.dropdown_item>
  """
  attr(:navigate, :string, default: nil, doc: "LiveView navigate path; the item is a link")
  attr(:patch, :string, default: nil, doc: "LiveView patch path; the item is a link")
  attr(:href, :string, default: nil, doc: "URL; the item is a link")
  attr(:variant, :string, default: "default", values: ~w(default destructive))
  attr(:disabled, :boolean, default: false)
  attr(:shortcut, :string, default: nil, doc: "Keyboard shortcut to display")
  attr(:class, :any, default: nil)

  attr(:rest, :global,
    include: ~w(method csrf_token replace target rel download),
    doc: "Such as `phx-click`, or `method` with `href`"
  )

  slot(:inner_block, required: true)

  def dropdown_item(assigns) do
    assigns =
      assign(assigns,
        classes: [
          "dropdown-menu-item",
          assigns.variant == "destructive" && "dropdown-menu-item-destructive",
          assigns.disabled && "dropdown-menu-item-disabled",
          assigns.class
        ],
        link?: !assigns.disabled && (assigns.navigate || assigns.patch || assigns.href) != nil,
        rest: if(assigns.disabled, do: Map.delete(assigns.rest, :"phx-click"), else: assigns.rest)
      )

    ~H"""
    <.link
      :if={@link?}
      navigate={@navigate}
      patch={@patch}
      href={@href}
      role="menuitem"
      tabindex="-1"
      class={@classes}
      {@rest}
    >
      <.item_content shortcut={@shortcut}>{render_slot(@inner_block)}</.item_content>
    </.link>
    <div
      :if={!@link?}
      role="menuitem"
      class={@classes}
      aria-disabled={@disabled && "true"}
      {@rest}
    >
      <.item_content shortcut={@shortcut}>{render_slot(@inner_block)}</.item_content>
    </div>
    """
  end

  defp item_content(assigns) do
    ~H"""
    <span class="dropdown-menu-item-content">
      {render_slot(@inner_block)}
    </span>
    <kbd :if={@shortcut} class="dropdown-menu-shortcut">{@shortcut}</kbd>
    """
  end

  @doc """
  Renders a separator between menu items.

  ## Examples

      <.dropdown_item href="/profile">Profile</.dropdown_item>
      <.dropdown_separator />
      <.dropdown_item href="/logout">Logout</.dropdown_item>
  """
  attr(:class, :any, default: nil)

  def dropdown_separator(assigns) do
    ~H"""
    <div role="separator" class={["dropdown-menu-separator", @class]}></div>
    """
  end

  @doc """
  Renders a non-interactive label for a group of items.

  ## Examples

      <.dropdown_label>Account</.dropdown_label>
      <.dropdown_item href="/profile">Profile</.dropdown_item>
      <.dropdown_item href="/settings">Settings</.dropdown_item>
  """
  attr(:class, :any, default: nil)

  slot(:inner_block, required: true)

  def dropdown_label(assigns) do
    ~H"""
    <div class={["dropdown-menu-label", @class]}>
      {render_slot(@inner_block)}
    </div>
    """
  end
end
