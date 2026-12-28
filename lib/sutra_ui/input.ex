defmodule SutraUI.Input do
  @moduledoc """
  Renders form input elements with label, description, and error handling.

  The unified form field component for Sutra UI. It covers the common Phoenix
  generator input patterns while using Sutra UI styling, and delegates richer
  controls to the focused Sutra UI components.

  ## Basic Usage

      # Simple text input
      <.input type="text" name="username" placeholder="Username" />

      # With label
      <.input type="email" name="email" label="Email" placeholder="you@example.com" />

      # With label and description
      <.input
        type="text"
        name="username"
        label="Username"
        description="This will be your public display name."
        placeholder="johndoe"
      />

  ## Phoenix Form Integration

  Pass a `Phoenix.HTML.FormField` via the `field` attribute to automatically
  extract the input's `id`, `name`, `value`, and validation errors:

      <.form for={@form} class="form" phx-submit="save">
        <.input field={@form[:email]} type="email" label="Email" />
        <.input field={@form[:password]} type="password" label="Password" />
        <.input
          field={@form[:bio]}
          type="textarea"
          label="Bio"
          description="Tell us about yourself."
        />
        <div class="flex justify-end">
          <.button type="submit">Save</.button>
        </div>
      </.form>

  Errors are displayed automatically when the field has been interacted with
  (via `Phoenix.Component.used_input?/1`), so errors won't flash on first render.

  ## Error Handling

  Errors can come from two sources:

  1. **Automatic** - from a `Phoenix.HTML.FormField` (Ecto changeset errors):

          <.input field={@form[:email]} type="email" label="Email" />

  2. **Manual** - via the `errors` attribute:

          <.input name="email" errors={["can't be blank"]} />

  When errors are present, the input gets `aria-invalid="true"` and error
  messages render below the input with a destructive icon.

  ## Input Types

  This component handles all standard HTML input types, with special handling for:

    * `type="checkbox"` - Delegates to `SutraUI.Checkbox` with hidden false value
    * `type="switch"` - Delegates to `SutraUI.Switch` (toggle with role="switch")
    * `type="date"`, `type="time"`, and `type="datetime-local"` with a `zone` - Render the
    `SutraUI.DatePicker` pickers (`native` keeps the browser's own control; a `datetime-local`
    without a `zone` stays native, because a wall time needs a place). `min`/`max` (dates), `step`
    (times), `rules`, `locale` and `zone` are passed on
  * `type="select"` - Renders `SutraUI.Select`: a real `<select>` with SutraUI's list on top
    * `type="textarea"` - Delegates to `SutraUI.Textarea`
    * `type="range"` - Delegates to `SutraUI.Slider` with colocated hook
    * `type="hidden"` - Renders just the input, no wrapper or label

  ### Type Examples

      # Select with options
      <.input
        type="select"
        name="country"
        label="Country"
        prompt="Select a country"
        options={[{"United States", "us"}, {"Canada", "ca"}]}
      />

      # Checkbox
      <.input type="checkbox" name="terms" label="I agree to the terms" />

      # Switch (toggle)
      <.input type="switch" name="notifications" label="Enable notifications" />

      # Textarea
      <.input type="textarea" name="bio" label="Bio" rows={4} />

      # Range slider
      <.input type="range" name="volume" label="Volume" min={0} max={100} />

  ## Select Types

  Every form select is `SutraUI.Select`: a real `<select>` (so forms, `phx-change`,
  `to_form` and no-JS work) that a hook shows as SutraUI's own list, a bottom sheet on
  phones. Pass `native` to keep only the browser's control.

  ### Select (via `<.input type="select">`)

  With label, description and errors, from a form field:

      <.input
        field={@form[:country]}
        type="select"
        label="Country"
        prompt="Select a country"
        options={[{"United States", "us"}, {"Canada", "ca"}]}
      />

  Options, prompt, option groups, `multiple`, `searchable` and the rest are documented in
  `SutraUI.Select`; this component adds the label, description and errors around it.

  See `SutraUI.Select` for more details.

  ## Complete Form Example

  Here is a realistic registration form demonstrating labels, descriptions,
  error handling, and multiple input types working together:

      defmodule MyAppWeb.RegistrationLive do
        use MyAppWeb, :live_view

        def mount(_params, _session, socket) do
          changeset = Accounts.change_user(%User{})
          {:ok, assign(socket, form: to_form(changeset))}
        end

        def handle_event("validate", %{"user" => params}, socket) do
          changeset =
            %User{}
            |> Accounts.change_user(params)
            |> Map.put(:action, :validate)

          {:noreply, assign(socket, form: to_form(changeset))}
        end

        def handle_event("save", %{"user" => params}, socket) do
          case Accounts.create_user(params) do
            {:ok, _user} -> {:noreply, push_navigate(socket, to: ~p"/dashboard")}
            {:error, changeset} -> {:noreply, assign(socket, form: to_form(changeset))}
          end
        end

        def render(assigns) do
          ~H\"\"\"
          <.form for={@form} class="form" phx-change="validate" phx-submit="save">
            <.input
              field={@form[:name]}
              label="Full Name"
              placeholder="Jane Smith"
            />
            <.input
              field={@form[:email]}
              type="email"
              label="Email"
              description="We'll send a confirmation link to this address."
              placeholder="jane@example.com"
            />
            <.input
              field={@form[:password]}
              type="password"
              label="Password"
              description="Must be at least 8 characters."
              placeholder="Create a password"
            />
            <.input
              field={@form[:role]}
              type="select"
              label="Role"
              prompt="Choose a role"
              options={[{"Developer", "dev"}, {"Designer", "design"}, {"Manager", "pm"}]}
            />
            <.input
              field={@form[:bio]}
              type="textarea"
              label="Bio"
              description="Brief description for your profile."
              rows={3}
            />
            <.input
              field={@form[:terms]}
              type="checkbox"
              label="I agree to the terms of service"
            />
            <.input
              field={@form[:newsletter]}
              type="switch"
              label="Subscribe to newsletter"
              description="Receive weekly updates about new features."
            />
            <div class="flex justify-end">
              <.button type="submit">Create Account</.button>
            </div>
          </.form>
          \"\"\"
        end
      end

  ## Accessibility

  - Labels are properly associated with inputs by a `<label>` around them or by its `for`
  - Description and error text are linked via `aria-describedby` when an input id is available
  - `aria-invalid` is automatically set when errors are present
  - Error messages are displayed below inputs with destructive styling
  - Switch inputs include `role="switch"` and use native checkbox checked state
  - Range inputs include `aria-valuemin`, `aria-valuemax`, `aria-valuenow`
  - Supports standard ARIA attributes via `:rest`
  """

  use Phoenix.Component

  alias Phoenix.HTML.FormField

  @doc """
  Renders an input with label, description, and error messages.

  A `Phoenix.HTML.FormField` may be passed as argument,
  which is used to retrieve the input name, id, and values.
  Otherwise all attributes may be passed explicitly.

  ## Examples

      <.input field={@form[:email]} type="email" label="Email" />
      <.input name="my-input" errors={["oh no!"]} />
      <.input field={@form[:username]} label="Username" description="Pick something unique." />
  """

  attr(:id, :any, default: nil, doc: "The id attribute for the input")
  attr(:name, :any, default: nil, doc: "The name attribute for the input")
  attr(:label, :string, default: nil, doc: "Label text - renders label before input")

  attr(:description, :string,
    default: nil,
    doc: "Helper text rendered below the label, above the input"
  )

  attr(:value, :any, default: nil, doc: "The value of the input")

  attr(:type, :string,
    default: "text",
    values: ~w(checkbox color date datetime-local email file hidden month number password
               range search select switch tel text textarea time url week)
  )

  attr(:field, FormField,
    doc: "A form field struct retrieved from the form, for example: @form[:email]"
  )

  attr(:errors, :list, default: [], doc: "List of error messages to display")
  attr(:checked, :boolean, doc: "The checked flag for checkbox inputs")
  attr(:prompt, :string, default: nil, doc: "The prompt for select inputs")
  attr(:options, :list, doc: "The options to pass to Phoenix.HTML.Form.options_for_select/2")
  attr(:multiple, :boolean, default: false, doc: "The multiple flag for select inputs")

  attr(:searchable, :any,
    default: nil,
    doc: "Select inputs: a search box in the list. `nil` from 10 options on, `true`/`false` force"
  )

  attr(:native, :boolean,
    default: false,
    doc: "Select inputs: only the browser's own `<select>`"
  )

  attr(:zone, :string,
    default: nil,
    doc: "`datetime-local` inputs: the place's IANA zone. Given, the input is a `datetime_picker`"
  )

  attr(:rules, :any,
    default: nil,
    doc: "Date and time inputs: a `SutraUI.DateRules` (or keyword list) for the picker"
  )

  attr(:locale, :string, default: nil, doc: "Date and time inputs: the picker's locale")

  attr(:presets, :any,
    default: [],
    doc: "Date inputs: quick choices over the calendar, as in `SutraUI.DatePicker`"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:nonce, :string,
    default: nil,
    doc: "Range inputs: CSP nonce for the slider's inline hook script"
  )

  attr(:rest, :global,
    include: ~w(accept autocomplete capture cols disabled form list max maxlength min minlength
                multiple pattern placeholder readonly required rows size step phx-debounce
                phx-mounted aria-label aria-describedby aria-invalid aria-required)
  )

  # FormField handler - extracts field data and recurses
  def input(%{field: %FormField{} = field} = assigns) do
    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, SutraUI.FieldError.messages(field))
    |> assign(
      :name,
      assigns.name || if(assigns.multiple, do: field.name <> "[]", else: field.name)
    )
    |> assign(:value, assigns.value || field.value)
    |> input()
  end

  # Hidden input - no wrapper, no label, no errors
  def input(%{type: "hidden"} = assigns) do
    ~H"""
    <input type="hidden" id={@id} name={@name} value={@value} {@rest} />
    """
  end

  # Checkbox input - delegates to SutraUI.Checkbox
  def input(%{type: "checkbox"} = assigns) do
    assigns =
      assigns
      |> assign_new(:checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)
      |> assign_field_accessibility()

    ~H"""
    <div class="fieldset mb-5 gap-1.5">
      <label class="flex items-center gap-2 cursor-pointer">
        <input
          type="hidden"
          name={@name}
          value="false"
          disabled={@rest[:disabled]}
          form={@rest[:form]}
        />
        <SutraUI.Checkbox.checkbox
          name={@name}
          value="true"
          checked={@checked}
          class={@class}
          id={@id}
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@describedby}
          {@rest}
        />
        <span :if={@label} class="label">{@label}</span>
      </label>
      <p :if={@description} id={@description_id} class="field-description mt-1">{@description}</p>
      <div :if={@errors != []} id={@error_id}>
        <.error :for={msg <- @errors}>{msg}</.error>
      </div>
    </div>
    """
  end

  # Select input - SutraUI.Select: a real <select> with the styled list on top (the <select>
  # alone when there is neither `id` nor `name`: the list needs an id for its hook)
  def input(%{type: "select"} = assigns) do
    assigns =
      assigns
      |> assign(
        :id,
        assigns.id || id_from_name(assigns.name)
      )
      |> assign_field_accessibility()

    ~H"""
    <div class="fieldset mb-5 gap-1.5">
      <label :if={@label} for={@id} class="label">{@label}</label>
      <p :if={@description} id={@description_id} class="field-description">
        {@description}
      </p>
      <SutraUI.Select.select
        id={@id}
        name={@name}
        value={@value}
        options={@options}
        prompt={@prompt}
        multiple={@multiple}
        searchable={@searchable}
        native={@native || is_nil(@id)}
        label={@label}
        class={@class}
        aria-invalid={@errors != [] && "true"}
        aria-describedby={@describedby}
        {@rest}
      />
      <div :if={@errors != []} id={@error_id}>
        <.error :for={msg <- @errors}>{msg}</.error>
      </div>
    </div>
    """
  end

  # Date, time and (with a `zone`) datetime-local inputs - the SutraUI.DatePicker pickers. The
  # picker draws the same field group, so it is not wrapped again. `native` keeps the browser's
  # own control, and so does a datetime-local without a zone (a wall time needs a place). An input
  # with neither `id` nor `name` stays native too: a picker needs an id for its hook.
  def input(%{type: type, native: false, id: id, name: name} = assigns)
      when (id != nil or name != nil) and
             (type in ["date", "time"] or (type == "datetime-local" and assigns.zone != nil)) do
    assigns =
      assigns
      |> assign(
        :id,
        assigns.id || id_from_name(assigns.name)
      )
      |> assign(:picker_rules, picker_rules(assigns))
      |> assign(
        :picker_rest,
        Map.take(assigns.rest, [:required, :form, :disabled, :"phx-change"])
      )

    ~H"""
    <SutraUI.DatePicker.date_picker
      :if={@type == "date"}
      id={@id}
      name={@name}
      value={@value}
      label={@label}
      description={@description}
      errors={@errors}
      rules={@picker_rules}
      locale={@locale}
      presets={@presets}
      disabled={@rest[:disabled] == true}
      class={@class}
      {@picker_rest}
    />
    <SutraUI.DatePicker.time_picker
      :if={@type == "time"}
      id={@id}
      name={@name}
      value={@value}
      label={@label}
      description={@description}
      errors={@errors}
      rules={@picker_rules}
      step={picker_step(@rest)}
      disabled={@rest[:disabled] == true}
      class={@class}
      {@picker_rest}
    />
    <SutraUI.DatePicker.datetime_picker
      :if={@type == "datetime-local"}
      id={@id}
      name={@name}
      value={@value}
      label={@label}
      description={@description}
      errors={@errors}
      zone={@zone}
      rules={@picker_rules}
      locale={@locale}
      presets={@presets}
      step={picker_step(@rest)}
      disabled={@rest[:disabled] == true}
      class={@class}
      {@picker_rest}
    />
    """
  end

  # Textarea input - delegates to SutraUI.Textarea
  def input(%{type: "textarea"} = assigns) do
    assigns = assign_field_accessibility(assigns)

    ~H"""
    <div class="fieldset mb-5 gap-1.5">
      <label>
        <span :if={@label} class="label mb-1.5">{@label}</span>
        <p :if={@description} id={@description_id} class="field-description mb-1.5">
          {@description}
        </p>
        <SutraUI.Textarea.textarea
          id={@id}
          name={@name}
          value={@value}
          class={@class}
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@describedby}
          {@rest}
        />
      </label>
      <div :if={@errors != []} id={@error_id}>
        <.error :for={msg <- @errors}>{msg}</.error>
      </div>
    </div>
    """
  end

  # Switch input - delegates to SutraUI.Switch
  def input(%{type: "switch"} = assigns) do
    assigns =
      assigns
      |> assign_new(:checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)
      |> assign_field_accessibility()

    ~H"""
    <div class="fieldset mb-5 gap-1.5">
      <label class="flex items-center gap-3 cursor-pointer">
        <input
          type="hidden"
          name={@name}
          value="false"
          disabled={@rest[:disabled]}
          form={@rest[:form]}
        />
        <SutraUI.Switch.switch
          name={@name}
          value="true"
          checked={@checked}
          class={@class}
          id={@id}
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@describedby}
          {@rest}
        />
        <span :if={@label} class="label">{@label}</span>
      </label>
      <p :if={@description} id={@description_id} class="field-description mt-1">{@description}</p>
      <div :if={@errors != []} id={@error_id}>
        <.error :for={msg <- @errors}>{msg}</.error>
      </div>
    </div>
    """
  end

  # Range input - delegates to SutraUI.Slider
  def input(%{type: "range"} = assigns) do
    assigns =
      assigns
      |> assign(:id, assigns.id || id_from_name(assigns.name) || "range")
      |> assign(:slider_value, assigns.value || 50)
      |> assign_field_accessibility()

    ~H"""
    <div class="fieldset mb-5 gap-1.5">
      <label :if={@label} for={@id} class="label">{@label}</label>
      <p :if={@description} id={@description_id} class="field-description">
        {@description}
      </p>
      <SutraUI.Slider.slider
        id={@id}
        name={@name}
        value={@slider_value}
        class={@class}
        nonce={@nonce}
        aria-invalid={@errors != [] && "true"}
        aria-describedby={@describedby}
        {@rest}
      />
      <div :if={@errors != []} id={@error_id}>
        <.error :for={msg <- @errors}>{msg}</.error>
      </div>
    </div>
    """
  end

  # All other inputs: text, email, password, number, date, etc.
  def input(assigns) do
    assigns = assign_field_accessibility(assigns)

    ~H"""
    <div class="fieldset mb-5 gap-1.5">
      <label>
        <span :if={@label} class="label mb-1.5">{@label}</span>
        <p :if={@description} id={@description_id} class="field-description mb-1.5">
          {@description}
        </p>
        <input
          type={@type}
          name={@name}
          id={@id}
          value={Phoenix.HTML.Form.normalize_value(@type, @value)}
          class={["input w-full", @class]}
          multiple={@multiple}
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@describedby}
          {@rest}
        />
      </label>
      <div :if={@errors != []} id={@error_id}>
        <.error :for={msg <- @errors}>{msg}</.error>
      </div>
    </div>
    """
  end

  defp id_from_name(nil), do: nil

  defp id_from_name(name),
    do: name |> to_string() |> String.replace(~r/[^A-Za-z0-9_-]+/, "_") |> String.trim("_")

  # `min` and `max` of the browser input become the picker's rules (an explicit `rules` wins).
  defp picker_rules(%{rules: rules}) when rules != nil, do: rules

  defp picker_rules(%{rest: rest}) do
    bound = fn key ->
      with value when is_binary(value) <- rest[key],
           {:ok, date} <- value |> String.slice(0, 10) |> Date.from_iso8601() do
        date
      else
        _ -> nil
      end
    end

    [min: bound.(:min), max: bound.(:max)]
  end

  # The browser's `step` is in seconds; the picker's, in minutes.
  defp picker_step(%{step: seconds}) when is_binary(seconds) or is_integer(seconds) do
    case Integer.parse(to_string(seconds)) do
      {n, _} when n >= 60 -> div(n, 60)
      _ -> nil
    end
  end

  defp picker_step(_rest), do: nil

  # Assigns IDs for field helper/error text and links them through aria-describedby.
  defp assign_field_accessibility(assigns) do
    description_id =
      if assigns.description && assigns.id, do: "#{assigns.id}-description"

    error_id =
      if assigns.errors != [] && assigns.id, do: "#{assigns.id}-error"

    {explicit_describedby, rest} = pop_describedby(assigns.rest)

    describedby =
      [explicit_describedby, description_id, error_id]
      |> Enum.reject(&blank?/1)
      |> Enum.join(" ")
      |> case do
        "" -> nil
        value -> value
      end

    assigns
    |> assign(:description_id, description_id)
    |> assign(:error_id, error_id)
    |> assign(:describedby, describedby)
    |> assign(:rest, rest)
  end

  defp pop_describedby(rest) when is_map(rest) do
    explicit = Map.get(rest, :"aria-describedby") || Map.get(rest, "aria-describedby")
    {explicit, Map.drop(rest, [:"aria-describedby", "aria-describedby"])}
  end

  defp blank?(nil), do: true
  defp blank?(""), do: true
  defp blank?(_), do: false

  # Renders an error message with icon.
  defp error(assigns), do: SutraUI.FieldError.error(assigns)

  @doc """
  Turns a changeset error into text.

  In English by default. To translate errors, name your app's own function. Phoenix generates
  one in `core_components.ex`; copy it to a module that stays:

      config :sutra_ui, error_translator: {MyAppWeb.Errors, :translate_error}
  """
  def translate_error({msg, opts} = error) do
    case Application.get_env(:sutra_ui, :error_translator) do
      {module, function} ->
        apply(module, function, [error])

      nil ->
        Enum.reduce(opts, msg, fn {key, value}, acc ->
          String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
        end)
    end
  end

  @doc """
  Translates the errors for a field from a keyword list of errors.
  """
  def translate_errors(errors, field) when is_list(errors) do
    for {^field, {msg, opts}} <- errors, do: translate_error({msg, opts})
  end
end
