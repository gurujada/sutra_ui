defmodule SutraUI.InputOTP do
  @moduledoc """
  One-time password and PIN input with individual digit slots.

  Handles paste distribution, arrow-key navigation, and backspace movement.
  Submits through one unseen input with the whole code so it works with Phoenix forms. Emits
  an optional `on_complete` event when all slots are filled.

  ## Examples

      # Simple — 6 digits
      <.input_otp id="verify" name="code" length={6} />

      # Masked PIN
      <.input_otp id="pin" name="pin" length={4} mask placeholder="•" />

      # Grouped with separator
      <.input_otp id="verify" name="code" length={6} groups={[3, 3]}>
        <:separator>—</:separator>
      </.input_otp>

      # Auto-verify when complete
      <.input_otp id="verify" name="code" length={6} on_complete="verify_code" />

  ## Form Integration

  The component keeps an unseen `<input name="...">` that aggregates the slot
  values. Use it like any form field:

      <.form for={@form} phx-submit="save">
        <.input_otp field={@form[:code]} label="Code" description="We sent it by email." />
      </.form>

  `field` gives the id, name, value and, once the field was used, its errors. With a `label`,
  `description` or errors the component draws the same field group as `<.input>`; with none of
  them it renders the slots alone.

  ## Attributes

  * `field` - A form field; gives `id`, `name`, `value` and errors.
  * `id` - Unique identifier. Required without `field`.
  * `name` - Input name submitted with the form. Required without `field`.
  * `label`, `description`, `errors` - The field group around the slots.
  * `value` - Current OTP value. Defaults to `""`.
  * `length` - Number of slots. Defaults to `6`.
  * `groups` - Optional list of group sizes for auto-generated grouped slots.
  * `pattern` - Single-character validation regex. Defaults to `"[0-9]"`.
  * `placeholder` - Slot placeholder.
  * `mask` - Render password-style slots. Defaults to `false`.
  * `disabled` - Disable all slots. Defaults to `false`.
  * `invalid` - Mark slots invalid (adds `aria-invalid`). Defaults to `false`.
  * `on_complete` - LiveView event emitted when all slots are filled.
  * `class` - Additional CSS classes.

  ## Slots

  * `:group` - Optional custom grouping. Use `input_otp_slot/1` inside for full control.
  * `:separator` - Visual separator rendered between groups.

  ## Accessibility

  - Each slot has an `aria-label` ("Digit 1 of 6").
  - `aria-invalid` is set only when `invalid={true}` or there are errors.
  - The slots are one `role="group"` named by `label` and described by the description and errors.
  - First slot sets `autocomplete="one-time-code"`; a code a phone or a password manager puts in
    one slot is spread over all of them.
  - Arrow keys navigate between slots; Backspace moves to the previous slot.
  """

  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook

  attr(:field, Phoenix.HTML.FormField,
    default: nil,
    doc: "A form field, such as `@form[:code]`; gives the id, name, value and errors"
  )

  attr(:id, :string, default: nil, doc: "Unique identifier; required without `field`")
  attr(:name, :string, default: nil, doc: "Posted name; required without `field`")
  attr(:value, :any, default: nil, doc: "Current OTP value")
  attr(:label, :string, default: nil, doc: "Visible label; a click focuses the first slot")
  attr(:description, :string, default: nil, doc: "Help text under the label")
  attr(:errors, :list, default: [], doc: "Error messages; a `field`'s own are added")
  attr(:length, :integer, default: 6, doc: "Number of OTP slots")
  attr(:groups, :list, default: nil, doc: "Optional group sizes for generated slots")
  attr(:pattern, :string, default: "[0-9]", doc: "Single-character validation regex")
  attr(:placeholder, :string, default: nil, doc: "Slot placeholder")
  attr(:mask, :boolean, default: false, doc: "Use password fields")
  attr(:disabled, :boolean, default: false, doc: "Disable all slots")
  attr(:invalid, :boolean, default: false, doc: "Mark slots invalid")

  attr(:on_complete, :string,
    default: nil,
    doc: "LiveView event emitted when all slots are filled"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:rest, :global, include: ~w(autocomplete aria-label), doc: "Additional HTML attributes")

  slot(:group, doc: "Custom slot groups")
  slot(:separator, doc: "Visual separator between groups")

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  def input_otp(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    assigns
    |> assign(
      field: nil,
      id: assigns.id || field.id,
      name: assigns.name || field.name,
      value: if(is_nil(assigns.value), do: field.value, else: assigns.value),
      errors: assigns.errors ++ SutraUI.FieldError.messages(field)
    )
    |> input_otp()
  end

  def input_otp(%{id: nil}), do: raise(ArgumentError, "input_otp needs an `id` or a `field`")
  def input_otp(%{name: nil}), do: raise(ArgumentError, "input_otp needs a `name` or a `field`")

  def input_otp(%{label: nil, description: nil, errors: []} = assigns), do: slots(assigns)

  def input_otp(assigns) do
    description_id = assigns.description && "#{assigns.id}-description"
    error_id = if assigns.errors != [], do: "#{assigns.id}-error"
    label_id = assigns.label && "#{assigns.id}-label"

    describedby =
      [assigns.rest[:"aria-describedby"], description_id, error_id]
      |> Enum.reject(&(&1 in [nil, ""]))
      |> Enum.join(" ")

    rest =
      assigns.rest
      |> Map.put_new(:role, "group")
      |> then(&if(label_id, do: Map.put_new(&1, :"aria-labelledby", label_id), else: &1))
      |> then(&if(describedby != "", do: Map.put(&1, :"aria-describedby", describedby), else: &1))

    assigns =
      assign(assigns,
        rest: rest,
        invalid: assigns.invalid or assigns.errors != [],
        label_id: label_id,
        description_id: description_id,
        error_id: error_id
      )

    ~H"""
    <div class="fieldset mb-5 gap-1.5">
      <label :if={@label} id={@label_id} for={"#{@id}-0"} class="label">{@label}</label>
      <p :if={@description} id={@description_id} class="field-description">{@description}</p>
      {slots(assigns)}
      <div :if={@errors != []} id={@error_id}>
        <SutraUI.FieldError.error :for={msg <- @errors}>{msg}</SutraUI.FieldError.error>
      </div>
    </div>
    """
  end

  defp slots(assigns) do
    assigns = assign(assigns, :value, to_string(assigns.value))
    chars = String.graphemes(assigns.value)
    type = if assigns.mask, do: "password", else: "text"

    assigns =
      assigns
      |> assign(:chars, chars)
      |> assign(:type, type)
      |> assign(:slot_groups, slot_groups(assigns.length, assigns.groups))

    ~H"""
    <div
      id={@id}
      class={["input-otp", @class]}
      data-pattern={@pattern}
      data-length={@length}
      data-on-complete={@on_complete}
      data-value={@value}
      data-invalid={@invalid && "true"}
      phx-hook=".InputOTP"
      {@rest}
    >
      <%!-- A text input kept out of sight, not type="hidden": LiveView counts a hidden one as used
           at once, so an empty code would show its error before anyone typed. --%>
      <input
        type="text"
        name={@name}
        value={@value}
        hidden
        tabindex="-1"
        autocomplete="off"
        aria-hidden="true"
        data-otp-value
      />
      <%= if @group != [] do %>
        <%= for {group, idx} <- Enum.with_index(@group) do %>
          <div class="input-otp-group" role="group">
            {render_slot(group)}
          </div>
          <%= if idx < length(@group) - 1 && @separator != [] do %>
            <span class="input-otp-separator" aria-hidden="true">
              {render_slot(Enum.at(@separator, min(idx, length(@separator) - 1)))}
            </span>
          <% end %>
        <% end %>
      <% else %>
        <%= for {group_indexes, group_idx} <- Enum.with_index(@slot_groups) do %>
          <div class="input-otp-group" role="group">
            <%= for index <- group_indexes do %>
              <.input_otp_slot
                id={"#{@id}-#{index}"}
                index={index}
                type={@type}
                value={Enum.at(@chars, index)}
                placeholder={@placeholder}
                disabled={@disabled}
                invalid={@invalid}
                length={@length}
              />
            <% end %>
          </div>
          <%= if group_idx < length(@slot_groups) - 1 && @separator != [] do %>
            <span class="input-otp-separator" aria-hidden="true">
              {render_slot(Enum.at(@separator, min(group_idx, length(@separator) - 1)))}
            </span>
          <% end %>
        <% end %>
      <% end %>
    </div>

    <script :type={ColocatedHook} name=".InputOTP" runtime nonce={@nonce}>
      {
        mounted() {
          this.hidden = this.el.querySelector('[data-otp-value]');
          this.slots = Array.from(this.el.querySelectorAll('[data-otp-slot]'));
          this.pattern = new RegExp(this.el.dataset.pattern || '[0-9]');
          this.onComplete = this.el.dataset.onComplete;
          this.length = Number(this.el.dataset.length || this.slots.length);
          this.lastCompleteValue = null;
          this.code = this.hidden.value;
          this.served = this.el.dataset.value ?? '';
          this.sent = new Set();
          this.slotHandlers = [];

          this.slots.forEach((slot, index) => {
            const handlers = {
              input: (event) => this.handleInput(event, index),
              keydown: (event) => this.handleKeydown(event, index),
              paste: (event) => this.handlePaste(event, index)
            };
            this.slotHandlers.push({ slot, handlers });
            slot.addEventListener('input', handlers.input);
            slot.addEventListener('keydown', handlers.keydown);
            slot.addEventListener('paste', handlers.paste);
          });
        },

        destroyed() {
          this.slotHandlers?.forEach(({ slot, handlers }) => {
            slot.removeEventListener('input', handlers.input);
            slot.removeEventListener('keydown', handlers.keydown);
            slot.removeEventListener('paste', handlers.paste);
          });
          this.slotHandlers = [];
        },

        // A patch empties the posted field, which nobody types in, while the slots keep their
        // digits: put it back. A value of the server's own (a wrong code taken away) is another
        // thing: it shows in every slot. An echo of what was typed a moment ago is not.
        updated() {
          const value = this.el.dataset.value ?? '';
          if (value === this.code) this.sent.clear();
          if (value !== this.served && value !== this.code && !this.sent.has(value)) {
            const inside = this.slots.includes(document.activeElement);
            this.code = value;
            this.sent.clear();
            this.lastCompleteValue = null;
            this.slots.forEach((slot, i) => { slot.value = value[i] ?? ''; });
            if (inside) this.slots[Math.min(value.length, this.slots.length - 1)]?.focus();
          }
          this.served = value;
          this.hidden.value = this.code;
        },

        handleInput(event, index) {
          const allowed = (text) => (text || '').split('').filter((c) => this.pattern.test(c));
          const typed = allowed(event.data);
          const all = allowed(event.target.value);
          const code = typed.length > 1 ? typed : all;

          // A phone or a password manager puts the whole code in one slot: spread it out.
          if (code.length > 2) {
            this.fill(code, code.length >= this.slots.length ? 0 : index);
            return;
          }

          // Typed over a digit that was there: the new one counts.
          const value = typed[typed.length - 1] || all[all.length - 1] || '';
          event.target.value = value;
          this.syncHidden();
          if (value && this.slots[index + 1]) { this.slots[index + 1].focus(); this.slots[index + 1].select(); }
          this.maybeComplete();
        },

        handleKeydown(event, index) {
          if (event.key === 'Backspace' && !event.target.value && this.slots[index - 1]) {
            this.slots[index - 1].focus(); this.slots[index - 1].select();
          } else if (event.key === 'ArrowLeft' && this.slots[index - 1]) {
            event.preventDefault(); this.slots[index - 1].focus();
          } else if (event.key === 'ArrowRight' && this.slots[index + 1]) {
            event.preventDefault(); this.slots[index + 1].focus();
          }
        },

        handlePaste(event, index) {
          event.preventDefault();
          const chars = (event.clipboardData || window.clipboardData).getData('text').split('').filter((c) => this.pattern.test(c));
          if (chars.length) this.fill(chars, index);
        },

        fill(chars, from) {
          chars.forEach((c, o) => { if (this.slots[from + o]) this.slots[from + o].value = c; });
          this.syncHidden();
          this.slots[Math.min(from + chars.length, this.slots.length - 1)]?.focus();
          this.maybeComplete();
        },

        syncHidden() {
          this.sent.add(this.code);
          this.code = this.slots.map((s) => s.value).join('');
          this.hidden.value = this.code;
          this.hidden.dispatchEvent(new Event('input', { bubbles: true }));
          this.hidden.dispatchEvent(new Event('change', { bubbles: true }));
        },

        maybeComplete() {
          if (!this.onComplete) return;
          const value = this.slots.map((s) => s.value).join('');
          if (value.length !== this.length) {
            this.lastCompleteValue = null;
            return;
          }
          if (value !== this.lastCompleteValue) {
            this.lastCompleteValue = value;
            const target = this.el.getAttribute('phx-target');
            if (target) this.pushEventTo(target, this.onComplete, { value });
            else this.pushEvent(this.onComplete, { value });
          }
        }
      }
    </script>
    """
  end

  defp slot_groups(length, groups) when is_integer(length) and length > 0 and is_list(groups) do
    indexes = Enum.to_list(0..(length - 1))

    {grouped, remaining} =
      Enum.map_reduce(groups, indexes, fn size, remaining ->
        Enum.split(remaining, max(size, 0))
      end)

    grouped = Enum.reject(grouped, &(&1 == []))

    if remaining == [] do
      grouped
    else
      grouped ++ [remaining]
    end
  end

  defp slot_groups(length, _groups) when is_integer(length) and length > 0 do
    [Enum.to_list(0..(length - 1))]
  end

  defp slot_groups(_length, _groups), do: []

  attr(:index, :integer, required: true, doc: "Zero-based slot index")
  attr(:type, :string, default: "text", doc: "Input type — inherited from parent")
  attr(:value, :string, default: nil, doc: "Current slot value — inherited from parent")
  attr(:placeholder, :string, default: nil, doc: "Slot placeholder — inherited from parent")
  attr(:disabled, :boolean, default: false, doc: "Disabled state — inherited from parent")
  attr(:invalid, :boolean, default: false, doc: "Invalid state — inherited from parent")
  attr(:length, :integer, default: 6, doc: "Total slot count — for aria-label")
  attr(:class, :any, default: nil, doc: "Additional CSS classes")
  attr(:rest, :global, doc: "Additional HTML attributes")

  @doc """
  Renders a single OTP slot. Use inside a `:group` slot on `input_otp`.

  ## Examples

      <.input_otp_slot index={0} />
      <.input_otp_slot index={1} type="password" placeholder="•" />
  """
  def input_otp_slot(assigns) do
    ~H"""
    <input
      class={["input-otp-slot", @class]}
      type={@type}
      inputmode="numeric"
      autocomplete={if @index == 0, do: "one-time-code", else: "off"}
      value={@value}
      placeholder={@placeholder}
      disabled={@disabled}
      aria-invalid={@invalid && "true"}
      aria-label={SutraUI.Labels.get(:otp_digit, index: @index + 1, count: @length)}
      data-otp-slot
      data-index={@index}
      {@rest}
    />
    """
  end
end
