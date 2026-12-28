defmodule SutraUI.FormGuard do
  @moduledoc """
  Two things every form needs and nobody wants to write twice. Put it in the layout, once:

      <.form_guard />

  ## A refused save goes to its first error

  Every LiveView form (`phx-submit`) does this from then on; there is nothing to add to it. When
  the answer comes back with an error, the first wrong field gets the focus and scrolls into
  view.

  ## Leaving with something typed asks first

  Add `data-unsaved` to a form that is worth asking about:

      <.form for={@form} id="post-form" data-unsaved phx-change="validate" phx-submit="save">
        ...
      </.form>

  It asks when a person follows a link, goes back, reloads or closes the tab with something
  typed since the last save. It does not ask when your server moves the page on, or on a `patch`,
  which stays in the same LiveView. The value, when there is one, is the message
  (`data-unsaved="This post is not published yet."`).

  With `SutraUI.Confirm.confirm_host/1` in the layout the question is the app's own dialog. For a
  reload or a closed tab the browser asks in its own words: no page can change those.

  - An element that is not a form asks for as long as it is on the page: put `data-unsaved` on a
    full cart, or an editor with changes, and take it off (or set it to `false`) when it is saved
  - A form saved without a submit, such as a draft kept by itself, says so with
    `JS.dispatch("sutra-ui:saved", to: "#post-form")`
  """
  use Phoenix.Component

  alias Phoenix.LiveView.ColocatedHook
  alias SutraUI.Labels

  attr(:id, :string, default: "sutra-form-guard")

  def form_guard(assigns) do
    ~H"""
    <div
      id={@id}
      phx-hook=".FormGuard"
      hidden
      data-title={Labels.get(:unsaved_title)}
      data-message={Labels.get(:unsaved)}
      data-leave={Labels.get(:unsaved_leave)}
      data-stay={Labels.get(:unsaved_stay)}
    >
    </div>

    <script :type={ColocatedHook} name=".FormGuard">
      import {FormGuard} from "sutra_ui/forms"
      export default FormGuard
    </script>
    """
  end
end
