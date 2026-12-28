# Sutra UI Patterns

Use this reference when choosing APIs, reviewing component usage, or deciding
how much state belongs in Sutra versus the parent LiveView.

## Source Of Truth

Inspect the component module before using exact attrs or events:

```bash
rg -n "attr\\(|slot\\(|def .*\\(assigns\\)" lib/sutra_ui/{component}.ex
```

Use demo pages for composition examples, but do not treat demo copy or layout as
library API.

## Composition Model

- Start with the smallest primitive that does the job.
- Prefer slot-owned markup for content-heavy components.
- Pass `class` for local layout or size overrides.
- Pass `phx-*`, `aria-*`, and `data-*` as globals when the component exposes
  `:rest`.
- Keep persistence, validation, navigation, and business rules in the parent
  LiveView.
- Use Sutra primitives for structure and behavior, then compose richer app UI
  with slots. For example: `card` + `header` + `table`, `popover` + `calendar`,
  `activity` + `response`, or `tab_nav` + route-backed LiveView state.

Good component shape:

```heex
<.timeline>
  <:item time="12 min ago">
    <div class="flex items-start gap-3">
      <.avatar initials="AM" />
      <p><strong>Alex</strong> created a project</p>
    </div>
  </:item>
</.timeline>
```

Avoid over-specific APIs that force `title`, `subtitle`, `avatar`, `marker`,
`action`, and similar attrs when the item content should just be a slot.

## Icons

Sutra UI does not provide a general icon helper or icon library. If the host
application already has `<.icon>` or Lucide configured, use that app helper.
Otherwise use inline SVG with `aria-hidden="true"` for decorative icons, or an
accessible label for icon-only controls.

Do not invent `SutraUI.Icon`, `icon_name`, or demo-only icon helpers in library
examples. Icon-only buttons must include `aria-label`.

## Forms And Validation

Use Phoenix forms and changesets. Sutra `input/1` accepts
`field={@form[:field]}` and automatically reads `id`, `name`, `value`, and
field errors.

`input/1` hides changeset errors until `Phoenix.Component.used_input?/1` says
the field has been used. This is the right behavior for live validation: typing
in the first field should not show every other empty field error.

Use:

```heex
<.form for={@form} class="form" phx-change="validate" phx-submit="save">
  <.input field={@form[:name]} label="Name" />
  <.input field={@form[:email]} type="email" label="Email" />
  <.input field={@form[:bio]} type="textarea" label="Bio" rows={4} />
  <.button type="submit">Save</.button>
</.form>
```

For manual errors without a form field, pass `errors={...}` explicitly.

## Native Inputs Versus Sutra Components

- `<.input type="date">` and `type="time"` draw Sutra's pickers over the browser's input, so
  they post and test like it; `native` keeps the browser's own. `datetime-local` needs a `zone`.
- Use `<.calendar>` when the app needs a visible calendar grid, custom date
  selection, disabled dates, range selection, or composition inside another UI.
- Every form select is `<.select>` (a real `<select>` with SutraUI's list on top, a
  bottom sheet on phones): `<.input type="select" options={...}>` for a labelled field,
  `<.select field={@form[:x]} options={...} label="...">` bare. `searchable`, `multiple`,
  `prompt`, option groups and `native` (browser control only) are attributes. Build the
  list from `select_option/1` only when options need markup.
- Use `<.slider>` for single range input and `<.range_slider>` for dual-handle
  range selection.

## Hook-Based Components

Hook-based components need stable `id`s when the component requires one.
Runtime colocated hooks live with components and do not require npm packages.

Use Phoenix events and helpers instead of client framework callbacks:

```heex
<.button phx-click="archive" phx-value-id={@item.id}>Archive</.button>
```

Do not convert this to `on_click`, `onSelect`, `onOpenChange`, or similar
framework-style props unless the component module documents that attr.

Under a Content-Security-Policy, runtime hooks render an inline `<script>`: pass
`nonce={@csp_nonce}` to each component that has one (`dropdown_menu`,
`popover`, `tabs`, `slider`, `drawer`, `chat_log`, ...). An `avatar` needs an `id` for its
fallback hook. `skeleton` and `carousel` `width`, `height` and `gap` take
classes (`w-48`, `gap-4`), not CSS lengths.

## Feedback And Overlays

- A `flash` closes only through its × button. Never add `phx-click` to the flash
  box; selecting text or following a link in it must not dismiss it. Its message
  is a `div`, so block content is valid.
- A `dialog` is div-based on purpose (screen sharing); never swap in the native
  `<dialog>`. A dialog taller than the screen scrolls inside it and keeps its
  natural width up to its max width.
- A `dialog` takes `placement`: `center`, `side` (docked right from 768 px), `sheet`
  (bottom sheet on phones) or `popover` (a card under its `anchor` from 640 px).
  All are the same div-based dialog.
- `command` and `command_dialog` are a searchable menu written in HEEx, for one place in the
  app. `command_palette` is the app's Cmd+K (shortcuts, pages, arguments, server search). Both
  dialogs are div-based. Put the palette once in the layout, set it up with
  `on_mount: [{SutraUI.Commands.Live, MyAppWeb.Commands}]`, and define actions in a
  `use SutraUI.Commands` module; never hand-write the filtering in a hook.
- A closed `popover`, `dropdown_menu` or `select` list takes no layout room. An open
  `popover` or `dropdown_menu` flips or shifts to stay inside the viewport.
- Pass `chevron={false}` to a `dropdown_menu` whose trigger is only an icon (with
  an `sr-only` label).
- `button` passes `popovertarget`, `popovertargetaction` and the `form*`
  attributes through.

## URL Tabs

For tabs that need their own URL use `tabs` with `patch` on each tab (one LiveView, `value`
from `handle_params`; `keep` for instant return and preserved typing) or `navigate` (separate
LiveViews of one `live_session`; a `nav` with `aria-current`, no panels). Do not build tabs from
`phx-click` plus an assign: the URL, reload and back button would not work. Patch tabs switch on
the client before the server answers, so keep the server's render of `value` equal to the
clicked tab.

## Times

Show absolute times in the place's zone with `<.local_time at zone format>` (`zone` is
required) and relative ones with `<.relative_time at>`. Do not format times with
`Calendar.strftime` in templates; `SutraUI.Time.format/3` is the one wording (24-hour clock).
The server renders the final English words; the hook refreshes relative words and adds the
viewer's time when their zone differs. Showing a time in a named zone needs the app's time
zone database (`config :elixir, :time_zone_database, Tz.TimeZoneDatabase`).

## CSS And Theming

Sutra library source uses semantic CSS classes in `priv/static/sutra_ui.css`.
Do not move reusable component styling into HEEx utility strings.

Applications may still use `class` for layout:

```heex
<.card class="max-w-md">
  <:content>...</:content>
</.card>
```

Never write `style=` attributes: a strict `style-src 'self'` blocks them. Use
classes; Sutra itself maps computed sizes through `data-pct` (an integer 0-100)
and CSS custom properties.

Theme through CSS variables such as `--primary`, `--background`, `--border`,
and `--ring`. Do not hard-code one-off brand colors inside reusable Sutra
components.

## AI Primitives

`response/1` renders model output. It accepts plain text or Markdown, can mark
content as streaming, and can reveal text by chunk, word, character, or line.
The parent LiveView owns provider streaming and passes the current text.

`activity/1` renders safe progress rows. It is not a transcript of private
reasoning. Render steps like "Searching docs", "Reading files", or "Writing
summary", not hidden reasoning.

## Review Checklist

- Exact attrs and slots come from source modules, not memory.
- No invented component props.
- No invented icon helper or icon dependency.
- No external JS/npm dependency was added.
- Hook-based components have stable ids.
- Under a CSP: `nonce` on hook components, `theme_script` in the root layout, no
  `style=` attributes, no `phx-click` on a flash box, no native `<dialog>`.
- Forms use Phoenix changesets and `used_input?/1` behavior.
- Component content is slot-owned when users need custom markup.
- Docs and demo snippets match rendered previews.
- Accessibility labels, roles, disabled states, and keyboard behavior are not
  removed while customizing UI.
