defmodule SutraUI.LabelsTest do
  # Sets the application environment, so not async.
  use ExUnit.Case, async: false

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias SutraUI.Labels

  doctest SutraUI.Labels

  setup do
    on_exit(fn -> Application.delete_env(:sutra_ui, :labels) end)
  end

  def translate(:close), do: Process.get(:close_word)
  def translate(_key), do: nil

  test "a map changes the words it names and leaves the rest" do
    Application.put_env(:sutra_ui, :labels, %{close: "Cerrar", results: "%{count} resultados"})

    assert Labels.get(:close) == "Cerrar"
    assert Labels.get(:results, count: 2) == "2 resultados"
    assert Labels.get(:loading) == "Loading"
  end

  test "a function is asked at render time, and nil keeps the English" do
    Application.put_env(:sutra_ui, :labels, {__MODULE__, :translate})

    assert Labels.get(:close) == "Close"
    Process.put(:close_word, "Fermer")
    assert Labels.get(:close) == "Fermer"
  end

  test "an unknown key raises" do
    assert_raise KeyError, fn -> Labels.get(:nope) end
  end

  test "components use the words, and an attribute still wins" do
    Application.put_env(:sutra_ui, :labels, %{
      close: "Cerrar",
      loading: "Cargando",
      search: "Buscar",
      pagination: "Páginas",
      confirm_keep: "Dejar"
    })

    assigns = %{}

    assert rendered_to_string(
             ~H|<SutraUI.Dialog.dialog id="d" on_cancel="close">x</SutraUI.Dialog.dialog>|
           ) =~
             ~s(aria-label="Cerrar")

    assert rendered_to_string(~H|<SutraUI.Spinner.spinner />|) =~ ~s(aria-label="Cargando")
    assert rendered_to_string(~H|<SutraUI.Spinner.spinner label="Espera" />|) =~ "Espera"

    assert rendered_to_string(~H|<SutraUI.Pagination.pagination page={1} total_pages={2} />|) =~
             ~s(aria-label="Páginas")

    assert rendered_to_string(~H|<SutraUI.Confirm.confirm_host />|) =~ "Dejar"
    assert SutraUI.Toast.default_labels().close == "Cerrar"
  end

  test "the browser widgets receive only the words the app changed" do
    assigns = %{}
    picker = fn -> rendered_to_string(~H|<SutraUI.DatePicker.date_picker id="d" name="d" />|) end

    refute picker.() =~ "data-labels"

    Application.put_env(:sutra_ui, :labels, %{next_month: "Mes siguiente", cancel: "Cancelar"})
    assert Labels.browser(:dates) == ~s({"next_month":"Mes siguiente"})
    assert Labels.browser(:commands) == ~s({"cancel":"Cancelar"})
    assert picker.() =~ "Mes siguiente"
  end

  for {widget, module} <- [{"dates", :dates}, {"commands", :commands}] do
    test "assets/js/#{widget}/labels.js holds the same English" do
      js = File.read!("assets/js/#{unquote(widget)}/labels.js")

      english =
        for [_, key, text] <- Regex.scan(~r/^  (\w+): "(.*)",$/m, js), into: %{}, do: {key, text}

      expected =
        for key <- Labels.browser_keys(unquote(module)), into: %{} do
          {to_string(key), Labels.defaults()[key]}
        end

      assert english == expected
    end
  end
end
