defmodule SutraUI.Chat do
  @moduledoc """
  A conversation: the messages, and the box to write in. For people, or for a model.

      <.chat_log id="chat" stream>
        <.chat_message :for={{id, m} <- @streams.messages} id={id} from={m.from}>
          <.response value={m.text} />
        </.chat_message>
      </.chat_log>
      <.chat_composer id="composer" phx-submit="send" busy={@answering} on_stop="stop" />

      def handle_event("send", %{"message" => text}, socket) do
        {:noreply, stream_insert(socket, :messages, Chat.create_message!(text))}
      end

  Give it a height (`class="h-96"`, or `flex-1 min-h-0` in a flex column): the messages scroll
  inside it.

  ## What it does for you

  - It stays at the newest message while text arrives, as long as the reader is there. Someone
    who scrolled up to read is left alone, and gets a button back down
  - The box grows with the text. Enter sends and Shift+Enter starts a new line; on a phone Enter
    is a new line and the button sends. It empties when the message is sent
  - While `busy`, the send button becomes a stop button (with `on_stop`)

  For an answer as it is written use `SutraUI.Response`, and `SutraUI.Activity` for the steps
  on the way to it.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook
  alias SutraUI.Labels

  @doc """
  The messages, in a box that scrolls and follows the newest one.
  """
  attr(:id, :string, required: true)

  attr(:label, :string,
    default: nil,
    doc: "Its name for screen readers; default \"Conversation\""
  )

  attr(:stream, :boolean, default: false, doc: "The messages are a LiveView stream")
  attr(:class, :any, default: nil, doc: "Give it a height, such as `h-96`")
  attr(:rest, :global)
  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  slot(:inner_block, required: true, doc: "`chat_message/1`s")
  slot(:empty, doc: "Shown while there is no message")

  def chat_log(assigns) do
    ~H"""
    <div id={@id} class={["chat", @class]} phx-hook=".Chat" {@rest}>
      <div
        class="chat-scroll"
        data-scroll
        tabindex="0"
        role="log"
        aria-label={@label || Labels.get(:chat)}
      >
        <div id={"#{@id}-messages"} class="chat-messages" phx-update={@stream && "stream"}>
          <%!-- `only-child` while the stream has nothing: it needs an id to live in one. --%>
          <div :if={@empty != []} id={"#{@id}-empty"} class="chat-empty">{render_slot(@empty)}</div>
          {render_slot(@inner_block)}
        </div>
      </div>
      <button
        type="button"
        class="chat-latest"
        data-latest
        aria-label={Labels.get(:chat_latest)}
        hidden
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
          <path d="M12 5v14" /><path d="m19 12-7 7-7-7" />
        </svg>
      </button>
    </div>

    <script :type={ColocatedHook} name=".Chat" runtime nonce={@nonce}>
      {
        mounted() {
          this.box = this.el.querySelector('[data-scroll]');
          this.button = this.el.querySelector('[data-latest]');
          this.following = true;

          this.box.addEventListener('scroll', () => {
            this.following = this.box.scrollHeight - this.box.scrollTop - this.box.clientHeight < 48;
            this.showButton();
          }, { passive: true });
          this.button.addEventListener('click', () => {
            const calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
            this.box.scrollTo({ top: this.box.scrollHeight, behavior: calm ? 'auto' : 'smooth' });
          });

          // Text that a hook reveals, an image that loads, a keyboard that opens: any change of
          // height, whoever made it.
          this.observer = new ResizeObserver(() => this.follow());
          this.observer.observe(this.box);
          this.observer.observe(this.box.firstElementChild);

          // What you send yourself is worth going to, wherever you were reading.
          this.onSent = (e) => {
            if (e.detail?.chat && e.detail.chat !== this.el.id) return;
            this.following = true;
            this.follow();
          };
          window.addEventListener('sutra-ui:chat-sent', this.onSent);
          this.follow();
        },

        updated() {
          this.follow();
        },

        destroyed() {
          this.observer.disconnect();
          window.removeEventListener('sutra-ui:chat-sent', this.onSent);
        },

        follow() {
          if (this.following) this.box.scrollTop = this.box.scrollHeight;
          this.showButton();
        },

        showButton() {
          this.js().setAttribute(this.button, 'data-shown', String(!this.following));
          this.button.hidden = this.following;
        }
      }
    </script>
    """
  end

  @doc """
  One message. `from="user"` is a bubble at the end of the line; anything else is plain text
  from the start of it, where a long answer reads best.
  """
  attr(:id, :string, default: nil, doc: "Required in a stream")
  attr(:from, :any, default: "assistant", doc: "`user` (string or atom) or who else wrote it")
  attr(:name, :string, default: nil, doc: "Shown above the message, for more than two people")
  attr(:time, :any, default: nil, doc: "Shown beside the name")
  attr(:class, :any, default: nil)
  attr(:rest, :global)

  slot(:inner_block, required: true)
  slot(:avatar)
  slot(:actions, doc: "Under the message, such as copy or try again")

  def chat_message(assigns) do
    ~H"""
    <div id={@id} class={["chat-message", @class]} data-from={@from} {@rest}>
      <div :if={@avatar != []} class="chat-avatar">{render_slot(@avatar)}</div>
      <div class="chat-body">
        <p :if={@name || @time} class="chat-meta">
          <span :if={@name} class="chat-name">{@name}</span>
          <span :if={@time}>{@time}</span>
        </p>
        <div class="chat-bubble">{render_slot(@inner_block)}</div>
        <div :if={@actions != []} class="chat-actions">{render_slot(@actions)}</div>
      </div>
    </div>
    """
  end

  @doc """
  The box to write in, with its form. `phx-submit` gets `%{"message" => text}`; an empty message
  is not sent.
  """
  attr(:id, :string, required: true)
  attr(:name, :string, default: "message")
  attr(:value, :string, default: nil, doc: "Text to start with")
  attr(:placeholder, :string, default: nil)
  attr(:label, :string, default: nil, doc: "Its name for screen readers; default the placeholder")
  attr(:busy, :boolean, default: false, doc: "An answer is on its way: nothing can be sent")

  attr(:on_stop, :string,
    default: nil,
    doc: "While busy, the button stops the answer with this event"
  )

  attr(:chat, :string, default: nil, doc: "The id of its `chat_log/1`, when the page has several")
  attr(:class, :any, default: nil)

  attr(:rest, :global,
    include: ~w(phx-submit phx-change phx-target autocomplete),
    doc: "`phx-submit`"
  )

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  slot(:actions, doc: "At the start of the row under the text, such as an attach button")

  def chat_composer(assigns) do
    assigns = assign(assigns, :placeholder, assigns.placeholder || Labels.get(:chat_placeholder))

    ~H"""
    <form
      id={@id}
      class={["chat-composer", @class]}
      phx-hook=".ChatComposer"
      data-busy={@busy && "true"}
      data-chat={@chat}
      {@rest}
    >
      <textarea
        id={"#{@id}-text"}
        name={@name}
        rows="1"
        placeholder={@placeholder}
        aria-label={@label || @placeholder}
      >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
      <div class="chat-composer-row">
        <div class="chat-composer-actions">{render_slot(@actions)}</div>
        <button
          :if={@busy && @on_stop}
          type="button"
          class="btn-icon"
          phx-click={@on_stop}
          phx-target={@rest[:"phx-target"]}
          aria-label={Labels.get(:chat_stop)}
        >
          <svg
            xmlns="http://www.w3.org/2000/svg"
            viewBox="0 0 24 24"
            fill="currentColor"
            aria-hidden="true"
          >
            <rect x="6" y="6" width="12" height="12" rx="2" />
          </svg>
        </button>
        <button
          :if={!(@busy && @on_stop)}
          type="submit"
          class="btn-icon"
          data-send
          disabled={@busy}
          aria-label={Labels.get(:chat_send)}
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
            <path d="m5 12 7-7 7 7" /><path d="M12 19V5" />
          </svg>
        </button>
      </div>
    </form>

    <script :type={ColocatedHook} name=".ChatComposer" runtime nonce={@nonce}>
      {
        mounted() {
          this.text = this.el.querySelector('textarea');
          const grows = CSS.supports('field-sizing', 'content');
          this.fit = () => {
            if (grows) return;
            this.text.style.height = 'auto';
            this.text.style.height = this.text.scrollHeight + 'px';
          };
          this.text.addEventListener('input', this.fit);
          this.fit();

          this.text.addEventListener('keydown', (e) => {
            // Enter also picks a word in a Japanese or Hindi keyboard: isComposing.
            if (e.key !== 'Enter' || e.shiftKey || e.isComposing) return;
            if (window.matchMedia('(pointer: coarse)').matches) return;
            e.preventDefault();
            this.el.requestSubmit();
          });

          // Before LiveView hears it, on the way down.
          this.onSubmit = (e) => {
            if (e.target !== this.el) return;
            if (this.el.dataset.busy === 'true' || this.text.value.trim() === '') {
              e.preventDefault();
              e.stopImmediatePropagation();
              return;
            }
            // LiveView has read the form by then; it keeps the text of a box that has the focus.
            setTimeout(() => {
              this.text.value = '';
              this.fit();
              this.text.focus();
              window.dispatchEvent(new CustomEvent('sutra-ui:chat-sent', { detail: { chat: this.el.dataset.chat } }));
            }, 0);
          };
          window.addEventListener('submit', this.onSubmit, true);
        },

        destroyed() {
          window.removeEventListener('submit', this.onSubmit, true);
        }
      }
    </script>
    """
  end
end
