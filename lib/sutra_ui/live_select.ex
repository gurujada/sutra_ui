defmodule SutraUI.LiveSelect do
  @moduledoc """
  A searchable selection component with single, tags, and quick_tags modes.

  ## Basic Usage

      <.live_component
        module={SutraUI.LiveSelect}
        id="city-select"
        field={@form[:city]}
      />

  ## Handling Search Events

  When the user types, the JS hook sends a `live_select_change` event directly to the parent
  (or the target specified by `phx-target`):

      def handle_event("live_select_change", %{"text" => text, "id" => id, "field" => field}, socket) do
        options = MyApp.search_cities(text)
        send_update(SutraUI.LiveSelect, id: id, options: options)
        {:noreply, socket}
      end

  > If your form is in a LiveComponent, add `phx-target={@myself}` to LiveSelect.

  ## Handling Selection Changes

  Selection changes are communicated via the form's standard `phx-change` event.
  Hidden inputs use structured names with plain submitted values:

      def handle_event("form_change", params, socket) do
        # Single mode: params["city"] is %{"value" => "nyc"}
        city = SutraUI.LiveSelect.decode(params["city"])
        # => "nyc"

        # Tags mode: params["tags"] is %{"id" => ["elixir", "phoenix"]}
        tags = SutraUI.LiveSelect.decode(params["tags"])
        # => ["elixir", "phoenix"]

        {:noreply, assign(socket, city: city, tags: tags)}
      end

  ## Attributes

  | Attribute | Type | Default | Description |
  |-----------|------|---------|-------------|
  | `id` | `string` | required | Unique identifier for the component |
  | `field` | `Phoenix.HTML.FormField.t()` | required | Form field for the hidden input |
  | `label` | `string` | `nil` | Visible label |
  | `description` | `string` | `nil` | Text under the label |
  | `errors` | `list` | `[]` | Messages; a `field`'s own show once it is used |
  | `value` | any | the field's | The first choice |
  | `nonce` | `string` | `nil` | CSP nonce for the inline hook script |
  | `mode` | `:single \| :tags \| :quick_tags` | `:single` | Selection mode |
  | `placeholder` | `string` | `nil` | Placeholder text for the input |
  | `disabled` | `boolean` | `false` | Disable the input |
  | `allow_clear` | `boolean` | `false` | Show clear button (single mode) |
  | `debounce` | `integer` | `100` | Debounce time in ms for search |
  | `update_min_len` | `integer` | `1` | Minimum characters before search |
  | `user_defined_options` | `boolean` | `false` | Allow creating tags by typing (tags modes) |
  | `max_selectable` | `integer` | `0` | Max tags allowed (0 = unlimited) |
  | `phx-target` | selector or `@myself` | `nil` | Target for search events (for LiveComponents) |
  | `class` | `string` | `nil` | Additional CSS classes |
  | `value_mapper` | `function` | `& &1` | Function to map form values to options (for Ecto) |

  ## Options Format

  Options can be provided in many formats:

      # Simple strings/atoms/numbers (label = value)
      ["New York", "Los Angeles", "Chicago"]

      # Tuples {label, value}
      [{"New York", "nyc"}, {"Los Angeles", %{lat: 34.05, lng: -118.24}}]

      # Tuples with disabled flag {label, value, disabled}
      [{"New York", "nyc", false}, {"Coming Soon", "tbd", true}]

      # Maps with :label and :value
      [%{label: "New York", value: "nyc"}]

      # Maps with :key (alias for :label) and :value
      [%{key: "New York", value: "nyc"}]

      # Maps with :value only (value becomes label)
      [%{value: "nyc"}]

      # Keywords
      [[label: "New York", value: "nyc"]]

      # Map as options (sorted, keys become labels)
      %{NYC: "nyc", LA: "la"}

  ### Optional Fields

      %{
        label: "New York",       # Required
        value: "nyc",            # Required
        disabled: true,          # Cannot be selected
        sticky: true,            # Cannot be removed (tags mode)
        tag_label: "NY"          # Alternative label for tag display
      }

  ### Duplicate Detection

  LiveSelect prevents duplicate selections by comparing the `value` field, not the `label`.
  This means two options with the same value but different labels are considered duplicates:

      # These are considered the same option (same value)
      %{label: "New York", value: "nyc"}
      %{label: "NYC", value: "nyc"}

      # These are different options (different values)
      %{label: "New York", value: "new_york"}
      %{label: "New York", value: "nyc"}

  This is intentional - the `value` is the semantic identifier, while `label` is just for display.

  ## Modes

  - `:single` - Select one option, input shows selected label
  - `:tags` - Multi-select with removable tags, dropdown closes on select
  - `:quick_tags` - Multi-select, dropdown stays open for rapid selection

  ## Slots

      <.live_component module={SutraUI.LiveSelect} id="city-select" field={@form[:city]}>
        <:option :let={option}>
          <span class="font-bold"><%= option.label %></span>
        </:option>
        <:tag :let={option}>
          <span><%= option.tag_label || option.label %></span>
        </:tag>
      </.live_component>

  ## Complete Examples

  ### Single Select with Search

      # In your LiveView
      def mount(_params, _session, socket) do
        {:ok, assign(socket, form: to_form(%{"city" => nil}))}
      end

      def handle_event("live_select_change", %{"text" => text, "id" => id}, socket) do
        options = Repo.all(from c in City, where: ilike(c.name, ^"%\#{text}%"), limit: 10)
        send_update(SutraUI.LiveSelect, id: id, options: Enum.map(options, &{&1.name, &1.id}))
        {:noreply, socket}
      end

      # In your template
      <form phx-change="form_change">
        <.live_component
          module={SutraUI.LiveSelect}
          id="city-select"
          field={@form[:city]}
          placeholder="Search cities..."
          allow_clear
        />
      </form>

  ### Tags Mode with Max Selection

      <.live_component
        module={SutraUI.LiveSelect}
        id="tags-select"
        field={@form[:tags]}
        mode={:tags}
        placeholder="Add tags..."
        max_selectable={5}
      />

  ### User-Defined Tags (Quick Tags)

      <.live_component
        module={SutraUI.LiveSelect}
        id="custom-tags"
        field={@form[:custom_tags]}
        mode={:quick_tags}
        placeholder="Type and press Enter..."
        user_defined_options
      />

  ## Keyboard Navigation

  - `ArrowDown` / `ArrowUp` - Navigate options
  - `Enter` - Select highlighted option (or create tag if `user_defined_options`)
  - `Escape` - Close dropdown
  - `Backspace` - Remove last tag (when input is empty, tags mode)

  ## Styling

  LiveSelect uses CSS classes from `sutra_ui.css`. The main classes are:

  - `.live-select` - Container element
  - `.live-select-input` - Text input field
  - `.live-select-dropdown` - Dropdown container
  - `.live-select-option` - Individual option
  - `.live-select-option-selected` - Selected option (in quick_tags mode)
  - `.live-select-option-disabled` - Disabled option
  - `.live-select-tags` - Tags container
  - `.live-select-tag` - Individual tag
  - `.live-select-tag-remove` - Tag remove button
  - `.live-select-clear` - Clear button (single mode)

  To customize, override these classes in your CSS. Pass additional classes via the `class` attribute.

  ## Decoding Submitted Values

  Use `decode/1` on the submitted form params. Current hidden inputs submit
  plain values; legacy JSON strings are still decoded for backwards
  compatibility.

      def handle_event("save", %{"form" => params}, socket) do
        params = update_in(params, ["city"], &SutraUI.LiveSelect.decode/1)
        # ...
      end

  ## Programmatic Value Setting

  Set initial selection via the `value` attribute in your template:

      <.live_component
        module={SutraUI.LiveSelect}
        id="city-select"
        field={@form[:city]}
        value={@initial_city}
      />

  The `value` attribute only applies on initial mount. To update selection after mount
  (e.g., to clear it), use `send_update/2` with `reset_value`:

      # Clear selection
      send_update(SutraUI.LiveSelect, id: "city-select", reset_value: [])

      # Set new selection
      send_update(SutraUI.LiveSelect, id: "tags-select", reset_value: [
        %{label: "Tag1", value: "t1"},
        %{label: "Tag2", value: "t2"}
      ])

  ## Using with Ecto Embeds

  Use stable IDs or string tokens as submitted values, then load or build embed
  data in the parent LiveView. `value_mapper` is useful for rendering initial
  values as options:

      # Schema
      embedded_schema do
        embeds_many(:cities, City, on_replace: :delete)
      end

      # Template
      <.live_component
        module={SutraUI.LiveSelect}
        id="cities-select"
        field={@form[:cities]}
        mode={:tags}
        value_mapper={&city_to_option/1}
      />

      # Helper
      defp city_to_option(%City{name: name} = city) do
        %{label: name, value: city.id}
      end

      # Handle form change
      def handle_event("form_change", params, socket) do
        city_ids = SutraUI.LiveSelect.decode(params["form"]["cities"])
        params = put_in(params, ["form", "city_ids"], city_ids)
        changeset = MyForm.changeset(params)
        {:noreply, assign(socket, form: to_form(changeset))}
      end

  ## Using with Ecto Associations

  For `belongs_to` associations, map the foreign key:

      # Schema
      schema "posts" do
        belongs_to :category, Category
      end

      # Template
      <.live_component
        module={SutraUI.LiveSelect}
        id="category-select"
        field={@form[:category_id]}
        placeholder="Select category..."
      />

      # Handle search
      def handle_event("live_select_change", %{"text" => text, "id" => id}, socket) do
        categories = Repo.all(from c in Category, where: ilike(c.name, ^"%\#{text}%"), limit: 10)
        options = Enum.map(categories, &{&1.name, &1.id})
        send_update(SutraUI.LiveSelect, id: id, options: options)
        {:noreply, socket}
      end

      # Handle form change - extract just the value (id)
      def handle_event("form_change", %{"post" => params}, socket) do
        category_id = SutraUI.LiveSelect.decode(params["category_id"])

        changeset = Post.changeset(socket.assigns.post, %{params | "category_id" => category_id})
        {:noreply, assign(socket, form: to_form(changeset))}
      end

  For `many_to_many` associations with tags mode:

      # Schema
      schema "posts" do
        many_to_many :tags, Tag, join_through: "posts_tags", on_replace: :delete
      end

      # Template
      <.live_component
        module={SutraUI.LiveSelect}
        id="tags-select"
        field={@form[:tag_ids]}
        mode={:tags}
        placeholder="Add tags..."
      />

      # Handle form change - extract tag IDs
      def handle_event("form_change", %{"post" => params}, socket) do
        tag_ids =
          params["tag_ids"]
          |> SutraUI.LiveSelect.decode()
          |> Enum.reject(&(&1 in ["", nil]))

        # Load tags and put_assoc in changeset
        tags = Repo.all(from t in Tag, where: t.id in ^tag_ids)
        changeset =
          socket.assigns.post
          |> Post.changeset(params)
          |> Ecto.Changeset.put_assoc(:tags, tags)

        {:noreply, assign(socket, form: to_form(changeset))}
      end

  ## Styling Guide

  LiveSelect is styled via CSS classes defined in `sutra_ui.css`. To customize:

  ### Override Default Styles

  Target the CSS classes directly in your application CSS:

      /* Custom dropdown styling */
      .live-select-dropdown {
        max-height: 300px;
        border: 1px solid var(--border);
        border-radius: 8px;
      }

      /* Custom option hover state */
      .live-select-option[data-active="true"] {
        background-color: var(--accent);
      }

      /* Custom tag styling */
      .live-select-tag {
        background-color: var(--primary);
        color: var(--primary-foreground);
        border-radius: 9999px;
        padding: 2px 8px;
      }

  ### Add Custom Classes

  Pass additional classes via the `class` attribute:

      <.live_component
        module={SutraUI.LiveSelect}
        id="styled-select"
        field={@form[:city]}
        class="my-custom-select"
      />

  Then style with:

      .my-custom-select .live-select-input {
        font-size: 1.125rem;
      }

  ### Theme Tokens

  LiveSelect uses the shared Sutra UI theme tokens (`--background`, `--input`,
  `--popover`, `--accent`, `--primary`, and related foreground tokens). Override
  those tokens for broad theming, or target the `.live-select-*` classes for a
  one-off customization.

  ## Testing LiveViews with LiveSelect

  ### Unit Testing decode/1 and normalize_options/1

      test "decodes single selection" do
        encoded = ~s({"label":"NYC","value":"nyc"})
        assert SutraUI.LiveSelect.decode(encoded) == %{"label" => "NYC", "value" => "nyc"}
      end

      test "decodes tags selection" do
        encoded = [~s({"label":"A","value":"a"}), ~s({"label":"B","value":"b"})]
        decoded = SutraUI.LiveSelect.decode(encoded)
        assert length(decoded) == 2
      end

  ### LiveView Integration Testing

  Use `Phoenix.LiveViewTest` to test the full flow:

      defmodule MyAppWeb.CitySelectLiveTest do
        use MyAppWeb.ConnCase, async: true
        import Phoenix.LiveViewTest

        test "searches and selects a city", %{conn: conn} do
          {:ok, view, _html} = live(conn, ~p"/cities")

          # Simulate the hook event sent as the user types
          render_hook(view, "live_select_change", %{
            "text" => "new",
            "id" => "city-select",
            "field" => "city"
          })

          # Assert options are displayed
          assert render(view) =~ "New York"
        end
      end

  ### Testing Form Submission

      test "submits form with selected value", %{conn: conn} do
        {:ok, view, _html} = live(conn, ~p"/cities")

        # Simulate selection by submitting the structured hidden input shape
        view
        |> form("#city-form")
        |> render_submit(%{"form" => %{"city" => %{"value" => "nyc"}}})

        # Assert the selection was processed
        assert render(view) =~ "Selected: NYC"
      end

  ## Troubleshooting

  ### Search event not firing

  - Ensure `update_min_len` is set appropriately (default: 1)
  - Check browser console for JS errors
  - Verify the LiveView is handling `live_select_change` event

  ### Selection not updating form

  - Ensure your form has `phx-change` handler
  - Check that hidden input is being updated (inspect DOM)
  - Verify you're decoding the submitted value with `decode/1`

  ### Options not appearing

  - Ensure `send_update/2` is called with correct `id`
  - Check that options are in a valid format (see Options Format section)
  - Verify the component received options by inspecting assigns

  ### LiveComponent target issues

  If LiveSelect is inside a LiveComponent, add `phx-target`:

      <.live_component
        module={SutraUI.LiveSelect}
        id="city-select"
        field={@form[:city]}
        phx-target={@myself}
      />

  And handle the event in your LiveComponent:

      def handle_event("live_select_change", params, socket) do
        # ...
      end

  ### Crash recovery not working

  LiveSelect stores selection in the JS hook and sends a `recover` event on reconnect.
  If recovery fails:

  - Check browser console for errors during reconnect
  - Ensure your LiveView doesn't clear component state on mount
  - Verify the component `id` remains consistent across reconnects

  ### Empty selection submitting `[""]` instead of `[]`

  This is expected HTML behavior for empty array inputs. Handle it in your code:

      def handle_event("form_change", %{"tags" => tags}, socket) do
        tags =
          tags
          |> SutraUI.LiveSelect.decode()
          |> Enum.reject(&(&1 == "" or &1 == nil))

        # ...
      end

  ### Performance with large option lists

  - Limit options returned from search (e.g., `limit: 20`)
  - Increase `debounce` to reduce server calls (e.g., `debounce={300}`)
  - Consider virtual scrolling for very large lists (not built-in)
  """

  use Phoenix.LiveComponent

  alias Phoenix.LiveView.ColocatedHook

  # ============================================================================
  # Public API
  # ============================================================================

  @doc """
  Extracts the selected value from form params.

  Hidden inputs now use plain values (not JSON). Form params arrive as:
  - Single mode: `%{"value" => "nyc", "label" => "New York"}` → returns `"nyc"`
  - Tags mode: `%{"id" => ["nyc", "london"]}` → returns `["nyc", "london"]`
  - Legacy JSON strings are still decoded for backwards compatibility.

  ## Examples

      iex> SutraUI.LiveSelect.decode(nil)
      []

      iex> SutraUI.LiveSelect.decode("")
      nil

      iex> SutraUI.LiveSelect.decode(%{"value" => "nyc", "label" => "New York"})
      "nyc"

      iex> SutraUI.LiveSelect.decode(%{"id" => ["nyc", "london"]})
      ["nyc", "london"]

      iex> SutraUI.LiveSelect.decode("nyc")
      "nyc"
  """
  def decode(nil), do: []
  def decode(""), do: nil
  def decode(%{"value" => value}), do: value
  def decode(%{"id" => ids}) when is_list(ids), do: ids

  def decode(values) when is_list(values) do
    Enum.map(values, &json_decode/1)
  end

  def decode(value) when is_binary(value) do
    json_decode(value)
  end

  defp json_decode(value) do
    json = Phoenix.json_library()

    case json.decode(value) do
      {:ok, decoded} -> decoded
      {:error, _} -> value
    end
  end

  @doc """
  Normalizes a list of options into a consistent format.

  This is useful for pre-processing options before passing them to
  `send_update/2`. Each option is normalized to a map with `:label`, `:value` and
  `:disabled`, and for maps and keyword lists `:sticky` and `:tag_label`.

  ## Examples

      iex> SutraUI.LiveSelect.normalize_options(["NYC", "LA"])
      [%{label: "NYC", value: "NYC", disabled: false},
       %{label: "LA", value: "LA", disabled: false}]

      iex> SutraUI.LiveSelect.normalize_options([{"New York", "nyc"}])
      [%{label: "New York", value: "nyc", disabled: false}]
  """
  def normalize_options(options), do: do_normalize_options(options)

  # ============================================================================
  # LiveComponent Callbacks
  # ============================================================================

  @attributes [
    nonce: nil,
    "phx-target": nil,
    mode: :single,
    field: nil,
    label: nil,
    description: nil,
    errors: [],
    placeholder: nil,
    disabled: false,
    allow_clear: false,
    debounce: 100,
    update_min_len: 1,
    class: nil,
    option: [],
    tag: [],
    user_defined_options: false,
    max_selectable: 0,
    value_mapper: &Function.identity/1
  ]

  @impl true
  def mount(socket) do
    {:ok,
     assign(socket,
       options: [],
       answers: 0,
       selection: [],
       value_mapper: & &1,
       mounted: false
     )}
  end

  @impl true
  def update(assigns, socket) do
    # A `send_update` carries only what changes; a parent render carries every attribute.
    socket =
      Enum.reduce(@attributes, assign(socket, :id, assigns[:id]), fn {key, default}, socket ->
        case assigns do
          %{^key => nil} -> assign(socket, key, default)
          %{^key => value} -> assign(socket, key, value)
          _ -> assign_new(socket, key, fn -> default end)
        end
      end)

    # Handle send_update with options
    socket =
      if Map.has_key?(assigns, :options) do
        # Counted, so the browser hears of an answer that changes nothing: still no matches.
        assign(socket,
          options: do_normalize_options(assigns.options),
          answers: socket.assigns.answers + 1
        )
      else
        socket
      end

    # Handle value assign for setting selection
    # - For initial mount (via template value={}): just set selection, don't push event
    #   (the HTML is already rendered correctly, JS will sync on mount)
    # - For explicit reset (via send_update reset_value): set selection AND push event
    #   (this triggers JS to update input and dispatch form change)
    # - For restore_selection: set selection and push restore event (no form change - just UI update)
    socket =
      cond do
        # Restore selection from URL params (via send_update restore_selection: [...])
        # Don't dispatch form change - just update UI state
        Map.has_key?(assigns, :restore_selection) ->
          socket
          |> set_selection(assigns.restore_selection)
          |> push_restore()

        # Explicit reset via send_update(Module, id: id, reset_value: [...])
        Map.has_key?(assigns, :reset_value) ->
          socket
          |> set_selection(assigns.reset_value)
          |> push_selected()

        # Initial value on first mount only (mounted == false): `value`, or the field's own.
        # Don't push_selected - JS will read from rendered HTML on mount
        socket.assigns.mounted == false ->
          socket
          |> set_selection(Map.get_lazy(assigns, :value, fn -> field_value(assigns[:field]) end))
          |> assign(:mounted, true)

        true ->
          socket
      end

    {:ok, socket}
  end

  # ============================================================================
  # Server Events (4 total: select, remove, clear, recover)
  # ============================================================================

  @impl true
  def handle_event("select", %{"index" => index}, socket) do
    index = to_integer(index)

    case Enum.at(socket.assigns.options, index) do
      nil ->
        {:noreply, socket}

      %{disabled: true} ->
        {:noreply, socket}

      option ->
        socket = add_to_selection(socket, option)
        {:noreply, push_selected(socket)}
    end
  end

  # Typing over the choice drops it. The browser already did: an answer would erase the new text.
  def handle_event("typing", _params, socket), do: {:noreply, assign(socket, :selection, [])}

  # User-defined option: create from typed text
  def handle_event("select", %{"text" => text}, socket) do
    text = String.trim(text)

    if socket.assigns.user_defined_options && text != "" do
      option = %{label: text, value: text, disabled: false}

      if already_selected?(option, socket.assigns.selection) do
        {:noreply, socket}
      else
        socket = add_to_selection(socket, option)
        {:noreply, push_selected(socket)}
      end
    else
      {:noreply, socket}
    end
  end

  def handle_event("remove", %{"index" => index}, socket) do
    index = to_integer(index)

    # Check if tag is sticky
    case Enum.at(socket.assigns.selection, index) do
      %{sticky: true} ->
        {:noreply, socket}

      _ ->
        socket = update(socket, :selection, &List.delete_at(&1, index))
        {:noreply, push_selected(socket)}
    end
  end

  def handle_event("clear", _params, socket) do
    # Keep sticky tags when clearing
    sticky_tags = Enum.filter(socket.assigns.selection, &(&1[:sticky] == true))
    socket = assign(socket, :selection, sticky_tags)
    {:noreply, push_selected(socket)}
  end

  # Crash recovery: JS pushes cached selection back after reconnect
  def handle_event("recover", %{"selection" => selection}, socket) do
    selection =
      selection
      |> Enum.map(&normalize_recovered_option/1)
      |> Enum.reject(&is_nil/1)

    socket = assign(socket, :selection, selection)
    {:noreply, socket}
  end

  # Catch-all for unknown events
  def handle_event(_event, _params, socket) do
    {:noreply, socket}
  end

  # ============================================================================
  # Selection Logic
  # ============================================================================

  defp add_to_selection(socket, option) do
    case socket.assigns.mode do
      :single ->
        assign(socket, :selection, [option])

      mode when mode in [:tags, :quick_tags] ->
        if already_selected?(option, socket.assigns.selection) do
          # In quick_tags mode, toggle off (unless sticky)
          if mode == :quick_tags && option[:sticky] != true do
            idx = Enum.find_index(socket.assigns.selection, &(&1.value == option.value))
            update(socket, :selection, &List.delete_at(&1, idx))
          else
            socket
          end
        else
          # Check max_selectable limit (0 = unlimited)
          max = socket.assigns.max_selectable
          current_count = length(socket.assigns.selection)

          if max == 0 || current_count < max do
            update(socket, :selection, &(&1 ++ [option]))
          else
            socket
          end
        end
    end
  end

  defp already_selected?(option, selection) do
    Enum.any?(selection, &same?(&1.value, option.value))
  end

  defp field_value(%Phoenix.HTML.FormField{value: %{"value" => value}}), do: blank_to_nil(value)

  defp field_value(%Phoenix.HTML.FormField{value: %{"id" => ids}}) when is_list(ids),
    do: Enum.reject(ids, &(&1 == ""))

  defp field_value(%Phoenix.HTML.FormField{value: value}) when not is_map(value),
    do: blank_to_nil(value)

  defp field_value(_field), do: nil

  defp blank_to_nil(""), do: nil
  defp blank_to_nil(value), do: value

  defp set_selection(socket, nil), do: assign(socket, :selection, [])

  defp set_selection(socket, values) when is_list(values) do
    selection =
      values
      |> Enum.map(&normalize_selection_value(&1, socket.assigns))
      |> Enum.reject(&is_nil/1)

    assign(socket, :selection, selection)
  end

  defp set_selection(socket, value) do
    case normalize_selection_value(value, socket.assigns) do
      nil -> assign(socket, :selection, [])
      option -> assign(socket, :selection, [option])
    end
  end

  defp normalize_selection_value(value, assigns) do
    # Apply value_mapper
    mapped = assigns.value_mapper.(value)

    # Try to find in current options
    if option = Enum.find(assigns.options, &same?(&1.value, mapped)) do
      option
    else
      # Normalize the mapped value as an option
      case normalize_option(mapped) do
        {:ok, option} -> option
        :error -> %{label: to_string(value), value: value, disabled: false}
      end
    end
  end

  defp push_selected(socket) do
    push_event(socket, "live_select:selected", %{
      id: socket.assigns.id,
      selection: socket.assigns.selection,
      mode: socket.assigns.mode
    })
  end

  # Like push_selected but doesn't trigger form change - used for URL restoration
  defp push_restore(socket) do
    push_event(socket, "live_select:restore", %{
      id: socket.assigns.id,
      selection: socket.assigns.selection,
      mode: socket.assigns.mode
    })
  end

  # ============================================================================
  # Option Normalization
  # ============================================================================

  defp do_normalize_options(options) when is_map(options) and not is_struct(options) do
    options
    |> Enum.sort()
    |> Enum.map(fn {label, value} -> %{label: label, value: value, disabled: false} end)
  end

  defp do_normalize_options(options) when is_list(options) do
    options
    |> Enum.map(&normalize_option/1)
    |> Enum.map(fn
      {:ok, opt} -> opt
      :error -> nil
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp do_normalize_options(_), do: []

  defp normalize_option(opt) when is_list(opt) do
    if Keyword.keyword?(opt) do
      opt |> Map.new() |> normalize_option()
    else
      :error
    end
  end

  defp normalize_option(%{key: key} = opt) do
    opt
    |> Map.delete(:key)
    |> Map.put(:label, key)
    |> normalize_option()
  end

  defp normalize_option(%{label: label, value: value} = opt) do
    {:ok,
     %{
       label: label,
       value: value,
       disabled: Map.get(opt, :disabled, false),
       sticky: Map.get(opt, :sticky, false),
       tag_label: Map.get(opt, :tag_label)
     }}
  end

  defp normalize_option(%{value: value} = opt) do
    opt
    |> Map.put(:label, value)
    |> normalize_option()
  end

  defp normalize_option({label, value}) do
    {:ok, %{label: label, value: value, disabled: false}}
  end

  defp normalize_option({label, value, disabled}) do
    {:ok, %{label: label, value: value, disabled: disabled}}
  end

  defp normalize_option(nil), do: :error

  defp normalize_option(value) when is_binary(value) or is_atom(value) or is_number(value) do
    {:ok, %{label: value, value: value, disabled: false}}
  end

  defp normalize_option(_), do: :error

  # For crash recovery - JS sends maps with string keys
  defp normalize_recovered_option(%{"label" => label, "value" => value} = opt) do
    %{
      label: label,
      value: value,
      disabled: Map.get(opt, "disabled", false),
      sticky: Map.get(opt, "sticky", false),
      tag_label: Map.get(opt, "tag_label")
    }
  end

  defp normalize_recovered_option(_), do: nil

  # ============================================================================
  # Helpers
  # ============================================================================

  defp to_integer(val) when is_integer(val), do: val
  defp to_integer(val) when is_binary(val), do: String.to_integer(val)

  defp field_name(%{field: %{field: field}}), do: field
  defp field_name(%{field: %{name: name}}), do: name
  defp field_name(%{id: id}), do: id

  defp input_name(%{field: %{form: %{name: nil}, field: field}}), do: to_string(field)
  defp input_name(%{field: %{form: form, field: field}}), do: "#{form.name}[#{field}]"
  defp input_name(%{field: %{name: name}}), do: name
  defp input_name(_), do: "live_select"

  defp encode_value(%{value: value}) when is_atom(value), do: Atom.to_string(value)
  defp encode_value(%{value: [value]}), do: encode_value(%{value: value})

  defp encode_value(%{value: value})
       when is_list(value) or (is_map(value) and not is_struct(value)),
       do: Phoenix.json_library().encode!(value)

  defp encode_value(%{value: value}), do: to_string(value)

  # A value back from the browser is text: "1" is the option whose value is 1.
  defp same?(value, value), do: true
  # A `{label, value}` pair is an option, never a value.
  defp same?(_value, pair) when is_tuple(pair), do: false
  defp same?(a, b), do: encode_value(%{value: a}) == encode_value(%{value: b})

  defp tag_label(option) do
    option[:tag_label] || option.label
  end

  defp is_selected?(option, selection) do
    Enum.any?(selection, &same?(&1.value, option.value))
  end

  # ============================================================================
  # Render
  # ============================================================================

  @impl true
  def render(assigns) do
    errors =
      assigns.errors ++
        if(is_struct(assigns.field, Phoenix.HTML.FormField),
          do: SutraUI.FieldError.messages(assigns.field),
          else: []
        )

    describedby =
      [assigns.description && "#{assigns.id}-description", errors != [] && "#{assigns.id}-error"]
      |> Enum.filter(& &1)
      |> Enum.join(" ")

    assigns =
      assign(assigns,
        messages: errors,
        describedby: if(describedby != "", do: describedby),
        text:
          if(assigns.mode == :single && assigns.selection != [], do: hd(assigns.selection).label)
      )

    ~H"""
    <div
      id={@id}
      class={["live-select", @disabled && "live-select-disabled", @class]}
      phx-hook=".LiveSelect"
      data-mode={@mode}
      data-debounce={@debounce}
      data-answers={@answers}
      data-update-min-len={@update_min_len}
      data-user-defined={@user_defined_options}
      data-max-selectable={@max_selectable}
      data-field={field_name(assigns)}
      data-phx-target={assigns[:"phx-target"]}
    >
      <label :if={@label} for={"#{@id}-input"} class="label mb-1.5">{@label}</label>
      <p :if={@description} id={"#{@id}-description"} class="field-description mb-1.5">
        {@description}
      </p>

      <%!-- Tags (tags/quick_tags modes) --%>
      <div :if={@mode in [:tags, :quick_tags] && @selection != []} class="live-select-tags">
        <%= for {option, index} <- Enum.with_index(@selection) do %>
          <span
            class={["live-select-tag", option[:sticky] && "live-select-tag-sticky"]}
            data-tag-index={index}
            data-sticky={option[:sticky] && "true"}
          >
            <%= if @tag != [] do %>
              {render_slot(@tag, option)}
            <% else %>
              <span class="live-select-tag-label">{tag_label(option)}</span>
            <% end %>
            <button
              :if={!option[:sticky]}
              type="button"
              class="live-select-tag-remove"
              phx-click="remove"
              phx-value-index={index}
              phx-target={@myself}
              aria-label={SutraUI.Labels.get(:remove)}
            >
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
                class="size-3"
                aria-hidden="true"
              >
                <path d="M18 6 6 18" /><path d="m6 6 12 12" />
              </svg>
            </button>
          </span>
        <% end %>
      </div>

      <%!-- Input container --%>
      <div class="live-select-input-container">
        <input
          type="text"
          id={"#{@id}-input"}
          data-input
          value={@text}
          class="live-select-input"
          placeholder={@placeholder}
          autocomplete="off"
          disabled={@disabled}
          role="combobox"
          aria-haspopup="listbox"
          aria-expanded="false"
          aria-controls={"#{@id}-dropdown"}
          aria-activedescendant=""
          aria-label={!@label && @placeholder}
          aria-invalid={@messages != [] && "true"}
          aria-describedby={@describedby}
        />

        <%!-- Clear button (single mode) --%>
        <button
          :if={@mode == :single && @allow_clear && @selection != []}
          type="button"
          class="live-select-clear"
          phx-click="clear"
          phx-target={@myself}
          aria-label={SutraUI.Labels.get(:clear_selection)}
        >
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
            class="size-4"
            aria-hidden="true"
          >
            <path d="M18 6 6 18" /><path d="m6 6 12 12" />
          </svg>
        </button>
      </div>

      <%!-- Dropdown --%>
      <ul
        id={"#{@id}-dropdown"}
        data-dropdown
        class="live-select-dropdown"
        role="listbox"
        aria-label={@label || @placeholder}
        hidden
      >
        <%= for {option, index} <- Enum.with_index(@options) do %>
          <li
            id={"#{@id}-option-#{index}"}
            data-index={index}
            data-disabled={option[:disabled] && "true"}
            data-selected={is_selected?(option, @selection) && "true"}
            class={[
              "live-select-option",
              option[:disabled] && "live-select-option-disabled",
              is_selected?(option, @selection) && "live-select-option-selected"
            ]}
            role="option"
            aria-selected={to_string(is_selected?(option, @selection))}
            aria-disabled={to_string(option[:disabled] || false)}
          >
            <%= if @option != [] do %>
              {render_slot(@option, Map.put(option, :selected, is_selected?(option, @selection)))}
            <% else %>
              {option.label}
            <% end %>
          </li>
        <% end %>
        <%!-- Empty state when no options --%>
        <li :if={@options == []} class="live-select-empty-item">
          {SutraUI.Labels.get(:no_results)}
        </li>
      </ul>

      <%!-- Hidden inputs for form integration — structured names, plain values --%>
      <%= if @mode == :single do %>
        <input
          type="hidden"
          name={"#{input_name(assigns)}[value]"}
          value={if @selection != [], do: encode_value(hd(@selection)), else: ""}
          data-label={@text}
          data-live-select-input
        />
      <% else %>
        <%= if @selection == [] do %>
          <input type="hidden" name={"#{input_name(assigns)}[id][]"} value="" data-live-select-input />
        <% else %>
          <%= for option <- @selection do %>
            <input
              type="hidden"
              name={"#{input_name(assigns)}[id][]"}
              value={encode_value(option)}
              data-label={option.label}
              data-tag-label={option[:tag_label]}
              data-sticky={option[:sticky] && "true"}
              data-live-select-input
            />
          <% end %>
        <% end %>
      <% end %>

      <div :if={@messages != []} id={"#{@id}-error"} class="mt-1.5">
        <SutraUI.FieldError.error :for={msg <- @messages}>{msg}</SutraUI.FieldError.error>
      </div>

      <script :type={ColocatedHook} name=".LiveSelect" runtime nonce={@nonce}>
        {
          // LiveSelect Hook - Client-side state management
          // Navigation (activeIndex, dropdownOpen) is entirely client-side
          // Only select/remove/clear/recover events go to server

          mounted() {
            this.activeIndex = -1;
            this.dropdownOpen = false;
            this.selection = [];
            this.debounceTimer = null;
            this.blurTimer = null;
            this.pendingSearch = false; // Track if we're waiting for search results

            this.input = this.el.querySelector('[data-input]');
            this.dropdown = this.el.querySelector('[data-dropdown]');

            this.setupEventListeners();
            this.listenToServer();

            this.answers = this.el.dataset.answers;
            // Initialize selection from hidden inputs (for page loads with pre-selected values)
            this.initSelectionFromDOM();
          },

          // What the server rendered, kept so a reconnect can hand it back.
          initSelectionFromDOM() {
            this.selection = Array.from(this.el.querySelectorAll('[data-live-select-input]'))
              .filter((input) => input.value !== '')
              .map((input) => ({
                label: input.dataset.label || input.value,
                value: input.value,
                tag_label: input.dataset.tagLabel || null,
                sticky: input.dataset.sticky === 'true'
              }));
          },

          setupEventListeners() {
            // Use event delegation on container for all events
            // This survives DOM updates from LiveView
            
            // Input events
            this.inputHandler = (e) => {
              if (!e.target.matches('[data-input]')) return;
              clearTimeout(this.debounceTimer);
              const text = e.target.value.trim();

              // In single mode, typing means another one is wanted: the current one is let go
              // (until one leaves without a choice: then it comes back).
              if (this.mode() === 'single' && this.selection.length > 0) {
                this.dropped = this.selection;
                this.selection = [];
                this.pushEventTo(this.el, 'typing', {});
                this.syncHiddenInputs();
                this.dispatchFormChange();
              }

              if (text.length >= this.updateMinLen()) {
                this.pendingSearch = true;
                this.debounceTimer = setTimeout(() => {
                  this.pushSearchEvent(text);
                }, this.debounce());
              } else {
                this.pendingSearch = false;
              }
            };

            this.focusHandler = (e) => {
              if (!e.target.matches('[data-input]')) return;
              // Typing replaces the chosen one; it does not go on after its last letter.
              if (this.mode() === 'single' && this.selection.length > 0) {
                e.target.select();
                e.target.addEventListener('mouseup', (up) => up.preventDefault(), { once: true });
              }
              if (this.hasOptions()) {
                this.openDropdown();
              }
            };

            this.blurHandler = (e) => {
              if (!e.target.matches('[data-input]')) return;
              // Delay to allow click events on dropdown options
              clearTimeout(this.blurTimer);
              this.blurTimer = setTimeout(() => {
                this.closeDropdown();
                if (this.mode() === 'single') this.leave();
              }, 150);
            };

            this.pick = (what) => {
              this.picking = (this.picking || 0) + 1;
              this.pushEventTo(this.el, 'select', what, () => {
                this.picking -= 1;
                if (this.mode() === 'single' && document.activeElement !== this.input) this.leave();
              });
            };

            // The text of a single select is always the choice that is posted. Left with other
            // text in it, the choice from before is back; left empty, there is none.
            this.leave = () => {
              // A pick is on its way: its answer decides.
              if (this.picking) return;
              const text = this.input.value.trim();
              if (this.selection.length === 0 && text !== '' && this.dropped) {
                this.selection = this.dropped;
                this.pushEventTo(this.el, 'recover', { selection: this.selection });
                this.syncHiddenInputs();
                this.dispatchFormChange();
              }
              this.dropped = null;
              this.input.value = this.selection[0]?.label ?? '';
            };

            // Keyboard events
            this.keydownHandler = (e) => {
              if (!e.target.matches('[data-input]')) return;
              
              switch (e.key) {
                case 'ArrowDown':
                  e.preventDefault();
                  if (!this.dropdownOpen) {
                    if (this.hasOptions()) {
                      this.openDropdown();
                    } else {
                      // No options loaded - trigger a search to load them
                      // Set pendingSearch so dropdown opens when options arrive
                      this.pendingSearch = true;
                      this.pushSearchEvent(this.input.value.trim() || '');
                      return;
                    }
                  }
                  this.activeIndex = this.nextSelectable(this.activeIndex);
                  this.byKeyboard = true;
                  this.updateActiveOption();
                  this.scrollToActive();
                  break;

                case 'ArrowUp':
                  e.preventDefault();
                  if (!this.dropdownOpen) {
                    if (this.hasOptions()) {
                      this.openDropdown();
                      // Start from the end when opening with ArrowUp
                      this.activeIndex = this.getOptions().length;
                    } else {
                      // No options loaded - trigger a search to load them
                      this.pendingSearch = true;
                      this.pushSearchEvent(this.input.value.trim() || '');
                      return;
                    }
                  }
                  this.activeIndex = this.prevSelectable(this.activeIndex);
                  this.byKeyboard = true;
                  this.updateActiveOption();
                  this.scrollToActive();
                  break;

                case 'Enter':
                  e.preventDefault();
                  e.stopPropagation();
                  const inputText = e.target.value.trim();
                  // User-defined tags: typed text makes a tag, unless an option was reached with the arrows
                  const chosen = this.byKeyboard && this.activeIndex >= 0 && this.dropdownOpen;
                  if (this.userDefined() && inputText && !chosen) {
                    this.pick({ text: inputText });
                  } else if (this.activeIndex >= 0 && this.dropdownOpen) {
                    // Otherwise select from dropdown if open and has active option
                    this.stayAt = this.activeIndex;
                    this.pick({ index: this.activeIndex });
                  }
                  return false; // Extra protection against form submit

                case 'Escape':
                  // Closes the list only; a dialog around it hears the next one.
                  if (!this.dropdownOpen) break;
                  e.preventDefault();
                  e.stopPropagation();
                  this.closeDropdown();
                  break;

                case 'Backspace':
                  if (e.target.value === '') {
                    if (this.mode() === 'single') {
                      // Clear selection in single mode when backspace on empty input
                      if (this.selection.length > 0) {
                        this.pushEventTo(this.el, 'clear', {});
                      }
                    } else {
                      // Remove last tag in tags/quick_tags mode
                      const tags = this.el.querySelectorAll('[data-tag-index]:not([data-sticky="true"])');
                      if (tags.length > 0) {
                        const lastTag = tags[tags.length - 1];
                        const index = parseInt(lastTag.dataset.tagIndex);
                        this.pushEventTo(this.el, 'remove', { index });
                      }
                    }
                  }
                  break;
              }
            };

            // Dropdown click - event delegation
            this.mousedownHandler = (e) => {
              const option = e.target.closest('[data-index]');
              if (option && option.dataset.disabled !== 'true') {
                e.preventDefault();
                const index = parseInt(option.dataset.index);
                this.pick({ index });
              }
            };

            // Dropdown hover
            this.mousemoveHandler = (e) => {
              const option = e.target.closest('[data-index]');
              if (option && option.dataset.disabled !== 'true') {
                this.activeIndex = parseInt(option.dataset.index);
                this.byKeyboard = false;
                this.updateActiveOption();
              }
            };

            this.el.addEventListener('input', this.inputHandler);
            this.el.addEventListener('focus', this.focusHandler, true);
            this.el.addEventListener('blur', this.blurHandler, true);
            this.el.addEventListener('keydown', this.keydownHandler);
            this.el.addEventListener('mousedown', this.mousedownHandler);
            this.el.addEventListener('mousemove', this.mousemoveHandler);
          },

          listenToServer() {
            this.handleEvent('live_select:selected', ({ id, selection, mode }) => {
              if (id !== this.el.id) return;

              this.selection = selection;
              this.dropped = null;
              this.pendingSearch = false; // Selection done
              this.syncHiddenInputs();

              if (mode === 'single') {
                this.input.value = selection.length > 0 ? selection[0].label : '';
                this.closeDropdown();
              } else if (mode === 'tags') {
                this.input.value = '';
                this.closeDropdown();
              } else {
                // quick_tags - keep dropdown open
                this.input.value = '';
              }

              // The list stays open for another one: go on from the one just taken.
              const stay = mode === 'quick_tags' && this.stayAt < this.getOptions().length;
              this.activeIndex = stay ? this.stayAt : -1;
              this.stayAt = undefined;
              this.updateActiveOption();
              this.dispatchFormChange();
            });

            // Restore selection from URL params - same as selected but NO form change
            this.handleEvent('live_select:restore', ({ id, selection, mode }) => {
              if (id !== this.el.id) return;

              this.selection = selection;
              this.syncHiddenInputs();

              if (mode === 'single') {
                this.input.value = selection.length > 0 ? selection[0].label : '';
              } else {
                this.input.value = '';
              }

              this.activeIndex = -1;
              this.updateActiveOption();
              // NO dispatchFormChange() - this is just restoring UI state
            });
          },

          updated() {
            this.dropdown = this.el.querySelector('[data-dropdown]');
            this.input = this.el.querySelector('[data-input]');
            
            // Other options may have come: start again, unless one was just taken from these
            if (this.mode() !== 'quick_tags' || this.activeIndex >= this.getOptions().length || this.pendingSearch) this.activeIndex = -1;
            this.updateActiveOption();

            // Open dropdown if we have options and either input is focused or we have a pending search
            // An answer without any says so.
            const answered = this.el.dataset.answers !== this.answers;
            this.answers = this.el.dataset.answers;
            const focused = document.activeElement === this.input;
            if (
              (focused && (this.hasOptions() || this.dropdownOpen)) ||
              (this.pendingSearch && (this.hasOptions() || answered))
            ) {
              this.openDropdown();
              this.pendingSearch = false;
            }
          },

          destroyed() {
            clearTimeout(this.debounceTimer);
            clearTimeout(this.blurTimer);
            this.el.removeEventListener('input', this.inputHandler);
            this.el.removeEventListener('focus', this.focusHandler, true);
            this.el.removeEventListener('blur', this.blurHandler, true);
            this.el.removeEventListener('keydown', this.keydownHandler);
            this.el.removeEventListener('mousedown', this.mousedownHandler);
            this.el.removeEventListener('mousemove', this.mousemoveHandler);
          },

          reconnected() {
            this.picking = 0;
            if (this.selection && this.selection.length > 0) {
              this.pushEventTo(this.el, 'recover', { selection: this.selection });
            }
          },

          // Navigation helpers
          nextSelectable(current) {
            const options = this.getOptions();
            const start = current + 1;
            for (let i = start; i < options.length; i++) {
              if (this.isSelectable(options[i])) return i;
            }
            // If starting from -1 and no selectable found, return -1 (no selectable options)
            // If starting from a valid index, wrap around or stay at current
            return current;
          },

          prevSelectable(current) {
            const options = this.getOptions();
            const start = current === -1 ? options.length : current;
            for (let i = start - 1; i >= 0; i--) {
              if (this.isSelectable(options[i])) return i;
            }
            return current;
          },

          isSelectable(option) {
            if (option.dataset.disabled === 'true') return false;
            // In tags mode (not quick_tags), skip already-selected
            if (this.mode() === 'tags' && option.dataset.selected === 'true') return false;
            return true;
          },

          // Dropdown helpers
          openDropdown() {
            this.dropdownOpen = true;
            this.dropdown?.removeAttribute('hidden');
            this.input.setAttribute('aria-expanded', 'true');
          },

          closeDropdown() {
            this.dropdownOpen = false;
            this.dropdown?.setAttribute('hidden', '');
            this.input.setAttribute('aria-expanded', 'false');
            this.activeIndex = -1;
            this.updateActiveOption();
          },

          updateActiveOption() {
            this.getOptions().forEach((opt, i) => {
              opt.dataset.active = (i === this.activeIndex).toString();
            });
            const activeId = this.activeIndex >= 0
              ? `${this.el.id}-option-${this.activeIndex}`
              : '';
            this.input.setAttribute('aria-activedescendant', activeId);
          },

          scrollToActive() {
            const active = this.dropdown?.querySelector('[data-active="true"]');
            active?.scrollIntoView({ block: 'nearest' });
          },

          getOptions() {
            return Array.from(this.dropdown?.querySelectorAll('[data-index]') || []);
          },

          hasOptions() {
            return this.getOptions().length > 0;
          },

          dispatchFormChange() {
            const hidden = this.el.querySelector('[data-live-select-input]');
            if (hidden) {
              // Dispatch both input and change events to ensure Phoenix picks up the change
              hidden.dispatchEvent(new Event('input', { bubbles: true }));
              hidden.dispatchEvent(new Event('change', { bubbles: true }));
            }
          },

          syncHiddenInputs() {
            const currentInputs = Array.from(this.el.querySelectorAll('[data-live-select-input]'));
            if (currentInputs.length === 0) return;

            const firstName = currentInputs[0]?.name || '';

            currentInputs.forEach((input) => input.remove());

            if (this.mode() === 'single') {
              const baseName = firstName.endsWith('[value]')
                ? firstName.slice(0, -'[value]'.length)
                : firstName;

              const input = document.createElement('input');
              input.type = 'hidden';
              input.name = `${baseName}[value]`;
              input.value = this.selection.length > 0
                ? this.hiddenValue(this.selection[0].value)
                : '';
              input.setAttribute('data-live-select-input', '');
              this.el.appendChild(input);
              return;
            }

            const baseName = firstName.endsWith('[id][]')
              ? firstName.slice(0, -'[id][]'.length)
              : firstName;

            if (this.selection.length === 0) {
              const input = document.createElement('input');
              input.type = 'hidden';
              input.name = `${baseName}[id][]`;
              input.value = '';
              input.setAttribute('data-live-select-input', '');
              this.el.appendChild(input);
              return;
            }

            this.selection.forEach((option) => {
              const input = document.createElement('input');
              input.type = 'hidden';
              input.name = `${baseName}[id][]`;
              input.value = this.hiddenValue(option.value);
              input.setAttribute('data-live-select-input', '');
              this.el.appendChild(input);
            });
          },

          hiddenValue(value) {
            if (Array.isArray(value)) {
              if (value.length === 1) return String(value[0]);
              return JSON.stringify(value);
            }

            if (value === null || value === undefined) return '';
            return typeof value === 'object' ? JSON.stringify(value) : String(value);
          },

          pushSearchEvent(text) {
            const target = this.el.dataset.phxTarget;
            const field = this.el.dataset.field;
            const payload = { id: this.el.id, text, field };

            if (target) {
              this.pushEventTo(target, 'live_select_change', payload);
            } else {
              this.pushEvent('live_select_change', payload);
            }
          },

          // Config from data attributes
          debounce() { return parseInt(this.el.dataset.debounce) || 100; },
          updateMinLen() { return parseInt(this.el.dataset.updateMinLen) || 1; },
          mode() { return this.el.dataset.mode || 'single'; },
          userDefined() { 
            const val = this.el.dataset.userDefined;
            return val === 'true' || val === true || val === '';
          },
          maxSelectable() { return parseInt(this.el.dataset.maxSelectable) || 0; }
        }
      </script>
    </div>
    """
  end
end
