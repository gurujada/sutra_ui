defmodule SutraUI.PhoenixFitTest do
  # What makes the components fit Phoenix: links that navigate, events that reach a component,
  # tables that take a stream.
  use ExUnit.Case, async: true
  use Phoenix.Component
  use SutraUI

  import Phoenix.LiveViewTest, only: [rendered_to_string: 1]

  test "pagination with a path renders patch links, and no link past either end" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.pagination page={1} total_pages={3} path={&"/posts?page=#{&1}"} />
      """)

    assert html =~ ~r/<a href="\/posts\?page=2" data-phx-link="patch"/
    refute html =~ "page=0"
    assert html =~ ~r/<button[^>]*disabled/
  end

  test "events of pagination, calendar and stepper go to phx-target" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.pagination page={2} total_pages={3} on_page_change="page" phx-target="#here" />
      """)

    assert html =~ ~r/phx-click="page" phx-value-page="3" phx-target="#here"/

    html =
      rendered_to_string(~H"""
      <.calendar id="c" year={2026} month={5} select_event="day" phx-target="#here" />
      """)

    assert html =~ ~r/phx-click="day" phx-target="#here" phx-value-date="2026-05-05"/

    html =
      rendered_to_string(~H"""
      <.stepper current={1} select_event="go" phx-target="#here">
        <:step value="a">A</:step>
      </.stepper>
      """)

    assert html =~ ~r/phx-click="go" phx-target="#here"/
  end

  test "data_table takes a stream and opens a row on a click" do
    stream = Phoenix.LiveView.LiveStream.new(:users, 0, [%{id: 7, name: "Asha"}], [])
    assigns = %{stream: stream}

    html =
      rendered_to_string(~H"""
      <.data_table id="users" rows={@stream} row_click={fn {_id, user} -> "open-#{user.id}" end}>
        <:col :let={{_id, user}} label="Name">{user.name}</:col>
      </.data_table>
      """)

    assert html =~ ~s(<tbody id="users-rows" phx-update="stream">)
    assert html =~ ~s(<tr id="users-7">)
    assert html =~ ~s(phx-click="open-7")
  end

  test "an item that is a button does not submit the form around it" do
    assigns = %{}
    html = rendered_to_string(~H|<.item as="button">
  <:title>A</:title>
</.item>|)
    assert html =~ ~r/<button type="button"/

    html = rendered_to_string(~H|<.item as="a" navigate="/x">
  <:title>A</:title>
</.item>|)
    assert html =~ ~r/<a href="\/x" data-phx-link="redirect"/
  end

  test "a button with href takes a method" do
    assigns = %{}
    html = rendered_to_string(~H|<.button href="/logout" method="delete">Log out</.button>|)
    assert html =~ ~s(data-method="delete")
  end

  test "only the last crumb without a link is the current page" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <.breadcrumb>
        <:item>Settings</:item>
        <:item patch="/users">Users</:item>
        <:item>Asha</:item>
      </.breadcrumb>
      """)

    assert length(String.split(html, ~s(aria-current="page"))) == 2
    assert html =~ ~s(data-phx-link="patch")
  end

  test "drawer links navigate without loading the page anew" do
    assigns = %{}
    html = rendered_to_string(~H|<.drawer_item navigate="/x">X</.drawer_item>|)
    assert html =~ ~s(data-phx-link="redirect")
  end
end
