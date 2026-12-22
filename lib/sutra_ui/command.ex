defmodule SutraUI.Command do
  @moduledoc """
  A command menu: a searchable list you write in HEEx, in the page (`command/1`) or in a dialog
  that a button opens (`command_dialog/1`).

  ## Command menu or command palette?

  | | `command/1`, `command_dialog/1` (this module) | `command_palette/1` (`SutraUI.Commands.Palette`) |
  |---|---|---|
  | What it is | A searchable menu: a list with a search box | The app's Cmd+K |
  | Where it goes | In a page, or in a dialog a button opens | Once, in the layout |
  | Items | You write them in HEEx, with `phx-click` or links | Data: `SutraUI.Commands.Action`s, from your `SutraUI.Commands` module or a list |
  | Opens with | A button (`show_command_dialog/2`) | `mod+k`, or a button (`show_palette/2`) |
  | Search | Filters the items on the page | The same, plus searches on your server |
  | Also has | | Shortcuts, pages, arguments, confirmation, recent actions |

  To pick one of a few things in one place, use the menu. To reach anything in the app from
  anywhere, use the palette.

  ## Examples

      # Inline command menu
      <.command id="actions" placeholder="Search actions...">
        <.command_group heading="Actions">
          <.command_item id="new-file" phx-click="new_file">New File</.command_item>
          <.command_item id="open-file" phx-click="open_file">Open File</.command_item>
        </.command_group>
        <.command_separator />
        <.command_group heading="Settings">
          <.command_item id="preferences">Preferences</.command_item>
        </.command_group>
      </.command>

      # The same menu in a dialog
      <.button phx-click={show_command_dialog("go-to")}>Go to…</.button>
      <.command_dialog id="go-to">
        <.command_group heading="Navigation">
          <.command_item id="home" keywords={["index", "main"]}>Home</.command_item>
          <.command_item id="settings" keywords={["preferences", "config"]}>Settings</.command_item>
        </.command_group>
      </.command_dialog>

  ## Accessibility

  - Keyboard navigation for Arrow keys, Home/End, and Enter selection
  - Escape closes `command_dialog` (a div-based `SutraUI.Dialog`, with focus trapped inside)
  - Search/filter functionality with live updates
  - ARIA roles and attributes for combobox-style search and menu items
  - Focus management
  """

  use Phoenix.Component
  alias Phoenix.LiveView.JS
  alias Phoenix.LiveView.ColocatedHook

  @doc """
  Renders a command menu in the page.
  """
  attr(:id, :string, required: true, doc: "Unique identifier for the command")

  attr(:placeholder, :string,
    default: nil,
    doc: "Search input placeholder (default \"Type a command or search...\")"
  )

  attr(:empty_text, :string,
    default: nil,
    doc: "Text shown when no results match (default \"No results found.\")"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global, doc: "Additional HTML attributes")

  slot(:inner_block, required: true, doc: "Command items and groups")

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  def command(assigns) do
    ~H"""
    <div
      id={@id}
      class={["command", @class]}
      data-command
      data-command-initialized="true"
      phx-hook=".Command"
      {@rest}
    >
      <header>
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
          aria-hidden="true"
        >
          <circle cx="11" cy="11" r="8" /><path d="m21 21-4.3-4.3" />
        </svg>
        <input
          type="text"
          placeholder={@placeholder || SutraUI.Labels.get(:command_placeholder)}
          autocomplete="off"
          autocorrect="off"
          spellcheck="false"
          aria-autocomplete="list"
          role="combobox"
          aria-expanded="true"
          aria-controls={"#{@id}-menu"}
          aria-activedescendant=""
          phx-debounce="100"
        />
      </header>
      <div
        id={"#{@id}-menu"}
        role="menu"
        aria-label={SutraUI.Labels.get(:commands)}
        data-empty={@empty_text || SutraUI.Labels.get(:command_empty)}
      >
        {render_slot(@inner_block)}
      </div>
    </div>

    <script :type={ColocatedHook} name=".Command" runtime nonce={@nonce}>
      {
        mounted() {
          this.input = this.el.querySelector('input');
          this.menu = this.el.querySelector('[role="menu"]');
          this.items = [];
          this.activeIndex = -1;
          
          this.refreshItems();
          this.markFirst();
          
          // Search/filter
          this.searchHandler = (e) => this.handleSearch(e.target.value);
          this.keydownHandler = (e) => this.handleKeydown(e);
          this.menuClickHandler = (e) => {
            const item = e.target.closest('[role="menuitem"]');
            if (item && item.getAttribute('aria-disabled') !== 'true') {
              const index = this.getVisibleItems().indexOf(item);
              if (index > -1) this.setActiveItem(index);
            }
          };
          this.input.addEventListener('input', this.searchHandler);
          
          // Keyboard navigation
          this.input.addEventListener('keydown', this.keydownHandler);
          
          // Item click
          this.menu.addEventListener('click', this.menuClickHandler);
        },

        updated() {
          this.refreshItems();
          this.markFirst();
        },

        destroyed() {
          this.input?.removeEventListener('input', this.searchHandler);
          this.input?.removeEventListener('keydown', this.keydownHandler);
          this.menu?.removeEventListener('click', this.menuClickHandler);
        },
        
        // Enter always has something to choose. Only the class: scrolling here would move the page.
        markFirst() {
          const visible = this.getVisibleItems();
          if (visible.some((item) => item.classList.contains('active'))) return;
          this.activeIndex = visible.length ? Math.min(Math.max(this.activeIndex, 0), visible.length - 1) : -1;
          visible[this.activeIndex]?.classList.add('active');
        },

        refreshItems() {
          this.items = Array.from(this.el.querySelectorAll('[role="menuitem"]'));
        },
        
        handleSearch(query) {
          const normalizedQuery = query.toLowerCase().trim();
          
          this.items.forEach(item => {
            const text = item.textContent.toLowerCase();
            const keywords = (item.dataset.keywords || '').toLowerCase();
            const matches = !normalizedQuery || 
                           text.includes(normalizedQuery) || 
                           keywords.includes(normalizedQuery);
            
            item.setAttribute('aria-hidden', !matches);
          });
          
          // Reset active item
          this.setActiveItem(-1);
          
          // Auto-select first visible item
          const visibleItems = this.getVisibleItems();
          if (visibleItems.length > 0) {
            this.setActiveItem(0);
          }
        },
        
        getVisibleItems() {
          return this.items.filter(item => item.getAttribute('aria-hidden') !== 'true');
        },
        
        handleKeydown(e) {
          const visibleItems = this.getVisibleItems();
          if (visibleItems.length === 0) return;
          
          switch(e.key) {
            case 'ArrowDown':
              e.preventDefault();
              this.moveActive(1, visibleItems);
              break;
            case 'ArrowUp':
              e.preventDefault();
              this.moveActive(-1, visibleItems);
              break;
            case 'Home':
              e.preventDefault();
              this.setActiveItem(0, visibleItems);
              break;
            case 'End':
              e.preventDefault();
              this.setActiveItem(visibleItems.length - 1, visibleItems);
              break;
            case 'Enter':
              e.preventDefault();
              if (this.activeIndex >= 0 && visibleItems[this.activeIndex]) {
                this.selectItem(visibleItems[this.activeIndex]);
              }
              break;
            case 'Escape':
              // Let it bubble for dialog close
              break;
          }
        },
        
        moveActive(delta, visibleItems) {
          const newIndex = Math.max(0, Math.min(visibleItems.length - 1, this.activeIndex + delta));
          this.setActiveItem(newIndex, visibleItems);
        },
        
        setActiveItem(index, visibleItems = this.getVisibleItems()) {
          // Remove active class from all
          this.items.forEach(item => item.classList.remove('active'));
          
          this.activeIndex = index;
          
          if (index >= 0 && visibleItems[index]) {
            const item = visibleItems[index];
            item.classList.add('active');
            item.scrollIntoView({ block: 'nearest' });
            if (item.id) {
              this.input.setAttribute('aria-activedescendant', item.id);
            } else {
              this.input.removeAttribute('aria-activedescendant');
            }
          } else {
            this.input.removeAttribute('aria-activedescendant');
          }
        },
        
        selectItem(item) {
          if (item.hasAttribute('aria-disabled') && item.getAttribute('aria-disabled') === 'true') {
            return;
          }
          
          // Trigger click event for phx-click handlers
          item.click();
        }
      }
    </script>
    """
  end

  @doc """
  Renders the command menu in a dialog, on the div-based `SutraUI.Dialog`, so it shows
  in a screen share. Open and close it with `show_command_dialog/2` and `hide_command_dialog/2`.

  It has no shortcut of its own. For the app's Cmd+K, use `SutraUI.Commands.Palette`.
  """
  attr(:id, :string, required: true, doc: "Unique identifier for the command dialog")
  attr(:show, :boolean, default: false, doc: "Whether the dialog starts open")

  attr(:placeholder, :string,
    default: nil,
    doc: "Search input placeholder (default \"Type a command or search...\")"
  )

  attr(:empty_text, :string,
    default: nil,
    doc: "Text shown when no results match (default \"No results found.\")"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global, doc: "Additional HTML attributes")

  slot(:inner_block, required: true, doc: "Command items and groups")

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  def command_dialog(assigns) do
    ~H"""
    <SutraUI.Dialog.dialog
      id={@id}
      show={@show}
      class={Enum.join(["command-dialog", @class], " ")}
      {@rest}
    >
      <.command
        id={"#{@id}-command"}
        placeholder={@placeholder}
        empty_text={@empty_text}
        nonce={@nonce}
      >
        {render_slot(@inner_block)}
      </.command>
    </SutraUI.Dialog.dialog>
    """
  end

  @doc """
  Renders a command item.
  """
  attr(:id, :string, required: true, doc: "Unique identifier for the item")
  attr(:keywords, :list, default: [], doc: "Additional search keywords")
  attr(:disabled, :boolean, default: false, doc: "Whether the item is disabled")
  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global,
    include: ~w(phx-click phx-value-id),
    doc: "Additional HTML attributes"
  )

  slot(:inner_block, required: true, doc: "The item content")

  def command_item(assigns) do
    keywords = Enum.join(assigns.keywords, " ")
    assigns = assign(assigns, :keywords_str, keywords)

    ~H"""
    <button
      id={@id}
      type="button"
      class={@class}
      role="menuitem"
      data-keywords={@keywords_str}
      aria-disabled={to_string(@disabled)}
      disabled={@disabled}
      tabindex="-1"
      {@rest}
    >
      {render_slot(@inner_block)}
    </button>
    """
  end

  @doc """
  Renders a command group with an optional heading.
  """
  attr(:heading, :string, default: nil, doc: "Group heading text")
  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global, doc: "Additional HTML attributes")

  slot(:inner_block, required: true, doc: "Command items in this group")

  def command_group(assigns) do
    ~H"""
    <div class={@class} role="group" aria-label={@heading} {@rest}>
      <div :if={@heading} role="heading" aria-hidden="true">
        {@heading}
      </div>
      {render_slot(@inner_block)}
    </div>
    """
  end

  @doc """
  Renders a separator between command items or groups.
  """
  attr(:class, :any, default: nil, doc: "Additional CSS classes")
  attr(:rest, :global, doc: "Additional HTML attributes")

  def command_separator(assigns) do
    ~H"""
    <hr class={@class} role="separator" {@rest} />
    """
  end

  @doc """
  Shows a command dialog by ID.

  ## Examples

      <button phx-click={SutraUI.Command.show_command_dialog("cmd-palette")}>Open</button>
  """
  def show_command_dialog(js \\ %JS{}, id) when is_binary(id) do
    js
    |> JS.dispatch("phx:show-dialog", to: "##{id}")
  end

  @doc """
  Hides a command dialog by ID.

  ## Examples

      <button phx-click={SutraUI.Command.hide_command_dialog("cmd-palette")}>Close</button>
  """
  def hide_command_dialog(js \\ %JS{}, id) when is_binary(id) do
    js
    |> JS.dispatch("phx:hide-dialog", to: "##{id}")
  end
end
