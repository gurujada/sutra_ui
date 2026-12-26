defmodule SutraUI.Timeline do
  @moduledoc """
  A vertical list of chronological events with dot markers and connector lines.

  Timeline provides the marker, the connector line and the time. You own the content of each
  event in the `:item` slot. The marker stands on its first line, so a person's
  avatar looks best as the marker itself.

  For work in progress, with a status per row, use `SutraUI.Activity`.

  ## Examples

      <.timeline>
        <:item time="2 hours ago">
          <h4>Deployed v2.4</h4>
          <p>Pushed to production, all checks green.</p>
        </:item>

        <:item time="Yesterday">
          <h4>Draft saved</h4>
        </:item>
      </.timeline>

      # Your own icons: the marker reads each item's attributes
      <.timeline>
        <:marker :let={item}>
          <span class="timeline-marker-icon"><.icon name={item.icon} /></span>
        </:marker>
        <:item time="09:12" icon="lucide-rocket">Deployed</:item>
      </.timeline>

      # Who did it, as the marker
      <.timeline>
        <:marker :let={item}><.avatar initials={item.icon} size="sm" /></:marker>
        <:item time="09:12" icon="AR"><p><strong>Asha</strong> approved the proof</p></:item>
      </.timeline>

  ## Slot Attributes

  The `:item` slot accepts:

  * `time` - When it was, at the end of its first line.
  * `icon` - Text or emoji shown in the marker, or whatever your `:marker` reads. Falls back to a dot.
  * `current` - The one that is now: its marker is filled.
  * `class` - Additional CSS classes for this item.

  ## Slots

  * `:item` - Timeline entry content.
  * `:marker` - Optional custom marker. Receives the current `:item` slot attrs
    as the slot argument.

  ## Accessibility

  - Uses an ordered list (`<ol>`) to convey sequence.
  - The marker and connector line are decorative (`aria-hidden="true"`).
  - The timestamp uses a semantic `<time>` element.
  """

  use Phoenix.Component

  attr(:class, :any, default: nil, doc: "Additional CSS classes")
  attr(:rest, :global, include: ~w(id aria-label), doc: "Additional HTML attributes")

  slot :item, required: true do
    attr(:time, :string, doc: "When it was, at the end of its first line")
    attr(:current, :boolean, doc: "The one that is now: its marker is filled")
    attr(:icon, :string, doc: "Text or emoji shown in the marker")
    attr(:class, :any, doc: "Additional CSS classes for this item")
  end

  slot(:marker, doc: "Custom marker rendered for each item.")

  def timeline(assigns) do
    ~H"""
    <ol class={["timeline", @class]} {@rest}>
      <.timeline_entry
        :for={item <- @item}
        time={item[:time]}
        icon={item[:icon]}
        class={item[:class]}
        current={item[:current]}
        marker={@marker}
        item={item}
      >
        {render_slot(item)}
      </.timeline_entry>
    </ol>
    """
  end

  attr(:time, :string, default: nil, doc: "When it was, at the end of its first line")
  attr(:icon, :string, default: nil, doc: "Text or emoji shown in the marker")
  attr(:class, :any, default: nil, doc: "Additional CSS classes for this item")
  attr(:current, :boolean, default: false)
  attr(:marker, :any, default: [])
  attr(:item, :any, default: nil)
  attr(:rest, :global, include: ~w(id), doc: "Additional HTML attributes")

  slot(:inner_block, required: true, doc: "Timeline item content")

  defp timeline_entry(assigns) do
    ~H"""
    <li
      class={["timeline-item", @class]}
      data-current={@current}
      aria-current={@current && "step"}
      {@rest}
    >
      <div class="timeline-marker" aria-hidden="true">
        <%= if @marker != [] do %>
          {render_slot(@marker, @item)}
        <% else %>
          <span class="timeline-marker-icon">
            <span :if={@icon}>{@icon}</span>
            <span :if={!@icon} class="timeline-dot"></span>
          </span>
        <% end %>
        <span class="timeline-line"></span>
      </div>
      <div class="timeline-content">{render_slot(@inner_block)}</div>
      <time :if={@time} class="timeline-time">{@time}</time>
    </li>
    """
  end
end
