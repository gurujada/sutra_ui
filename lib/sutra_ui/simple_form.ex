defmodule SutraUI.SimpleForm do
  @moduledoc """
  **Deprecated.** `simple_form/1` is a `<form>` with the class `form`, no more. Write that class
  on Phoenix's own form, which also has CSRF protection, changesets and uploads:

      # before
      <.simple_form action="/login" method="post">...</.simple_form>

      # after
      <.form for={@form} action="/login" class="form">...</.form>

  Inside a `form`, plain `<input>`, `<select>`, `<textarea>` and `<label>` elements are styled
  without classes of their own. With `<.input>` you do not need the class at all.
  """

  use Phoenix.Component

  @doc """
  Renders a simple form wrapper with automatic child element styling.

  ## Attributes

  * `class` - Additional CSS classes.
  * All standard form attributes are supported via `:global`.

  ## Slots

  * `inner_block` - Required. The form content.
  """
  attr(:class, :any,
    default: nil,
    doc: "Additional CSS classes (string or list)"
  )

  attr(:rest, :global,
    include:
      ~w(id action method phx-change phx-submit phx-trigger-action enctype multipart novalidate),
    doc: "Additional HTML attributes"
  )

  slot(:inner_block,
    required: true,
    doc: "The form content"
  )

  @deprecated "use <.form class=\"form\"> instead; simple_form is removed in SutraUI 0.6"
  def simple_form(assigns) do
    ~H"""
    <form class={["form", @class]} {@rest}>
      {render_slot(@inner_block)}
    </form>
    """
  end
end
