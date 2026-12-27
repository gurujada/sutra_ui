defmodule SutraUI.Sortable do
  @moduledoc """
  A list that people put in order: the pages of a book, the cards of a dashboard, photos.

      <.sortable :let={page} id="pages" items={@pages} item_label={& &1.title} on_move="move_page">
        {page.title}
      </.sortable>

  An item is dragged by its handle, with a mouse or a finger, or moved with the arrow keys while
  the handle has the focus. Escape puts it back. Each move is sent at once:

      def handle_event("move_page", %{"id" => id, "to" => to}, socket) do
        {:ok, pages} = Book.move_page(socket.assigns.current_scope, id, to)
        {:noreply, assign(socket, pages: pages)}
      end

  `id` is the item's and `to` its new place counted from 0, as in `List.insert_at/3`. There is
  `ids` too, the whole new order. The ids are strings. They come from the browser, so look them up among what
  the person may change.

  For rows of a form, which are added, removed and saved with it, use `SutraUI.RowsFor`.

  ## Layout

  The items lie as your classes put them, and the dragging follows:

      <.sortable ...>                                       one under the other
      <.sortable class="flex gap-3 overflow-x-auto" ...>    side by side; scrolls along
      <.sortable class="grid grid-cols-3 gap-3" ...>        on several lines

  On several lines the items should be of about one size. For cards, `handle="corner"` puts the
  handle in the corner, over what is in them.

  ## When the server says no

  The list you assign is what counts, so assign the new one in the same event. Leave `@pages` as
  it was, and the item goes back to its place:

      {:error, reason} -> {:noreply, put_flash(socket, :error, reason)}

  With a stream there is no list to compare, so say it in the reply:
  `{:reply, %{moved: false}, socket}`. A move that is allowed needs nothing: the item is there.

  ## Accessibility

  The handle is a button that says what it moves (`item_label`), and the new place is told to
  screen readers.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.{ColocatedHook, LiveStream}
  alias SutraUI.Labels

  attr(:id, :string, required: true)
  attr(:items, :any, required: true, doc: "A list or a stream")
  attr(:item_id, :any, default: nil, doc: "What is sent as an item's id; default `& &1.id`")
  attr(:item_label, :any, default: nil, doc: "The item's name for screen readers: `& &1.title`")

  attr(:on_move, :string,
    required: true,
    doc: "Event after a move, with `id`, `to` and `ids`; goes to `phx-target` when given"
  )

  attr(:handle, :string,
    default: "start",
    values: ~w(start corner),
    doc: "`start`: before what is in the item; `corner`: over it, for cards"
  )

  attr(:disabled, :boolean, default: false, doc: "Only shows the list, without the handles")
  attr(:class, :any, default: nil, doc: "How the items lie, such as `flex gap-3`")
  attr(:item_class, :any, default: nil, doc: "Classes of each item")
  attr(:rest, :global)

  slot(:inner_block, required: true, doc: "One item, as `:let`")

  def sortable(assigns) do
    stream? = is_struct(assigns.items, LiveStream)
    value = if stream?, do: &elem(&1, 1), else: & &1
    item_id = assigns.item_id || (& &1.id)
    key = &(&1 |> value.() |> item_id.() |> to_string())

    assigns =
      assign(assigns,
        stream?: stream?,
        value: value,
        key: key,
        dom_id: if(stream?, do: &elem(&1, 0), else: &"#{assigns.id}-#{key.(&1)}"),
        order: if(!stream?, do: Phoenix.json_library().encode!(Enum.map(assigns.items, key)))
      )

    ~H"""
    <div
      id={@id}
      class={["sortable", @class]}
      role="list"
      phx-hook=".Sortable"
      phx-update={@stream? && "stream"}
      data-on-move={@on_move}
      data-order={@order}
      data-said={Labels.get(:moved_to)}
      {@rest}
    >
      <div
        :for={item <- @items}
        id={@dom_id.(item)}
        class={["sortable-item", @item_class]}
        role="listitem"
        data-id={@key.(item)}
        data-handle-at={@handle}
      >
        <button
          :if={!@disabled}
          type="button"
          class="sortable-handle"
          data-handle
          aria-label={handle_label(@item_label && @item_label.(@value.(item)))}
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
        <div class="sortable-body">{render_slot(@inner_block, @value.(item))}</div>
      </div>
    </div>

    <script :type={ColocatedHook} name=".Sortable">
      import {Sorter, merge} from "sutra_ui/sort"

      export default {
        mounted() {
          this.forget();
          this.settled = this.ids();
          this.sorter = new Sorter({
            root: this.el,
            items: () => this.items(),
            moved: (item, how) => this.moved(item, how)
          });
        },

        beforeUpdate() {
          const handle = document.activeElement?.closest?.('[data-handle]');
          this.focused = handle && this.el.contains(handle) ? handle : null;
        },

        // An answer to an earlier move knows nothing of the later ones: the order chosen here
        // stays until the last one is answered.
        updated() {
          if (this.chosen) this.show(this.chosen, false);
          else this.settled = this.ids();
          this.sorter.refresh();
          if (this.focused?.isConnected && document.activeElement !== this.focused) this.focused.focus({ preventScroll: true });
        },

        // What was on its way is lost; joining again brings the server's list.
        disconnected() {
          this.sorter.cancel();
          this.forget();
        },

        destroyed() {
          clearTimeout(this.timer);
          this.sorter.cancel();
        },

        forget() {
          clearTimeout(this.timer);
          this.waiting = 0;
          this.step = null;
          this.chosen = null;
          this.sent = null;
          this.refused = false;
        },

        items() {
          return [...this.el.children].filter((el) => el.dataset.id !== undefined);
        },

        ids() {
          return this.items().map((el) => el.dataset.id);
        },

        show(order, glide) {
          const byId = new Map(this.items().map((el) => [el.dataset.id, el]));
          this.sorter.arrange(merge([...byId.keys()], order).map((id) => byId.get(id)), { glide });
        },

        // Several presses of an arrow key are one move, sent when they pause.
        moved(item, how) {
          if (this.step && this.step !== item.dataset.id) this.send();
          this.step = this.last = item.dataset.id;
          this.chosen = this.ids();
          clearTimeout(this.timer);
          if (how === 'key') this.timer = setTimeout(() => this.send(), 350);
          else this.send();
        },

        send() {
          clearTimeout(this.timer);
          const id = this.step;
          // The order this move is about, not one with the next item moved already.
          const ids = this.chosen;
          this.step = null;
          // There and back again with the arrow keys: nothing to save.
          if (ids.join() === (this.sent ?? this.settled).join()) return this.settle();
          this.sent = ids;
          const target = this.el.getAttribute('phx-target');
          const payload = { id, to: ids.indexOf(id), ids };
          const answered = (reply) => this.answered(reply, payload);
          this.waiting += 1;
          if (target) this.pushEventTo(target, this.el.dataset.onMove, payload, answered);
          else this.pushEvent(this.el.dataset.onMove, payload, answered);
        },

        // Each answer is about one move: a refused one does not take the others with it.
        answered(reply, { id, to }) {
          this.waiting = Math.max(0, this.waiting - 1);
          if (reply?.moved === false) this.refused = true;
          else {
            this.settled = this.settled.filter((other) => other !== id);
            this.settled.splice(to, 0, id);
          }
          this.settle();
        },

        // All answered: the server's list counts, and an item it did not move goes back. Not
        // under the hand of who is moving the next one.
        settle() {
          if (this.waiting || this.step) return;
          if (this.sorter.drag) {
            this.timer = setTimeout(() => this.settle(), 100);
            return;
          }
          const order = this.el.dataset.order;
          const here = this.ids().join();
          if (order) this.show(JSON.parse(order), true);
          else if (this.refused) this.show(this.settled, true);
          const item = this.items().find((el) => el.dataset.id === this.last);
          if (item && here !== this.ids().join()) this.sorter.tell(item);
          this.forget();
          this.settled = this.ids();
        }
      }
    </script>
    """
  end

  defp handle_label(nil), do: Labels.get(:move_item)
  defp handle_label(name), do: Labels.get(:move_named, name: name)
end
