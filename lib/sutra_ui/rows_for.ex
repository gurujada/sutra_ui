defmodule SutraUI.RowsFor do
  @moduledoc """
  The rows of a form: invoice lines, phone numbers, questions of a quiz. People add, remove and
  reorder them. It is Phoenix's `inputs_for/1` with the buttons and the handle around it.

      <.rows_for :let={line} field={@form[:lines]} label="Lines" add="Add a line">
        <.input field={line[:item]} label="Item" />
        <.input field={line[:price]} type="number" label="Price" />
      </.rows_for>

  Ecto does the rest. Name the two params in the changeset; your `phx-change` handler stays as
  it is:

      schema "invoices" do
        has_many :lines, Line, on_replace: :delete, preload_order: [asc: :position]
      end

      def changeset(invoice, attrs) do
        invoice
        |> cast(attrs, [])
        |> cast_assoc(:lines,
          with: &Line.changeset/3,
          sort_param: :lines_sort,
          drop_param: :lines_drop
        )
      end

  `Line.changeset/3` gets the row's place as its third argument: put it in a `position` field to
  keep the order. An `embeds_many` keeps its order by itself and takes a changeset of two
  arguments.

  The handle drags with a mouse or a finger, and the arrow keys move the row while it has the
  focus. A new row gets the focus.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.{ColocatedHook, JS}
  alias SutraUI.Labels

  attr(:field, Phoenix.HTML.FormField, required: true, doc: "The rows, such as `@form[:lines]`")
  attr(:id, :string, default: nil)
  attr(:label, :string, default: nil, doc: "What the rows are")
  attr(:add, :string, default: nil, doc: "The words on the add button; default \"Add\"")
  attr(:sortable, :boolean, default: true, doc: "Show the handle that reorders")

  attr(:sort_param, :string, default: nil, doc: "Default: the field's name with `_sort`")
  attr(:drop_param, :string, default: nil, doc: "Default: the field's name with `_drop`")
  attr(:class, :any, default: nil, doc: "Classes of each row, for example a grid")
  attr(:rest, :global)

  slot(:inner_block, required: true, doc: "One row; gets its form as `:let`")
  slot(:empty, doc: "Shown when there are no rows")

  def rows_for(%{field: field} = assigns) do
    sort = assigns.sort_param || "#{field.field}_sort"
    drop = assigns.drop_param || "#{field.field}_drop"
    params = field.form.params

    # With no rows left the form posts nothing under the field's own name.
    used? = is_map_key(params, drop) and not is_map_key(params, "_unused_#{drop}")

    assigns =
      assign(assigns,
        id: assigns.id || "#{field.id}-rows",
        sort: "#{field.form.name}[#{sort}][]",
        drop: "#{field.form.name}[#{drop}][]",
        messages: SutraUI.FieldError.messages(field, used?)
      )

    ~H"""
    <div
      id={@id}
      class="rows-for"
      role="group"
      aria-labelledby={@label && "#{@id}-label"}
      phx-hook=".RowsFor"
      {@rest}
    >
      <p :if={@label} id={"#{@id}-label"} class="label">{@label}</p>

      <div class="rows-for-list" data-rows>
        <.inputs_for :let={row} field={@field}>
          <div id={"#{row.id}-row"} class="rows-for-row" data-row>
            <input type="hidden" name={@sort} value={row.index} />
            <button
              :if={@sortable}
              type="button"
              class="rows-for-handle"
              data-handle
              aria-label={Labels.get(:move_row, index: row.index + 1)}
            >
              <svg
                xmlns="http://www.w3.org/2000/svg"
                viewBox="0 0 24 24"
                fill="currentColor"
                aria-hidden="true"
              >
                <circle cx="9" cy="5" r="1.5" /><circle cx="9" cy="12" r="1.5" />
                <circle cx="9" cy="19" r="1.5" /><circle cx="15" cy="5" r="1.5" />
                <circle cx="15" cy="12" r="1.5" /><circle cx="15" cy="19" r="1.5" />
              </svg>
            </button>
            <div class={["rows-for-fields", @class]}>{render_slot(@inner_block, row)}</div>
            <button
              type="button"
              class="rows-for-remove"
              data-remove
              name={@drop}
              value={row.index}
              phx-click={JS.dispatch("change")}
              aria-label={Labels.get(:remove_row, index: row.index + 1)}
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
          </div>
        </.inputs_for>
        <div :if={@empty != []} class="rows-for-empty">{render_slot(@empty)}</div>
      </div>

      <%!-- So that removing the last row posts "none" and not nothing. --%>
      <input type="hidden" name={@drop} />

      <SutraUI.FieldError.error :for={msg <- @messages}>{msg}</SutraUI.FieldError.error>

      <SutraUI.Button.button
        size="sm"
        variant="outline"
        class="justify-self-start"
        name={@sort}
        value="new"
        phx-click={JS.dispatch("change")}
        data-add
      >
        <svg
          xmlns="http://www.w3.org/2000/svg"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
          stroke-linecap="round"
          stroke-linejoin="round"
          class="size-4"
          aria-hidden="true"
        >
          <path d="M5 12h14" /><path d="M12 5v14" />
        </svg>
        {@add || Labels.get(:add_row)}
      </SutraUI.Button.button>
    </div>

    <script :type={ColocatedHook} name=".RowsFor">
      export default {
        mounted() {
          this.count = this.rows().length;
          this.el.addEventListener('click', (e) => {
            const button = e.target.closest('[data-add], [data-remove]');
            if (!button) return;
            // A click by voice or script leaves the cursor in a field. That field would report its
            // change in the middle of the update, with the rows half moved: let it do so first.
            button.focus();
            const row = button.closest('[data-row]');
            this.next = row ? { removed: this.rows().indexOf(row) } : { added: true };
          }, true);
          this.el.addEventListener('keydown', (e) => this.onKey(e));
          this.el.addEventListener('pointerdown', (e) => this.onGrab(e));
        },

        updated() {
          const rows = this.rows();
          const next = this.next;
          const field = (row) => [...row.querySelectorAll('input, select, textarea, button')]
            .find((el) => el.type !== 'hidden' && !el.matches('[data-handle]') && el.getClientRects().length > 0);

          // The focus goes to the new row, stays on the handle of a moved one, and after a
          // removal goes to the row that took the place.
          if (next?.added && rows.length > this.count) field(rows.at(-1))?.focus();
          if (next?.moved) document.getElementById(next.moved)?.querySelector('[data-handle]')?.focus();
          if (next && 'removed' in next && rows.length < this.count) {
            const row = rows[Math.min(next.removed, rows.length - 1)];
            this.el.querySelector(row ? `#${CSS.escape(row.id)} [data-remove]` : '[data-add]')?.focus();
          }
          this.next = null;
          this.count = rows.length;
        },

        rows() {
          return [...this.el.querySelectorAll('[data-row]')].filter((row) => row.closest('[data-rows]').parentElement === this.el);
        },

        // The order of the hidden inputs is the order that is posted.
        changed(row) {
          this.next = { moved: row.id };
          row.querySelector('input[type="hidden"]').dispatchEvent(new Event('input', { bubbles: true }));
        },

        onKey(e) {
          const handle = e.target.closest('[data-handle]');
          const step = { ArrowUp: -1, ArrowDown: 1 }[e.key];
          if (!handle || !step) return;
          e.preventDefault();
          const rows = this.rows();
          const row = handle.closest('[data-row]');
          const other = rows[rows.indexOf(row) + step];
          if (!other) return;
          this.swap(row, other, step > 0);
          handle.focus();
          this.changed(row);
        },

        swap(row, other, after) {
          other[after ? 'after' : 'before'](row);
        },

        onGrab(e) {
          const handle = e.target.closest('[data-handle]');
          if (!handle || e.button !== 0) return;
          e.preventDefault();
          handle.focus();
          const row = handle.closest('[data-row]');
          const before = this.rows();
          handle.setPointerCapture(e.pointerId);
          row.setAttribute('data-dragging', '');

          const move = (ev) => {
            const rows = this.rows();
            const at = rows.indexOf(row);
            const middle = (el) => el.getBoundingClientRect().top + el.offsetHeight / 2;
            const next = rows[at + 1];
            const prev = rows[at - 1];
            if (next && ev.clientY > middle(next)) this.swap(row, next, true);
            else if (prev && ev.clientY < middle(prev)) this.swap(row, prev, false);
            else return;
            handle.setPointerCapture(ev.pointerId); // moving the element lets go of it
          };
          const drop = () => {
            handle.removeEventListener('pointermove', move);
            handle.removeEventListener('pointerup', drop);
            handle.removeEventListener('pointercancel', drop);
            row.removeAttribute('data-dragging');
            if (this.rows().some((el, i) => el !== before[i])) this.changed(row);
          };
          handle.addEventListener('pointermove', move);
          handle.addEventListener('pointerup', drop);
          handle.addEventListener('pointercancel', drop);
        }
      }
    </script>
    """
  end
end
