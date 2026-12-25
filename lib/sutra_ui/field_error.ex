defmodule SutraUI.FieldError do
  @moduledoc false
  # One error line (icon and message) shared by every form control. Not imported by
  # `use SutraUI`, so it cannot clash with an app's own `error/1`.
  use Phoenix.Component

  def error(assigns) do
    ~H"""
    <p class="field-error">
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
        <circle cx="12" cy="12" r="10" /><path d="M12 8v4" /><path d="M12 16h.01" />
      </svg>
      <span>{render_slot(@inner_block)}</span>
    </p>
    """
  end

  @doc false
  # The messages of a field people have used, in their language.
  def messages(%Phoenix.HTML.FormField{} = field, used? \\ false) do
    if used? or Phoenix.Component.used_input?(field),
      do: Enum.map(field.errors, &SutraUI.Input.translate_error/1),
      else: []
  end
end
