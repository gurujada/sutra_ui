defmodule SutraUI.Async do
  @moduledoc """
  The states of a value that loads: Phoenix's `async_result/1` with the loading, failed and
  empty parts already drawn.

      def mount(_params, _session, socket) do
        {:ok, load(socket)}
      end

      def handle_event("load", _params, socket), do: {:noreply, load(socket)}

      defp load(socket) do
        assign_async(socket, :orders, fn -> {:ok, %{orders: Shop.list_orders()}} end)
      end

      <.async :let={orders} assign={@orders} retry="load">
        <.data_table rows={orders}>...</.data_table>
        <:empty>No orders yet.</:empty>
      </.async>

  Without `retry` a failure shows no button. The slots replace each part when the plain one does
  not fit: a `:loading` slot with `SutraUI.Skeleton`s in the shape of what is coming keeps the
  page from jumping.

  Loading again keeps the old value on the page, dimmed, until the new one is there. If that
  fails, the old value stays and the failure shows above it.
  """
  use Phoenix.Component

  alias SutraUI.Labels

  attr(:assign, Phoenix.LiveView.AsyncResult, required: true, doc: "What `assign_async` assigned")
  attr(:retry, :string, default: nil, doc: "The event that loads it again")
  attr(:class, :any, default: nil)
  attr(:rest, :global, doc: "`phx-target` is where `retry` goes")

  slot(:inner_block, required: true, doc: "The loaded value, as `:let`")
  slot(:loading, doc: "Instead of the spinner")
  slot(:failed, doc: "Instead of the message; gets the reason as `:let`")
  slot(:empty, doc: "Instead of the inner block when the value is `nil` or `[]`")

  def async(assigns) do
    ~H"""
    <div class={["async", @class]} aria-busy={@assign.loading && "true"} {@rest}>
      <%= if @assign.failed do %>
        <%= if @failed != [] do %>
          {render_slot(@failed, @assign.failed)}
        <% else %>
          <div class="async-failed" role="alert">
            <span>{Labels.get(:load_failed)}</span>
            <SutraUI.Button.button
              :if={@retry}
              size="sm"
              variant="outline"
              phx-click={@retry}
              phx-target={@rest[:"phx-target"]}
            >
              {Labels.get(:retry)}
            </SutraUI.Button.button>
          </div>
        <% end %>
      <% end %>
      <%= cond do %>
        <% @assign.ok? and @empty != [] and @assign.result in [nil, []] -> %>
          <div class="async-empty">{render_slot(@empty)}</div>
        <% @assign.ok? -> %>
          <div class="async-content">{render_slot(@inner_block, @assign.result)}</div>
        <% @assign.failed -> %>
        <% @loading != [] -> %>
          {render_slot(@loading)}
        <% true -> %>
          <SutraUI.LoadingState.loading_state wrap_card={false} spinner_size="default" />
      <% end %>
    </div>
    """
  end
end
