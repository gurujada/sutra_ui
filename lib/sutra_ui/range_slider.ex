defmodule SutraUI.RangeSlider do
  @moduledoc """
  A dual-handle range slider for selecting a range of values.

  Similar to noUiSlider, this component provides two draggable handles
  to select a minimum and maximum value within a defined range.

  ## Integer vs Float Mode

  **The `step` attribute determines the numeric mode used by the slider.**
  `pushEvent` payloads use numbers in that mode; hidden form inputs use the
  matching string representation, as normal HTML inputs do.

  ### Integer Mode (default)

  When `step` is an integer (e.g., `1`, `5`, `10`), all values are integers:

      # Integer step = integer values
      <.range_slider name="price" min={0} max={1000} step={1} value_min={200} value_max={800} />

      # pushEvent payload: %{"price_min" => 200, "price_max" => 800}
      # Hidden inputs: value="200", value="800"

  ### Float Mode

  When `step` is a float (e.g., `0.1`, `0.5`, `1.0`), all values are floats:

      # Float step = float values
      <.range_slider name="rating" min={0} max={5} step={0.5} value_min={1.5} value_max={4.0} />

      # pushEvent payload: %{"rating_min" => 1.5, "rating_max" => 4.0}
      # Hidden inputs: value="1.5", value="4.0"

  ### Choosing the Right Mode

      # For integer database columns (e.g., price in cents, age, quantity)
      <.range_slider name="price" min={0} max={1000} step={1} />      # integer mode

      # For float/decimal database columns (e.g., ratings, percentages, weights)
      <.range_slider name="rating" min={0} max={5} step={0.5} />   # float mode

      # Want floats but whole number increments? Use a float step like 1.0
      <.range_slider name="score" min={0} max={10} step={1.0} />    # float mode: 1.0, 2.0, 3.0

  ## Examples

      # Basic range slider (integer mode, step defaults to 1)
      <.range_slider name="price" min={0} max={1000} value_min={200} value_max={800} />

      # With step increments (integer mode)
      <.range_slider name="age" min={0} max={100} step={5} value_min={20} value_max={60} />

      # Float mode with 0.5 increments
      <.range_slider name="rating" min={0} max={5} step={0.5} value_min={1.5} value_max={4.0} />

      # High precision floats (0.01 increments)
      <.range_slider name="weight" min={0} max={10} step={0.01} value_min={2.50} value_max={7.75} />

      # With custom formatting for display (does not affect emitted values)
      <.range_slider name="price" min={0} max={100} format={&"$\#{&1}"} />

      # With tooltips (shown on hover/drag)
      <.range_slider name="rating" min={1} max={10} value_min={3} value_max={8} tooltips />

      # Emit events while dragging (debounced)
      <.range_slider name="budget" min={0} max={10000} on_slide="budget_slide" debounce={100} />

      # Emit event only on release
      <.range_slider name="budget" min={0} max={10000} on_change="budget_changed" />

      # Disabled state
      <.range_slider name="locked" min={0} max={100} value_min={25} value_max={75} disabled />

  ## Pips (Scale Markers)

  Display scale markers below the slider track using the `pips` attribute. A mark is always
  where a handle can stand: one asked for between two steps goes to the nearer. A press on a mark,
  or anywhere on the track, brings the nearest handle there:

      # A few labels at round places, and a small mark for each step when there are not many
      <.range_slider name="price" min={0} max={100} pips />

      # Custom percentage positions
      <.range_slider name="price" min={0} max={1000} pips={%{mode: :positions, values: [0, 50, 100]}} />

      # Fixed count of evenly distributed pips
      <.range_slider name="price" min={0} max={100} pips={%{mode: :count, count: 5}} />

      # Pip at each step value (good for small ranges)
      <.range_slider name="rating" min={1} max={5} step={1} pips={%{mode: :steps}} />

      # Pips at specific values
      <.range_slider name="price" min={0} max={1000} pips={%{mode: :values, values: [0, 250, 500, 1000]}} />

  ## Event Payloads

  The slider emits events via `on_slide` (during drag) and `on_change` (on release).
  The `pushEvent` payload uses integer or float numbers based on the step:

      # Integer step (step={1}, step={5}, etc.)
      def handle_event("price_changed", %{"price_min" => 200, "price_max" => 800}, socket)

      # Float step (step={0.5}, step={0.1}, etc.)
      def handle_event("rating_changed", %{"rating_min" => 1.5, "rating_max" => 4.0}, socket)

  ## Form Integration

  The component renders two hidden inputs:
  - `{name}_min` - The minimum selected value
  - `{name}_max` - The maximum selected value

  These are automatically submitted with forms. Values are strings, as with all
  HTML inputs, but they are formatted according to the step mode.

  ## Setting Values from Server

  The slider automatically syncs with server-pushed values via the `updated()` hook.
  Simply update the assigns and the slider will reflect the new values.

  ## Accessibility

  - Keyboard support: Tab to focus, Arrow keys to adjust values
  - ARIA attributes for screen readers
  - Visible focus states
  - Touch-friendly handle sizes
  """

  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook

  @doc """
  Renders a dual-handle range slider.

  ## Attributes

  - `name` - Base name for the hidden inputs (required)
  - `min` - Minimum value of the range (default: 0)
  - `max` - Maximum value of the range (default: 100)
  - `step` - Step increment (default: 1). Integer steps use integer mode; float steps use float mode.
  - `value_min` - Current minimum selected value (default: 25% of range)
  - `value_max` - Current maximum selected value (default: 75% of range)
  - `format` - Optional function to format displayed values (does not affect emitted values)
  - `tooltips` - Show value tooltips on handles (default: false)
  - `disabled` - Disable the slider (default: false)
  - `on_slide` - Event to push while dragging (debounced)
  - `on_change` - Event to push on release
  - `debounce` - Debounce interval in ms for slide events (default: 50)
  - `class` - Additional CSS classes
  - Global attributes including `phx-target`, etc.
  """
  attr(:name, :string, required: true, doc: "Base name for hidden inputs")
  attr(:id, :string, default: nil, doc: "Unique identifier")
  attr(:min, :any, default: 0, doc: "Minimum range value (integer or float)")
  attr(:max, :any, default: 100, doc: "Maximum range value (integer or float)")

  attr(:step, :any,
    default: 1,
    doc: "Step increment. Integer (1, 5) uses integer mode; float (0.5, 1.0) uses float mode"
  )

  attr(:value_min, :any, default: nil, doc: "Current minimum value")
  attr(:value_max, :any, default: nil, doc: "Current maximum value")
  attr(:format, :any, default: nil, doc: "Optional (value) -> string function for display")
  attr(:tooltips, :boolean, default: false, doc: "Show value tooltips")
  attr(:disabled, :boolean, default: false, doc: "Disable the slider")
  attr(:on_slide, :string, default: nil, doc: "Event to push while dragging")
  attr(:on_change, :string, default: nil, doc: "Event to push on release")

  attr(:debounce, :integer,
    default: 50,
    doc: "While dragging, at most one `on_slide` in this many ms"
  )

  attr(:class, :any, default: nil, doc: "Additional CSS classes")

  attr(:pips, :any,
    default: nil,
    doc: "Show scale markers. true for defaults, or map with :mode and options"
  )

  attr(:rest, :global, doc: "Additional HTML attributes")

  attr(:nonce, :string, default: nil, doc: "CSP nonce for the inline hook script")

  def range_slider(assigns) do
    # Determine mode from step type
    step = parse_step(assigns.step)
    float_mode = is_float(step)

    # Keep values in their native type based on step
    min = ensure_numeric(assigns.min, float_mode)
    max = ensure_numeric(assigns.max, float_mode)
    precision = if float_mode, do: Kernel.max(decimals(step), decimals(min)), else: 0

    # Calculate default values if not provided (25% and 75% of range)
    range = max - min
    default_min = min + div_or_mult(range, 4, float_mode)
    default_max = max - div_or_mult(range, 4, float_mode)

    # Use provided values or defaults
    value_min =
      if assigns.value_min, do: ensure_numeric(assigns.value_min, float_mode), else: default_min

    value_max =
      if assigns.value_max, do: ensure_numeric(assigns.value_max, float_mode), else: default_max

    # Ensure values are within bounds and snapped to step
    value_min = snap_to_step(clamp(value_min, min, max), step, min, max, precision)
    value_max = snap_to_step(clamp(value_max, min, max), step, min, max, precision)

    # Ensure value_min <= value_max
    value_min = Kernel.min(value_min, value_max)

    id = assigns.id || "range-slider-#{assigns.name}"

    # Calculate percentages for positioning (always float for CSS)
    percent_min = calculate_percent(value_min, min, max)
    percent_max = calculate_percent(value_max, min, max)

    # Format values for display
    format_fn = assigns.format || (&plain/1)
    values = step_values(min, max, step, precision)
    display_min = format_fn.(value_min)
    display_max = format_fn.(value_max)

    assigns =
      assigns
      |> assign(:min, min)
      |> assign(:max, max)
      |> assign(:step, step)
      |> assign(:precision, precision)
      |> assign(:name_min, bound_name(assigns.name, "min"))
      |> assign(:name_max, bound_name(assigns.name, "max"))
      |> assign(:value_min, value_min)
      |> assign(:value_max, value_max)
      |> assign(:display_min, display_min)
      |> assign(:display_max, display_max)
      |> assign(:id, id)
      |> assign(:percent_min, percent_min)
      |> assign(:percent_max, percent_max)
      |> assign(:pips_data, pips(assigns.pips, values, format_fn))
      |> assign(:labels, labels(assigns.format, values))
      |> Map.delete(:pips)

    ~H"""
    <div
      id={@id}
      class={["range-slider", @disabled && "range-slider-disabled", @class]}
      phx-hook=".RangeSlider"
      data-min={@min}
      data-max={@max}
      data-step={@step}
      data-precision={@precision}
      data-value-min={@value_min}
      data-value-max={@value_max}
      data-name-min={@name_min}
      data-name-max={@name_max}
      data-on-slide={@on_slide}
      data-on-change={@on_change}
      data-debounce={@debounce}
      data-tooltips={to_string(@tooltips)}
      data-labels={@labels}
      data-disabled={to_string(@disabled)}
      {@rest}
    >
      <div class="range-slider-track">
        <div
          class="range-slider-range"
          data-pct-start={SutraUI.Pct.pct(@percent_min)}
          data-pct-width={SutraUI.Pct.pct(@percent_max - @percent_min)}
        >
        </div>
      </div>

      <div
        class="range-slider-thumb"
        data-index="0"
        tabindex={if @disabled, do: "-1", else: "0"}
        role="slider"
        aria-label={SutraUI.Labels.get(:minimum_value)}
        aria-valuemin={@min}
        aria-valuemax={@max}
        aria-valuenow={@value_min}
        aria-valuetext={@format && @display_min}
        data-pct={SutraUI.Pct.pct(@percent_min)}
      >
        <div :if={@tooltips} class="range-slider-tooltip">
          {@display_min}
        </div>
      </div>

      <div
        class="range-slider-thumb"
        data-index="1"
        tabindex={if @disabled, do: "-1", else: "0"}
        role="slider"
        aria-label={SutraUI.Labels.get(:maximum_value)}
        aria-valuemin={@min}
        aria-valuemax={@max}
        aria-valuenow={@value_max}
        aria-valuetext={@format && @display_max}
        data-pct={SutraUI.Pct.pct(@percent_max)}
      >
        <div :if={@tooltips} class="range-slider-tooltip">
          {@display_max}
        </div>
      </div>

      <input type="hidden" name={@name_min} value={@value_min} disabled={@disabled} data-bound="min" />
      <input type="hidden" name={@name_max} value={@value_max} disabled={@disabled} data-bound="max" />

      <div :if={@pips_data != []} class="range-slider-pips">
        <div
          :for={pip <- @pips_data}
          class={["range-slider-pip", pip.large && "range-slider-pip-large"]}
          data-pct={SutraUI.Pct.pct(pip.percent)}
          data-at={pip.at}
        >
          <div class="range-slider-pip-marker"></div>
          <div :if={pip.large} class="range-slider-pip-label">{pip.label}</div>
        </div>
      </div>
    </div>

    <script :type={ColocatedHook} name=".RangeSlider" runtime nonce={@nonce}>
      {
        mounted() {
          this.active = null;
          this.dragging = false;
          this.waiting = 0;
          this.readConfig();
          this.readValues();
          this.el.addEventListener('pointerdown', (e) => this.press(e));
          this.el.addEventListener('pointermove', (e) => {
            if (this.dragging) this.moveTo(this.valueAt(e.clientX - this.offset));
          });
          for (const end of ['pointerup', 'pointercancel', 'lostpointercapture']) {
            this.el.addEventListener(end, () => this.release());
          }
          this.el.addEventListener('keydown', (e) => this.key(e));
          this.draw();
        },

        // The server's values count when nobody holds a handle and it has answered everything
        // sent. An answer to an earlier place would pull the handle back to it.
        updated() {
          this.readConfig();
          if (this.dragging || this.waiting) this.behind = true;
          else this.readValues();
          this.draw();
        },

        disconnected() {
          this.waiting = 0;
        },

        destroyed() {
          clearTimeout(this.timer);
        },

        readConfig() {
          const data = this.el.dataset;
          this.min = parseFloat(data.min);
          this.max = parseFloat(data.max);
          this.step = parseFloat(data.step) || 1;
          this.precision = parseInt(data.precision) || 0;
          this.last = Math.floor((this.max - this.min) / this.step + 1e-9);
          this.labels = data.labels ? JSON.parse(data.labels) : null;
          this.disabled = data.disabled === 'true';
          this.track = this.el.querySelector('.range-slider-track');
          this.range = this.el.querySelector('.range-slider-range');
          this.thumbs = [...this.el.querySelectorAll('.range-slider-thumb')];
          this.inputs = ['min', 'max'].map((bound) => this.el.querySelector(`[data-bound="${bound}"]`));
        },

        readValues() {
          this.behind = false;
          this.values = [parseFloat(this.el.dataset.valueMin), parseFloat(this.el.dataset.valueMax)];
        },

        // ── where a value is ──

        index(value) {
          return Math.max(0, Math.min(this.last, Math.round((value - this.min) / this.step)));
        },

        snap(value) {
          return Number((this.min + this.index(value) * this.step).toFixed(this.precision));
        },

        valueAt(clientX) {
          const rect = this.track.getBoundingClientRect();
          return this.snap(this.min + ((clientX - rect.left) / rect.width) * (this.max - this.min));
        },

        percent(value) {
          return this.max === this.min ? 0 : ((value - this.min) / (this.max - this.min)) * 100;
        },

        // ── moving ──

        press(e) {
          if (this.disabled || e.button > 0) return;
          const thumb = e.target.closest('.range-slider-thumb');
          const [low, high] = this.values;
          this.before = [low, high];
          this.offset = 0;
          let to = null;

          if (thumb) {
            const rect = thumb.getBoundingClientRect();
            this.offset = e.clientX - (rect.left + rect.width / 2);
            // Two handles in one place: the way it is dragged says which one was meant.
            this.active = low === high ? null : this.thumbs.indexOf(thumb);
          } else {
            const label = e.target.closest('[data-at]');
            to = label ? this.snap(parseFloat(label.dataset.at)) : this.valueAt(e.clientX);
            if (low === high) this.active = null;
            else this.active = to - low <= high - to ? 0 : 1;
          }

          this.dragging = true;
          this.el.setPointerCapture(e.pointerId);
          if (to !== null) this.moveTo(to);
          this.thumbs[this.active ?? 0].focus({ preventScroll: true });
          this.draw();
        },

        moveTo(value) {
          const [low, high] = this.values;
          if (this.active === null) {
            if (value === low) return;
            this.active = value < low ? 0 : 1;
          }
          const next = this.active === 0 ? Math.min(value, high) : Math.max(value, low);
          if (next === this.values[this.active]) return;
          this.values[this.active] = next;
          this.draw();
          this.sliding();
        },

        release() {
          if (!this.dragging) return;
          this.dragging = false;
          this.active = null;
          this.draw();
          const unsent = this.timer;
          clearTimeout(this.timer);
          this.timer = null;
          if (unsent && !this.el.dataset.onChange) this.push(this.el.dataset.onSlide);
          if (this.values.some((value, i) => value !== this.before[i])) this.changed();
        },

        key(e) {
          const i = this.thumbs.indexOf(e.target);
          if (this.disabled || i < 0) return;
          const [low, high] = this.values;
          const from = i === 0 ? this.min : low;
          const to = i === 0 ? high : this.snap(this.max);
          const by = { ArrowLeft: -1, ArrowDown: -1, ArrowRight: 1, ArrowUp: 1, PageDown: -10, PageUp: 10 }[e.key];
          let value;
          if (by) value = this.snap(this.values[i] + by * this.step);
          else if (e.key === 'Home') value = from;
          else if (e.key === 'End') value = to;
          else return;

          e.preventDefault();
          value = Math.max(from, Math.min(to, value));
          if (value === this.values[i]) return;
          this.values[i] = value;
          this.draw();
          this.changed();
        },

        // ── showing and telling ──

        draw() {
          const [low, high] = this.values.map((value) => this.percent(value));
          this.range.style.left = `${low}%`;
          this.range.style.width = `${high - low}%`;
          this.el.classList.toggle('range-slider-dragging', this.dragging);
          this.thumbs.forEach((thumb, i) => {
            const value = this.values[i];
            const label = this.labels?.[this.index(value)] ?? String(value);
            thumb.style.left = `${[low, high][i]}%`;
            thumb.classList.toggle('range-slider-thumb-active', this.dragging && this.active === i);
            thumb.setAttribute('aria-valuenow', value);
            if (this.labels) thumb.setAttribute('aria-valuetext', label);
            const tooltip = thumb.querySelector('.range-slider-tooltip');
            if (tooltip) tooltip.textContent = label;
            this.inputs[i].value = value;
          });
          for (const pip of this.el.querySelectorAll('.range-slider-pip')) {
            pip.style.left = `${this.percent(parseFloat(pip.dataset.at))}%`;
          }
        },

        push(event) {
          if (!event) return;
          const data = this.el.dataset;
          const payload = { [data.nameMin]: this.values[0], [data.nameMax]: this.values[1] };
          const target = this.el.getAttribute('phx-target');
          const answered = () => {
            this.waiting = Math.max(0, this.waiting - 1);
            if (this.waiting || this.dragging || !this.behind) return;
            this.readValues();
            this.draw();
          };
          this.waiting += 1;
          if (target) this.pushEventTo(target, event, payload, answered);
          else this.pushEvent(event, payload, answered);
        },

        tell(name) {
          const [min, max] = this.values;
          this.el.dispatchEvent(new CustomEvent(`sutra-ui:${name}`, { detail: { min, max }, bubbles: true }));
        },

        // While it moves: at most one event in `debounce` ms, always with the latest values.
        sliding() {
          this.tell('range-slide');
          if (!this.el.dataset.onSlide || this.timer) return;
          this.timer = setTimeout(() => {
            this.timer = null;
            this.push(this.el.dataset.onSlide);
          }, parseInt(this.el.dataset.debounce) || 50);
        },

        changed() {
          this.tell('range-change');
          this.push(this.el.dataset.onChange);
          // For the `phx-change` of the form around it.
          this.inputs[0].dispatchEvent(new Event('input', { bubbles: true }));
        }
      }
    </script>
    """
  end

  # Clamp value to bounds
  defp clamp(value, min, max) do
    value
    |> Kernel.max(min)
    |> Kernel.min(max)
  end

  # Snap to the nearest step that is inside the range
  defp snap_to_step(value, step, min, max, precision) do
    index = Kernel.min(round((value - min) / step), last_step(min, max, step))
    at_step(index, step, min, precision)
  end

  defp at_step(index, step, min, 0), do: min + index * step
  defp at_step(index, step, min, precision), do: Float.round(min + index * step, precision)

  defp last_step(min, max, step), do: Kernel.max(trunc((max - min) / step + 1.0e-9), 0)

  # `step="0.5"` in a template is a string
  defp parse_step(step) when is_binary(step) do
    case Integer.parse(step) do
      {int, ""} -> parse_step(int)
      _ -> step |> Float.parse() |> then(&if(&1 == :error, do: 1, else: parse_step(elem(&1, 0))))
    end
  end

  defp parse_step(step) when is_number(step) and step > 0, do: step
  defp parse_step(_step), do: 1

  defp decimals(number) do
    [_, decimals] =
      number |> :erlang.float_to_binary([:compact, decimals: 10]) |> String.split(".")

    if decimals == "0", do: 1, else: String.length(decimals)
  end

  # `filter[price]` posts `filter[price_min]` and `filter[price_max]`
  defp bound_name(name, bound) do
    name = to_string(name)

    if String.ends_with?(name, "]"),
      do: String.slice(name, 0..-2//1) <> "_#{bound}]",
      else: "#{name}_#{bound}"
  end

  defp calculate_percent(value, min, max) do
    range = max - min

    if range == 0 do
      0.0
    else
      Float.round((value - min) / range * 100, 2)
    end
  end

  # Coerce value to integer or float based on mode
  defp ensure_numeric(value, true) when is_integer(value), do: value * 1.0
  defp ensure_numeric(value, true) when is_float(value), do: value

  defp ensure_numeric(value, true) when is_binary(value) do
    case Float.parse(value) do
      {float, _} -> float
      :error -> 0.0
    end
  end

  defp ensure_numeric(value, false) when is_integer(value), do: value
  defp ensure_numeric(value, false) when is_float(value), do: trunc(value)

  defp ensure_numeric(value, false) when is_binary(value) do
    case Integer.parse(value) do
      {int, _} -> int
      :error -> 0
    end
  end

  defp ensure_numeric(_, true), do: 0.0
  defp ensure_numeric(_, false), do: 0

  # Division helper that returns int or float based on mode
  defp div_or_mult(range, divisor, true), do: range / divisor
  defp div_or_mult(range, divisor, false), do: div(range, divisor)

  # 4.0 reads "4", as it does in the browser
  defp plain(value) when is_float(value) and value == trunc(value), do: to_string(trunc(value))
  defp plain(value), do: to_string(value)

  # What a `format` makes of each step, for the browser to show while a handle moves.
  @most_labels 1000
  defp labels(nil, _values), do: nil
  defp labels(_format, {_min, _max, _step, _precision, last}) when last > @most_labels, do: nil

  defp labels(format, {min, _max, step, precision, last}),
    do:
      Phoenix.json_library().encode!(
        for i <- 0..last, do: to_string(format.(at_step(i, step, min, precision)))
      )

  defp step_values(min, max, step, precision),
    do: {min, max, step, precision, last_step(min, max, step)}

  # ── marks: only where a handle can stand ──

  defp pips(true, {_min, _max, _step, _precision, last} = values, format) do
    parts = Enum.find([4, 5, 6, 3, 2], &(rem(last, &1) == 0 and last >= &1))

    stride =
      cond do
        parts -> div(last, parts)
        last <= 10 -> 1
        true -> ceil(last / 5)
      end

    marks = if last <= 20, do: 0..last, else: 0..last//stride
    Enum.map(marks, &pip(&1, rem(&1, stride) == 0, values, format))
  end

  defp pips(%{mode: :steps}, {_min, _max, _step, _precision, last} = values, format) do
    stride = Kernel.max(1, div(last, 5))
    Enum.map(0..last, &pip(&1, &1 == last or rem(&1, stride) == 0, values, format))
  end

  defp pips(%{mode: :positions, values: positions}, {min, max, _, _, _} = values, format),
    do: pips_at(Enum.map(positions, &(min + (max - min) * &1 / 100)), values, format)

  defp pips(%{mode: :count, count: count}, {min, max, _, _, _} = values, format) when count > 1,
    do: pips_at(Enum.map(0..(count - 1), &(min + (max - min) * &1 / (count - 1))), values, format)

  defp pips(%{mode: :values, values: wanted}, {min, max, _, _, _} = values, format),
    do: wanted |> Enum.filter(&(&1 >= min and &1 <= max)) |> pips_at(values, format)

  defp pips(_none, _values, _format), do: []

  defp pips_at(wanted, {min, _max, step, _precision, last} = values, format) do
    wanted
    |> Enum.map(&Kernel.min(round((&1 - min) / step), last))
    |> Enum.uniq()
    |> Enum.map(&pip(&1, true, values, format))
  end

  defp pip(index, large, {min, max, step, precision, _last}, format) do
    at = at_step(index, step, min, precision)
    %{at: at, percent: calculate_percent(at, min, max), label: format.(at), large: large}
  end
end
