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

  Put the two in a column with a height, such as a side panel or `<div class="flex h-96 flex-col">`:
  the messages take the room there is and scroll inside it. What is in it follows the width of the
  chat, not of the screen.

  ## What it does for you

  - It stays at the newest message while text arrives, as long as the reader is there. Someone
    who scrolled up to read is left alone, with a button back down that counts what is new
  - `on_older` asks for earlier messages near the top, and the reader's place does not move when
    they come
  - The box grows with the text. Enter sends and Shift+Enter starts a new line; on a phone Enter
    is a new line and the button sends
  - What was written stays in the box until the server has taken it. Give the composer an `error`
    and it is still there to send again; with the connection gone nothing is sent
  - While `busy`, the send button becomes a stop button (with `on_stop`), and the next message can
    be written meanwhile

  ## Older messages

      <.chat_log id="chat" stream on_older={@more? && "older"}>

      def handle_event("older", _params, socket) do
        older = Chat.before(socket.assigns.oldest, 30)

        {:noreply,
         socket
         |> assign(oldest: List.first(older), more?: length(older) == 30)
         |> stream(:messages, Enum.reverse(older), at: 0)}
      end

  ## Pictures and files

  Allow the upload as for any form, and give it to the composer. Files are picked, dropped or
  pasted; they go with the message.

      <.chat_composer id="composer" phx-submit="send" phx-change="typing" upload={@uploads.files} />

  Consume them in the `send` event. `phx-change` is needed for LiveView to see the files, and the
  cross on each one pushes `cancel-upload` with its `ref`.

  ## Replying and editing

  `:quote` in a message shows what it replies to, and `:context` in the composer what is being
  replied to or edited. `value` puts the text to edit in the box.

      <.chat_composer id="composer" phx-submit="send" value={@editing && @editing.text}>
        <:context :if={@editing} on_close="stop-editing">Editing your message</:context>
      </.chat_composer>

  For an answer as it is written use `SutraUI.Response`, and `SutraUI.Activity` for the steps
  on the way to it.
  """
  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook
  alias SutraUI.{FileUpload, Labels}

  @doc """
  The messages, in a box that scrolls and follows the newest one.
  """
  attr(:id, :string, required: true)

  attr(:label, :string,
    default: nil,
    doc: "Its name for screen readers; default \"Conversation\""
  )

  attr(:stream, :boolean, default: false, doc: "The messages are a LiveView stream")

  attr(:on_older, :any,
    default: nil,
    doc: "Event for earlier messages, pushed near the top; nil or false when there are no more"
  )

  attr(:target, :any, default: nil, doc: "`phx-target` of `on_older`")

  attr(:class, :any,
    default: nil,
    doc: "A height of its own, such as `h-96`, where the parent has none"
  )

  attr(:rest, :global)
  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  slot(:inner_block, required: true, doc: "`chat_message/1`s")
  slot(:empty, doc: "Shown while there is no message, such as things to ask")
  slot(:typing, doc: "Who is writing now, after three moving dots; use `:if`")

  def chat_log(assigns) do
    ~H"""
    <div
      id={@id}
      class={["chat", @class]}
      phx-hook=".Chat"
      data-older={@on_older || nil}
      data-older-target={@target}
      data-new={Labels.get(:chat_new)}
      {@rest}
    >
      <div
        class="chat-scroll"
        data-scroll
        tabindex="0"
        role="log"
        aria-label={@label || Labels.get(:chat)}
      >
        <div class="chat-inner">
          <div :if={@on_older} class="chat-older" aria-hidden="true"></div>
          <div id={"#{@id}-messages"} class="chat-messages" phx-update={@stream && "stream"}>
            <%!-- `only-child` while the stream has nothing: it needs an id to live in one. --%>
            <div :if={@empty != []} id={"#{@id}-empty"} class="chat-empty">{render_slot(@empty)}</div>
            {render_slot(@inner_block)}
          </div>
          <div :if={@typing != []} class="chat-typing">
            <span class="chat-dots" aria-hidden="true"><i></i><i></i><i></i></span>
            {render_slot(@typing)}
          </div>
        </div>
      </div>
      <%!-- The browser counts; the server leaves it alone. --%>
      <div id={"#{@id}-latest"} class="chat-latest-place" phx-update="ignore">
        <button type="button" class="chat-latest" data-latest hidden>
          <svg
            xmlns="http://www.w3.org/2000/svg"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
            aria-hidden="true"
          ><path d="M12 5v14" /><path d="m19 12-7 7-7-7" /></svg>
          <span data-count hidden></span>
          <span class="sr-only">{Labels.get(:chat_latest)}</span>
        </button>
      </div>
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
            this.askOlder();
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

          this.el.addEventListener('click', (e) => {
            const button = e.target.closest('[data-copy]');
            if (button) this.copy(button);
            // A finger has no way to point: a tap on a message shows what can be done with it.
            const message = e.target.closest('.chat-message');
            for (const el of this.box.querySelectorAll('[data-picked]')) this.js().removeAttribute(el, 'data-picked');
            if (message && !e.target.closest('button, a')) this.js().setAttribute(message, 'data-picked', '');
          });
          this.follow();
        },

        messages() {
          return [...this.box.querySelectorAll('.chat-message')];
        },

        // Where the reader is, by the message they see: whatever comes in above or below it, it
        // stays where it was.
        beforeUpdate() {
          this.held = null;
          if (this.following) return;
          const top = this.box.getBoundingClientRect().top;
          const el = this.messages().find((m) => m.getBoundingClientRect().bottom > top);
          if (el) this.held = { el, top: el.getBoundingClientRect().top };
        },

        updated() {
          if (this.held?.el.isConnected) this.box.scrollTop += this.held.el.getBoundingClientRect().top - this.held.top;
          this.follow();
        },

        askOlder() {
          const { older, olderTarget } = this.el.dataset;
          if (!older || this.asking || this.box.scrollTop > 160) return;
          this.asking = true;
          const done = () => {
            this.asking = false;
            requestAnimationFrame(() => this.askOlder());
          };
          if (olderTarget) this.pushEventTo(/^\d+$/.test(olderTarget) ? Number(olderTarget) : olderTarget, older, {}, done);
          else this.pushEvent(older, {}, done);
        },

        copy(button) {
          const text = button.dataset.copy || button.closest('.chat-message').querySelector('.chat-bubble').innerText.trim();
          navigator.clipboard?.writeText(text).then(() => {
            this.js().setAttribute(button, 'data-copied', 'true');
            clearTimeout(this.copied);
            this.copied = setTimeout(() => this.js().removeAttribute(button, 'data-copied'), 1600);
          }, () => {});
        },

        destroyed() {
          this.observer.disconnect();
          clearTimeout(this.copied);
          window.removeEventListener('sutra-ui:chat-sent', this.onSent);
        },

        follow() {
          if (this.following) this.box.scrollTop = this.box.scrollHeight;
          this.showButton();
          // A conversation too short to scroll has its beginning in view already.
          this.askOlder();
        },

        showButton() {
          const messages = this.messages();
          if (this.following) this.seen = messages.at(-1)?.id;
          const at = messages.findIndex((m) => m.id && m.id === this.seen);
          const fresh = this.following || at < 0 ? 0 : messages.length - 1 - at;
          const count = this.button.querySelector('[data-count]');
          count.hidden = fresh === 0;
          count.textContent = fresh ? this.el.dataset.new.replace('%{count}', fresh) : '';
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

  attr(:from, :any,
    default: "assistant",
    doc:
      "`user`, `assistant` (a model, whatever its name) or anyone else (string or atom). It decides the side and where the actions stand"
  )

  attr(:name, :string, default: nil, doc: "Shown above the message, for more than two people")
  attr(:time, :any, default: nil, doc: "Shown beside the name")

  attr(:joined, :boolean,
    default: false,
    doc: "Follows a message of the same person: closer to it, without the name and the avatar"
  )

  attr(:state, :any,
    default: nil,
    doc: "`sending` (paler) or `failed` (says so); nothing once it is there"
  )

  attr(:on_retry, :string,
    default: nil,
    doc: "A failed message offers to try again with this event; it gets the message's `id`"
  )

  attr(:target, :any, default: nil, doc: "`phx-target` of `on_retry`")

  attr(:copy, :any,
    default: false,
    doc:
      "A button that copies the message (in a `chat_log/1`): `true` what is seen, or the text to copy, such as the Markdown it was written in"
  )

  attr(:class, :any, default: nil)
  attr(:rest, :global)

  slot(:inner_block, required: true)
  slot(:avatar)
  slot(:quote, doc: "The message this one replies to, in a line or two above it")

  slot(:actions,
    doc:
      "What can be done with the message, such as try again or reply: under a model's answer, and over anyone else's when it is pointed at or tapped"
  )

  def chat_message(assigns) do
    ~H"""
    <div
      id={@id}
      class={["chat-message", @class]}
      data-from={@from}
      data-joined={@joined}
      data-state={@state}
      {@rest}
    >
      <div :if={@avatar != []} class="chat-avatar">{if !@joined, do: render_slot(@avatar)}</div>
      <div class="chat-body">
        <p :if={(@name || @time) && !@joined} class="chat-meta">
          <span :if={@name} class="chat-name">{@name}</span>
          <span :if={@time}>{@time}</span>
        </p>
        <div class="chat-bubble">
          <div :if={@quote != []} class="chat-quote">{render_slot(@quote)}</div>
          {render_slot(@inner_block)}
        </div>
        <span :if={to_string(@state) == "sending"} class="sr-only">{Labels.get(:chat_sending)}</span>
        <p :if={to_string(@state) == "failed"} class="chat-failed">
          {Labels.get(:chat_not_sent)}
          <button
            :if={@on_retry}
            type="button"
            phx-click={@on_retry}
            phx-value-id={@id}
            phx-target={@target}
          >{Labels.get(:retry)}</button>
        </p>
        <div :if={@actions != [] or @copy} class="chat-actions">
          <button
            :if={@copy}
            type="button"
            class="chat-copy"
            data-copy={if is_binary(@copy), do: @copy, else: ""}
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
              data-idle
            >
              <rect width="14" height="14" x="8" y="8" rx="2" /><path d="M4 16c-1.1 0-2-.9-2-2V4c0-1.1.9-2 2-2h10c1.1 0 2 .9 2 2" />
            </svg>
            <svg
              xmlns="http://www.w3.org/2000/svg"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
              aria-hidden="true"
              data-done
            ><path d="M20 6 9 17l-5-5" /></svg>
            <span data-idle>{Labels.get(:chat_copy)}</span>
            <span data-done role="status">{Labels.get(:chat_copied)}</span>
          </button>
          {render_slot(@actions)}
        </div>
      </div>
    </div>
    """
  end

  @doc """
  A line between messages: a day, or where the new ones begin.

      <.chat_divider id="day-2027-03-15">Monday</.chat_divider>
  """
  attr(:id, :string, default: nil, doc: "Required in a stream")
  attr(:class, :any, default: nil)
  attr(:rest, :global)
  slot(:inner_block, required: true)

  def chat_divider(assigns) do
    ~H"""
    <div id={@id} class={["chat-divider", @class]} role="separator" {@rest}>
      <span>{render_slot(@inner_block)}</span>
    </div>
    """
  end

  @doc """
  The box to write in, with its form. `phx-submit` gets `%{"message" => text}`; an empty message
  is not sent.
  """
  attr(:id, :string, required: true)
  attr(:name, :string, default: "message")
  attr(:value, :string, default: nil, doc: "Text to start with; a new one replaces what is there")
  attr(:placeholder, :string, default: nil)
  attr(:label, :string, default: nil, doc: "Its name for screen readers; default the placeholder")
  attr(:busy, :boolean, default: false, doc: "An answer is on its way: nothing can be sent")

  attr(:on_stop, :string,
    default: nil,
    doc: "While busy, the button stops the answer with this event"
  )

  attr(:error, :string,
    default: nil,
    doc: "Why the message was not taken; what was written stays in the box"
  )

  attr(:upload, Phoenix.LiveView.UploadConfig,
    default: nil,
    doc: "Such as `@uploads.files`: files can be picked, dropped and pasted"
  )

  attr(:cancel_event, :string, default: "cancel-upload", doc: "Takes a file out; gets its `ref`")

  attr(:chat, :string, default: nil, doc: "The id of its `chat_log/1`, when the page has several")
  attr(:class, :any, default: nil)

  attr(:rest, :global,
    include: ~w(phx-submit phx-change phx-target autocomplete),
    doc: "`phx-submit`"
  )

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  slot :context,
    doc: "Above the text: what is being replied to or edited, or the page the question is about" do
    attr(:on_close, :string, doc: "Event of the cross that takes it away")
  end

  slot(:actions, doc: "At the start of the row under the text, such as an attach button")

  def chat_composer(assigns) do
    assigns =
      assign(assigns,
        placeholder: assigns.placeholder || Labels.get(:chat_placeholder),
        errors: List.wrap(assigns.error) ++ file_errors(assigns.upload)
      )

    ~H"""
    <form
      id={@id}
      class={["chat-composer", @class]}
      phx-hook=".ChatComposer"
      data-busy={@busy && "true"}
      data-chat={@chat}
      data-error={@error && "true"}
      data-value={@value}
      data-upload={@upload && @upload.name}
      phx-drop-target={@upload && @upload.ref}
      {@rest}
    >
      <div :for={context <- @context} class="chat-context" data-context>
        <div>{render_slot(context)}</div>
        <button
          :if={context[:on_close]}
          type="button"
          phx-click={context[:on_close]}
          phx-target={@rest[:"phx-target"]}
          aria-label={Labels.get(:cancel)}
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
          ><path d="M18 6 6 18" /><path d="m6 6 12 12" /></svg>
        </button>
      </div>
      <ul :if={@upload && @upload.entries != []} class="chat-files">
        <li :for={entry <- @upload.entries} class="chat-file" data-file>
          <.live_img_preview :if={FileUpload.image_entry?(entry)} entry={entry} alt="" />
          <span class="chat-file-name">{entry.client_name}</span>
          <button
            type="button"
            phx-click={@cancel_event}
            phx-value-ref={entry.ref}
            phx-value-upload={@upload.name}
            phx-target={@rest[:"phx-target"]}
            aria-label={Labels.get(:upload_remove, name: entry.client_name)}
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
            ><path d="M18 6 6 18" /><path d="m6 6 12 12" /></svg>
          </button>
          <span
            :if={entry.progress > 0}
            class="chat-file-progress"
            role="progressbar"
            aria-valuenow={entry.progress}
            aria-valuemin="0"
            aria-valuemax="100"
            aria-label={Labels.get(:uploading, name: entry.client_name)}
          ><span data-pct={SutraUI.Pct.pct(entry.progress)}></span></span>
        </li>
      </ul>
      <textarea
        id={"#{@id}-text"}
        name={@name}
        rows="1"
        phx-update="ignore"
        placeholder={@placeholder}
        aria-label={@label || @placeholder}
      >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
      <div class="chat-composer-row">
        <div class="chat-composer-actions">
          <label :if={@upload} class="chat-attach">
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
              <path d="m21.44 11.05-9.19 9.19a6 6 0 0 1-8.49-8.49l8.57-8.57A4 4 0 1 1 18 8.84l-8.59 8.57a2 2 0 0 1-2.83-2.83l8.49-8.48" />
            </svg>
            <span class="sr-only">{Labels.get(:chat_attach)}</span>
            <.live_file_input upload={@upload} class="sr-only" />
          </label>
          {render_slot(@actions)}
        </div>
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
      <SutraUI.FieldError.error :for={message <- @errors}>{message}</SutraUI.FieldError.error>
    </form>

    <script :type={ColocatedHook} name=".ChatComposer" runtime nonce={@nonce}>
      {
        mounted() {
          this.text = this.el.querySelector('textarea');
          this.value = this.el.dataset.value;
          this.context = this.el.querySelector('[data-context]')?.textContent;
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

          // A picture from the clipboard.
          this.text.addEventListener('paste', (e) => {
            const files = [...(e.clipboardData?.files ?? [])];
            if (!files.length || !this.el.dataset.upload) return;
            e.preventDefault();
            this.upload(this.el.dataset.upload, files);
          });

          // Before LiveView hears it, on the way down.
          this.onSubmit = (e) => {
            if (e.target !== this.el) return;
            const nothing = this.text.value.trim() === '' && !this.el.querySelector('[data-file]');
            if (this.offline || this.el.dataset.busy === 'true' || nothing) {
              e.preventDefault();
              e.stopImmediatePropagation();
              return;
            }
            this.sent = false;
          };
          window.addEventListener('submit', this.onSubmit, true);

          // LiveView marks the form until the server has answered. Only then is the box emptied:
          // a message that was refused is still in it.
          this.answers = new MutationObserver(() => {
            const loading = this.el.classList.contains('phx-submit-loading');
            if (loading) this.sent = true;
            else if (this.sent) {
              this.sent = false;
              requestAnimationFrame(() => this.answered());
            }
          });
          this.answers.observe(this.el, { attributes: true, attributeFilter: ['class'] });
        },

        answered() {
          if (this.offline || !this.el.isConnected) return;
          if (this.el.dataset.error !== 'true') {
            this.text.value = '';
            window.dispatchEvent(new CustomEvent('sutra-ui:chat-sent', { detail: { chat: this.el.dataset.chat } }));
          }
          this.fit();
          this.text.focus();
        },

        // The text is the person's: LiveView leaves it alone. A new `value` from the server, such
        // as a message to edit, replaces it.
        updated() {
          if (this.el.dataset.value !== this.value) {
            this.value = this.el.dataset.value;
            this.text.value = this.value ?? '';
          }
          // Reply and Edit are pressed to write: go to the box.
          const context = this.el.querySelector('[data-context]')?.textContent;
          if (context !== this.context && context) this.text.focus();
          this.context = context;
          this.fit();
        },

        disconnected() {
          this.offline = true;
        },

        reconnected() {
          this.offline = false;
        },

        destroyed() {
          window.removeEventListener('submit', this.onSubmit, true);
          this.answers.disconnect();
        }
      }
    </script>
    """
  end

  defp file_errors(nil), do: []

  defp file_errors(upload) do
    all = upload_errors(upload) ++ Enum.flat_map(upload.entries, &upload_errors(upload, &1))
    all |> Enum.map(&FileUpload.entry_error/1) |> Enum.uniq()
  end
end
