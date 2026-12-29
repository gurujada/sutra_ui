# Changelog

All notable changes to Sutra UI will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.5.0] - 2026-12-29

### Added

- **form_guard**: once in the layout. A LiveView form that is refused goes to its first error, and a form with `data-unsaved` asks before a person leaves it with something typed (links, Back, a reload, closing the tab), with the `confirm_host` dialog when there is one. `sutra_ui/forms`
- **rows_for**: rows of a form that people add, remove and reorder, over `inputs_for` and Ecto's `sort_param` and `drop_param`. The handle lifts a row with a mouse or a finger while the others make room, and moves it with the arrow keys; the focus goes where the work is
- **sortable**: a list that people put in order, saved as they go: `<.sortable :let={page} id="pages" items={@pages} on_move="move_page">`. In a column, in a row or on several lines, as its classes lay it out; with a mouse, a finger or the arrow keys. The event has the item, its new place and the whole order. An item the server does not move goes back, and quick moves on a slow connection hold. It takes a list or a stream. `rows_for` has the same dragging (`sutra_ui/sort`), and both tell screen readers the new place
- **async**: the states of an `assign_async` value: loading, failed with a `retry`, `:empty` and loaded. Loading again keeps the old value on the page
- **chat_log, chat_message, chat_composer, chat_divider**: a conversation that follows its newest message unless the reader scrolled up (a button back counts what is new), loads earlier messages without moving the page, and shows who is typing, what is being sent and what failed. The box grows, sends on Enter, takes files by picker, drop and paste, keeps the text until the server has taken it, and turns into Stop while an answer is on its way. `:quote` shows what a message replies to, `:context` what is being replied to or edited, and `copy` takes the text to copy. It fills what it is in and goes by that width, so it fits a side panel
- **response**: tables, checklists, strikethrough, bare links, GitHub's alerts and LaTeX formulas in Markdown, without a setting. Code blocks name their language and have a copy button. KaTeX draws the formulas when the app gives it to `useMath` (`sutra_ui/markdown`). `config :sutra_ui, mdex_options: [...]` holds for every response
- **dialog**: `close_button` shows the cross in the corner without an `on_cancel`
- **confirm**: `data-confirm-keep` is the word on the Keep button. Browser code can ask with the dialog: dispatch `sutra-ui:ask` on `window` with `{prompt, yes}`
- **form errors**: `config :sutra_ui, error_translator: {MyAppWeb.Errors, :translate_error}` translates the errors of every form component
- **radio_group**: `field`, `value` and `description`, as in `<.input>`
- **live_select**: `label`, `description` and `errors`; a `field`'s value is the first choice, and its errors show
- **pagination**: `path`, a function from a page to its path, makes the pages patch links
- **data_table**: streams, `row_id`, `row_click` and `row_item`, as in the table Phoenix generates
- **links**: `navigate` and `patch` on `dropdown_item`, `context_menu_item`, `drawer_item`, `item` (`as="a"`) and `badge`; `patch` on a breadcrumb item; `method` and `target` on a `button` with `href`
- **phx-target**: `pagination`, `calendar`, `stepper`, `tree_view`, `input_otp`, `file_upload` and `range_slider` send their events to it, so they work in a LiveComponent
- **labels**: `calendar_months`, `calendar_weekdays` and `go_to_step`
- **dialog**: `label`, its name when there is no title
- **activity**: `time` on a row (a duration or a time at its end)
- **tree_item**: `navigate` and `patch`, beside `href`
- **calendar**: `week_start={7}` is Sunday, as in the date pickers (`0` still is too)
- **every component**: `class` and the other class attributes take a list or a string; the older components took only a string
- **labels**: `SutraUI.Labels` holds every word the components write themselves ("Close", "Previous month", "Uploading…"), including the ones the date pickers and the command palette draw in the browser. Change them once with `config :sutra_ui, labels: %{close: "Cerrar"}`, or name a function (`labels: {MyAppWeb.SutraLabels, :label}`) to translate with Gettext in each request's locale. Attributes still win
- **input_otp**: `field`, `label`, `description` and `errors`, drawing the same field group as `<.input>`; `id` and `name` come from the field. Without them the slots render alone
- **pagination**: `total_pages` is optional. Without it pass `has_next`, and the component shows previous, the current page and next, so a page needs no count query
- **mix sutra_ui.install**: merges the extracted hooks into the LiveSocket in `assets/js/app.js`, says what to add when esbuild has no `NODE_PATH` for them, and names what goes in the layouts (`toast_group`, `confirm_host`, `form_guard`, `theme_script`). It tells how to remove daisyUI, whose class names clash, when it finds it. `--no-js` skips it. A file it does not recognise is left alone and the lines to add are printed
- **alert, badge, toast**: `unstyled` opts into a caller-styled shell. Unstyled alerts and toasts render their direct inner block and accept `as="p"` or `as="div"`; unstyled toasts leave controls and lifecycle to the caller.
- **toast**: Standalone toasts accept `close={false}` for persistent notices whose action owns their lifecycle.
- **date_picker, date_range_picker, time_picker, datetime_picker** (`SutraUI.DatePicker`): a segmented field in the app's locale order, day-month-year by default (`config :sutra_ui, locale: "en-IN"`, or the `locale` attribute; never the viewer's browser; `<html lang>` only names the months and weekdays), the current day, month and year marked in the calendar, with the words of `SutraUI.Time` ("20 Oct 2026 – 26 Oct 2026 · 7 days") (digits fill a segment and move on, arrow keys step it, `Backspace` clears, paste reads a whole value, the number keyboard on phones) and a calendar in a div-based popover (so it shows in a screen share; a bottom sheet below 640 px) with months and years to jump to, presets and, for a range, its length as it is drawn. The browser's own `<input type="date|time|datetime-local">` is the posted field and the whole picker until the extracted `.DatePicker` hook (`sutra_ui/dates`) mounts, so forms work without JavaScript; the hook fires the input's own `input` and `change`, so `phx-change` and `used_input?` work as with any input. Posts `2027-03-15`, `name[start]`/`name[end]` (key names configurable), `09:00` (optional step) and `2027-03-15T09:00:00+05:30`
- **datetime_picker zones**: the wall time is shown and posted in its required `zone` with that moment's offset. A clock change is shown, never guessed: a skipped time posts nothing and says so; a repeated hour is a choice in a warning tone, with full-size buttons "01:30 EDT (−04:00)" and "01:30 EST (−05:00)". The viewer's time is added as a hint when the browser's zone differs ("Thu 22:30 your time"), as for `local_time`
- **presets**: quick choices over the calendar, off unless asked for: `presets` for the usual ones, or a list. Day presets `today`, `tomorrow`, `next_monday`, `end_of_week`, `end_of_month`; range presets `last_7_days`, `last_30_days`, `this_week`, `this_month`, `last_month`; apps add their own with a value. `preset_key` on a range picker also posts `name[preset]` with the key, so a filter's shared link stays relative
- **SutraUI.DateRules**: one struct (min and max as dates, `:today` or `{:today, days}`, disabled dates and weekdays, shortest and longest range, minute step) that disables days in the calendar, marks a typed value, and checks on the server with `DateRules.validate/4` and `validate_range/5` (defined when Ecto is present; Ecto is an optional dependency; pure `errors/3`, `check_date/3`, `check_range/4`, `check_time/2` need none). "Today" is the day in the picker's zone
- **calendar**: `rules` (a `SutraUI.DateRules`) disables the days it refuses
- **time**: `SutraUI.Time.from_wall/3` (a wall time as an instant, reporting `{:gap, ...}` and `{:ambiguous, ...}`) and `SutraUI.Time.parse_datetime/3` (what a datetime picker posts, in a zone)
- **test**: `SutraUI.Test`, the one import for tests: `pick/4` and `params/3` (a date, range, time, datetime or preset through the real inputs; `SutraUI.Test.Dates`), `assert_toast/3`, `refute_toast/3` and `confirm/2`
- **time (browser)**: `formatDay/2` in `sutra_ui/time` writes a day in the words of `SutraUI.Time.format/3`
- **select**: A select for forms. The server renders a real `<select>` (posted value, `phx-change`, `to_form`/`field`, validation, no-JS) and SutraUI's trigger and list beside it; the extracted `.Select` hook (`sutra_ui/select`) hides the `<select>`, opens the list under the field and fires the `<select>`'s own `input` and `change`. The open list is page markup, so it shows in a screen share. New attributes: `options` (strings, `{label, value}`, `{label, value, disabled: true}`, `{group, options}`), `field`, `label`, `prompt` (also a clearing choice in the list), `multiple` (chips in the trigger), `searchable` (`nil`: from 10 options), `native`. On phones (below 640 px) the list is a bottom sheet with the label as title, a Close button and finger-sized rows; its search box takes focus only when tapped. On larger screens the list flips above the field or shifts to stay on screen and scrolls inside the room it has. WAI-ARIA select-only combobox (editable with search) and listbox; arrows, Home/End, PageUp/PageDown, type-ahead, Enter/Space, Tab, Escape
- **assets**: `sutra_ui/fit` (the viewport-fitting code popover and dropdown_menu carry inline, as a module for hooks that can import) and `sutra_ui/select`
- **assets**: Widgets with real logic are one source module in `assets/js/<widget>/` with `node --test` tests, built (esbuild, maintainers only: `mix assets.build`) into the committed `priv/static/<widget>.js` and exported by a root `package.json`. An app's esbuild resolves `import {X} from "sutra_ui/<widget>"` through `deps` in `NODE_PATH`; a test fails when a built file is older than its source. See the JavaScript Hooks guide
- **time**: `relative_time` and `local_time` (see `SutraUI.Time`), and `SutraUI.Time.format/3` with the named formats `:date`, `:short`, `:long`, `:day`, `:time`, `:date_time`, `:day_time`, `:full`, `:month`. Times show in the place's zone on a 24-hour clock ("Mon 5 Oct, 14:30 IST"); the server renders final English words in `<time datetime title>`; `relative_time` takes `length` (`:long` or `:short`); an extracted hook (`sutra_ui/time`) refreshes relative words from one shared page timer and adds the viewer's time when the browser's zone differs. No time zone database is bundled: the app configures one (`tz`), and a missing one raises an error naming the config
- **badge**: Variants `info`, `warning`, `brand` and `ai` on new theme tokens (`--info`, `--warning`, `--brand`, `--ai`, each with a `-foreground`, light and dark); `appearance` `solid` (default), `soft` and `dashed` for every variant; an `icon` slot. `data-variant` and `data-style` are rendered
- **dialog**: `placement` `center` (default), `side` (docked right and full height from 768 px, a bottom sheet below; `size` `md`/`lg`/`xl` sets its width), `sheet` (bottom sheet on phones, centred card above) and `popover` (a card hanging under its `anchor`, or the trigger that opened it, from 640 px; a bottom sheet below). Still div-based; the popover's top is set through the CSSOM (`--popover-top`), never a `style` attribute
- **avatar**: `avatar_group/1`, a stack with "+n" beyond `max`, faces parted by a background-colour ring; one `role="group"` named by `label` and every name, and each face shows its name as a tooltip
- **empty**: `variant="inline"` (one quiet line), the inner block as the one description line, an `action` slot (beside `actions`), `data-variant`, and no description or action markup when none is given
- **tabs**: `segmented/1` (a single choice out of two to six, a real radio group for forms or a standalone `click`) and `filter_tabs/1` ("All · Mine · Waiting" with counts; links with `aria-current` or buttons with `aria-pressed`)
- **tabs**: URL tabs. Each `tab` takes `patch` (tabs as routes of one LiveView), `navigate` (tabs that are separate LiveViews) or neither (client-only, unchanged). Patch tabs switch on the client at once (active tab and panel, or a loading state), then patch the URL; the app sets `value` from `handle_params`, so reload and direct links land on the right tab. Only the active panel is rendered unless `keep` (`true` or a list of visited values, see `SutraUI.Tabs.visit/2`) leaves visited panels in the DOM, hidden, with typed values of plain fields preserved. Patch tabs use the ARIA tabs pattern with manual activation; navigate tabs are a `nav` of links with `aria-current`. New `value`, `keep`, `label` and `loading_label` attributes, `data-state` on tabs and panels, `data-mode`. `default_value` is no longer required when `value` is given. `filter_tabs` shares the tab link and button handling
- **popover, dropdown_menu, select**: The open card is `position: fixed`, placed from the trigger's rectangle (`sutra_ui/fit`, inline copies in the two runtime hooks), so a scrolling or `overflow: hidden` ancestor such as a dialog body no longer clips it. It follows the trigger on scroll (capture, so scrolling ancestors count) and resize, and closes when the trigger scrolls out of view; it flips to the side with more room, shifts to stay on screen and caps its height. Positions are set through the CSSOM. An ancestor with a `transform`, `scale` or `filter` becomes the containing block of fixed cards (the position is corrected, but its overflow still clips); the dialog panel now uses `scale: none` when open for that reason
- **popover, dropdown_menu**: When the card fits on neither side it now takes the side with more room (and caps its height to it). An open card flips to the other side or shifts to stay inside the viewport (a dropdown opened near the right edge at 390 px wide ran off-screen), and caps its width to the viewport. Positions are set through the CSSOM, never a `style` attribute
- **command palette**: `SutraUI.Commands` (behaviour: `actions/1` read per socket, `sources/0`, `search/3`), `SutraUI.Commands.Action`, `SutraUI.Commands.Live` (an `on_mount` hook and the palette's events), `SutraUI.Commands.Palette` (`command_palette/1`, `show_palette/2`, `hide_palette/2`), `SutraUI.Commands.Match` and `SutraUI.Commands.Test`. The palette is a div-based `dialog` (visible in a screen share) with the look of `command`: a combobox over a listbox, opened with `mod+k` (configurable) or a button, with arrows, Enter, Escape (back one step, then close), focus trapped and returned, and results announced. Actions are one of navigate, patch, href, push event, JS command, copy or a server function; they can have a danger tone, a `disabled` reason, `confirm`, `children` (pages) or `args` (choice, server search or text, asked in turn). Server actions are looked up again by id, `allow` is checked again and arguments are validated before they run. Search runs in the browser for actions (words in order, starts of words first, one typo in a word of five letters or more, accents and case ignored) and the same rules in Elixir (`Match`, checked against shared fixtures); server sources answer under their own headings from a task, and an older answer never covers a newer one. Shortcuts are chords and sequences (`mod+k`, `g h`), never typed into text fields, and `?` lists them; recent actions are kept in `localStorage`. Telemetry `[:sutra_ui, :commands, :search | :run]`. The browser module is `sutra_ui/commands` (extracted hook, bundled by your esbuild)
- **toast**: One stack for flashes and server toasts. `toast_group/1` goes in the layout (`live` makes it a LiveComponent, `SutraUI.Toast.Group`); `SutraUI.Toast.send/3`, `update/3` and `dismiss/2` work from a LiveView, a LiveComponent or any process (`to: pid`); `put_toast/4` queues a toast on a conn or socket that survives a redirect. Toasts stack (at most 3 visible, older ones fold into "+n more"), have an id the server can update in place or dismiss, run an exit animation whoever dismisses them, and time out by kind (info and success 5 s, warning 8 s, errors and toasts with an `:action` stay; an explicit `:duration` on an action adds a countdown line). The timer pauses on hover and focus and resumes with the time left. Kinds `info`, `success`, `warning`, `error` render a word and an icon, `role="status"` or `role="alert"`, theme tokens only (new `--success` token). `corner` (six positions, bottom right by default; always full width at the bottom on phones) and `--toast-offset-bottom` / `--toast-offset-top`. A `render` function replaces the inside of a toast, `labels` the built-in words. Browser code can ask for a toast (`toast("success", "Copied")` from `sutra_ui/toast`). A "Can't reach the server" notice appears 3 s after a disconnect and goes away on reconnect. `SutraUI.Toast.Test.assert_toast/3` and `refute_toast/3`. The logic is `assets/js/toast/`, built to `sutra_ui/toast`, imported by an extracted `.ToastGroup` hook
- **confirm**: `confirm_dialog/1` (`title`, `consequence`, `confirm` (the verb on the button), `keep`, `tone`, `event`, `values`, `target`, extra fields in the inner block, or host-controlled with `show` and `on_cancel`), opened with `SutraUI.open_confirm/1`. `confirm_host/1` once in the layout (its `title`, `confirm` and `keep` are the defaults) makes every `data-confirm` (with `data-confirm-title`, `data-confirm-verb`, `data-confirm-tone`) use the same styled dialog instead of `window.confirm()`: the click, or a form submit, is caught in the capture phase before LiveView and phoenix_html see it, and replayed on the verb. `role="alertdialog"`, the page behind `inert`, focus trapped, Esc means Keep, focus starts on Keep for a danger action and returns to the trigger. `SutraUI.Confirm.Test.confirm/2`. The logic is `assets/js/confirm/` (`sutra_ui/confirm`, `installConfirm/0` for `app.js`)
- **toast**: A toast has no title unless the caller passes one: the message is the one line, and the kind is the icon, the colour and a screen-reader word
- **confirm**: A danger confirmation shows the triangle-alert icon with its title; an alert dialog reads from one left edge, and its buttons stack full width on phones
- **dialog**: `alert` (`role="alertdialog"`), `initial_focus` (a selector) and `inert_page`; focus returns to what opened the dialog when it closes
- **avatar**: `status` (`online`, `away`, `offline`; default none) on `avatar` and per person (`:status`) in `avatar_group`: a small dot cut into the avatar's edge with a ring in the background colour, in the `--success`, `--warning` and muted tokens, and a screen-reader word ("online"), never colour alone; the group's accessible name includes each status ("Online now: Asha Rao (away)"). The app supplies the state (for example from `Phoenix.Presence`); SutraUI holds no presence logic

### Changed

- **dialog, drawer, command palette**: the page behind no longer scrolls with the wheel or a finger on the backdrop, and the first focus goes to something one can see, not to the hidden field under a select or a date picker
- **calendar**: with an `id`, the arrow keys, Home, End, PageUp and PageDown move between the days and months
- **live_select**: left with text that is no choice, a single select goes back to the choice it had; it used to post nothing and show the text. After a pick with `quick_tags` the arrows go on from there
- **drawer**: redrawn to match the other components: a close button, a title from `label`, quiet group names, aligned icons, and the colours of the theme. `--sidebar-*` now follow `--popover`, `--accent` and `--border` unless you set them
- **timeline**: redrawn. The marker, the title and the time stand on one line, with the time at its end, no longer above the title; an icon or an avatar can be the marker, and `current` on an item fills it
- **range_slider**: a handle stays where it is let go: an answer to an earlier place no longer pulls it back, and it stands exactly on its step. Marks are only where a handle can stand, a press on a mark or beside the track brings the nearest handle, two handles in one place can be parted again, and `format` holds for the marks and while dragging. `on_slide` is sent while the handle moves, at most once in `debounce` ms
- **mdex**: `mdex_native` is a dependency, since MDEx 0.16 no longer brings its parser
- **toast**: no thick coloured edge; the icon and the tint say what kind it is
- **command_palette**: a search looks at titles and keywords, no longer at the name of the group
- **dialog**: as wide as its size allows, whatever is in it; it was as narrow as its content
- **tooltip**: the hook is extracted (`sutra_ui/fit`), so a tooltip is no longer cut off by a scrolling container and stays inside the window. It describes the control inside, not a wrapper around it
- **range_slider**: a form name keeps its brackets: `filter[price]` posts `filter[price_min]`, not `filter[price]_min`
- **accordion**: item ids start with the accordion's own, so two on a page cannot clash
- **form errors**: a small outline icon and `.field-error`; `.radio-group-error` is gone
- **drawer**: focus moves in and back, Escape closes it, and a `current` you set is left alone
- **command_palette, command_dialog**: on the popover surface instead of the page background, 36 px rows (44 px on phones), more room above each heading. An action's icon is 16 px whatever size its icon class sets. The command menu starts with its first item active, so Enter works at once
- **date pickers, calendar**: today is a dot under the number instead of a box; the popup is as wide as its calendar, not as the field; the parts of the field are evenly spaced; presets are quiet buttons, four of them two by two
- **input_otp**: one even line between slots. **segmented**: the active option looks like an active tab. **file_upload**: a 1 px dashed edge. **input**: the label sits 6 px above every kind of input
- **activity, timeline**: one look. The same marker, line and text; Activity shows each status as an icon (a spinner, a check, a cross) and a screen-reader word, where it was a coloured dot; a pending row is muted. An entry without an icon has a plain dot, with no circle around it. `p` inside a row is muted
- **response**: line height, headings and tables follow the rest of the library (headings no longer reach page-title size in a chat). While Markdown streams the cursor follows the last word instead of sitting on a line below it. Custom content keeps normal white space
- **calendar**: looks like the date pickers' calendar: borderless arrows, refused days struck through
- **context_menu**: the danger item, labels, icons and opening animation match `dropdown_menu`; a submenu opens to the left when there is no room on the right
- **hover_card**: placed like `popover`: it flips and shifts to stay on screen and is not clipped by a scrolling ancestor. Its hook is now extracted, so it needs the merged `phoenix-colocated/sutra_ui` hooks; `nonce` is unused
- **input_otp, file_upload**: OTP slots are as high as inputs (36 px, 40 px on phones); the upload's progress bar, remove button and error text match `progress`, `button` and field errors
- **docs**: the command menu (`command`, `command_dialog`) and the command palette (`command_palette`) are told apart, with a table in `SutraUI.Command`
- **phones**: below 640 px buttons, inputs, selects, dropdown triggers, pagination, the date pickers and the close buttons of dialogs, toasts and flashes are 40 px high. Checkboxes and switches look the same but take a tap in a 40 px area, and a label with one inside is 40 px high. Your own `h-*` and `size-*` classes still win
- **theme**: the colour and radius tokens are declared with `@theme inline`, so a theme scoped to an element (`.theme-paper { --primary: … }`) reaches Tailwind's colour utilities inside it. Utilities now compile to `var(--primary)`; `var(--color-primary)` in your own CSS still works, with the page's theme; use `var(--primary)` to follow a scoped one. JavaScript that read `--color-primary` from the page should read `--primary`
- **input_otp**: the posted input is an unseen text input, no longer `type="hidden"`: LiveView counts a hidden input as used at once, so an untouched code showed its error. Tests that select `input[type=hidden]` should select it by name
- **command_palette**: long titles and reasons wrap instead of being cut off
- **skeleton**: its screen-reader label is "Loading" (was "Loading..."), the same label as `spinner`
- **alert**: Added info, success and warning variants, optional title and action slot. The default announcement role is now `status`; destructive alerts retain `alert`, and callers can override the role.
- **date_picker, date_range_picker, time_picker, datetime_picker**: draw the same field group as `<.input>` (`fieldset mb-5 gap-1.5`): a visible `label` that focuses the picker, `description`, `errors` (and a `field`'s errors once used), `aria-invalid` and `aria-describedby`. New `description`, `errors` and `bare` attributes; `bare` renders the control alone for custom layouts (the pickers used to draw no label at all, so pass `bare` where you drew your own)
- **input** (breaking): `<.input type="date">`, `type="time"` and `type="datetime-local"` with a `zone` render the pickers (new `zone`, `rules` and `locale` attributes; `min`/`max` become the rules, `step` in seconds becomes minutes). `native` keeps the browser's control, and a `datetime-local` without a `zone` stays native, because a wall time needs a place. A date, time or select input with neither `id` nor `name` also stays native
- **date_range_picker**: at least 20rem wide (never more than its container), so both dates sit on one line; in a narrower container the dates stack, the dash leading the second
- **response**: uses MDEx's `auto_close` instead of the deprecated `streaming` option (requires `mdex ~> 0.14`)

- **command_dialog**: Now a div-based `SutraUI.Dialog` (it was a native `<dialog>`, invisible in some screen shares): the root element is a `div` with `role="dialog"`, it takes `show`, opens and closes with `show_command_dialog/2` and `hide_command_dialog/2` as before, and the `.CommandDialog` hook is gone. Its CSS is now `.dialog-panel.command-dialog`; styles that targeted the native `dialog.command-dialog` must move. Apps that want shortcuts, pages or server search use `command_palette` instead; the inline `command` is unchanged
- **input** (breaking): `<.input type="select">` renders `SutraUI.Select` instead of a bare `<select>` inside a `<label>`. The attributes are the same (`field`, `options`, `prompt`, `multiple`, errors) and the posted value is still the `<select>`'s. The label is now a sibling `<label for>` (not a wrapper), the `<select>` is hidden once the hook runs, and `searchable` and `native` are new. Pass `native` for the old browser-only control
- **select** (breaking): `select/1` takes `options` or a `field` and renders a real `<select>`; `id` is optional when `name` or `field` is given. The `select_option`/`select_group`/`select_separator` form still works and still keeps a hidden `<input>` instead of a `<select>`; its `<:trigger>` content is no longer overwritten by the chosen label. The `.Select` hook is now **extracted** (it imports `sutra_ui/select`): merge `phoenix-colocated/sutra_ui` into your LiveSocket, as for `dialog`; the `nonce` attribute is unused. `search_placeholder` defaults to "Search..." and `searchable` defaults to `nil`
- **input** (visual change, every `<.input>` type in every app): Fields keep one rhythm: label, description, control and error sit 6 px apart in one group, with 20 px before the next field (`fieldset mb-5 gap-1.5`, up from `mb-2`; the error no longer adds its own top margin). Forms gain about 12 px between fields and lose the 24 px gaps that sat between label, control and error. Check dense forms after upgrading
- **badge, flash, activity**: `badge-success`, the flash colours and the complete activity dot use theme tokens (`--success`, `--info`, `--destructive`) instead of fixed green, blue, red and emerald
- **toast** (breaking): `toast_container/1` is a deprecated wrapper of `toast_group/1` (flash only) and goes away in 0.6; `flash_group` does not exist in this package, so there is nothing to wrap. `toast/1` takes `kind` (`info`, `success`, `warning`, `error`) and an `icon` slot; `variant` still works as a deprecated alias (`default` is info, `destructive` is error). The `.toaster` CSS block, `.toast-container`, `.toast-success`, `.toast-destructive`, `.toast-show`, `.toast-hide` and `.toast-hidden` are gone: toasts are styled by `data-kind` and `data-state`. The inline `.ToastContainer` runtime hook is replaced by the extracted `.ToastGroup` hook, so apps must merge the generated `phoenix-colocated/sutra_ui` hooks into their LiveSocket (as for `dialog`); the 0.4 `toast` push event still works
- **input**: `type="range"` takes a `nonce` and passes it to its slider, which did not work under a strict Content-Security-Policy
- **avatar**: an avatar without an `id` no longer renders an inline `onerror` handler (a strict CSP blocks it) and so has no image-failed fallback; give it an `id` (and `nonce`) for the hook. No component renders an inline event handler. Initials are now foreground on a tint of the primary colour, alone or in a group, instead of grey on grey. `announce_status` (default true) is for groups and custom composition that name the status themselves
- **tabs**: One call that mixes `patch` and `navigate` tabs now raises an `ArgumentError` (it silently became a nav bar of links)
- **dialog**: An open dialog stays open when its parent LiveView re-renders (the class the hook set was reset by the patch); the server's own `show` change still wins. The rendered `data-show` carries that state
- **command_palette**: Focus returns to what opened the palette through the dialog hook, which returns focus on every hide; the palette's own focus-return code is gone

### Deprecated

- **simple_form**: use `<.form class="form">`; the module docs show the change. Removed in 0.6
- **filter_bar**: `SutraUI.FilterBar` and `filter_bar/1` are `@deprecated`: use a `<.form>` in a grid; the module docs show the change. Removed in 0.6
- **toast_container/1** (removed in 0.6) and the `variant` attribute of `toast/1` (use `kind`): see Changed

### Removed

- **css**: rules no component used: `.button-group`, `.field-label`, `.field-horizontal`, `.field-vertical`, `.fieldset-legend`, `.fieldset-description`, `.fieldset-fields`, `.fieldset-base`, `.activity-header`, `.activity-description` and `.dropdown-menu-group-title`
- **skeleton, carousel**: The CSS-length form of `width`, `height` and `gap` (`"200px"`, `"1rem"`, `"auto"`), deprecated in 0.4.1, is gone together with `SutraUI.Dimension`: it rendered an inline `style=`. Pass Tailwind classes (`w-48`, `h-72`, `gap-4`, or `w-[200px]`). No component renders a `style=` attribute any more, so `style-src 'self'` works everywhere
- **command_dialog**: the `.CommandDialog` hook (see Changed)

### Fixed

- **popover**: closed from inside (`hide_popover`), the focus goes back to its trigger
- **datetime_picker**: after a day is picked the focus goes to the hour, which is still to be given
- **theme_script**: a theme chosen in one tab shows in the others
- **input_otp**: an update of the page emptied the posted code while the digits still showed; a code the server takes away now leaves every slot, and the focus goes to the first
- **dialog, drawer**: opened by the server (`show`, `open`), the focus stayed on the page behind; it goes in, and back when it closes
- **tabs**: with URL tabs, the browser's Back changed the address and not the tab
- **tree_view**: closing a folder over the item one was on took the whole tree out of reach of Tab
- **carousel**: two quick presses on an arrow moved one slide
- **dropdown_menu, context_menu**: Tab left the menu open behind
- **live_select**: a search without a match said nothing (it says "No results found"); typing in a field that has a choice went on after its last letter instead of replacing it
- **date_picker, popover**: with little room above and below, the card was cut to a scrolling strip; it is shown whole
- **select**: the open field had a thick double ring
- **dropdown_menu, select**: the button kept a thick ring after a click closed the menu, as if it were still open. The ring is for the keyboard now
- **dropdown_menu**: a button class in `trigger_class` (`btn-icon-ghost`) is that button, without the menu's own border and size
- **drawer_trigger**: with words in it, it was squeezed into the size of an icon, and named "Toggle drawer" over its own words
- **checkbox, radio_group**: an empty box or ring can be seen on a dark page
- **date pickers**: rules, presets and `disabled` that change after the page has loaded are followed; Enter on the month arrows moves on by a month each time instead of choosing a day the second time
- **select**: choosing in a multiple select with `phx-change` lost the highlighted option, and with it the place of the arrow keys
- **command**: a patch while searching showed every item again; `command_dialog` opened with the last search still in it
- **tabs**: tabs inside a panel lost their choice when the outer ones changed
- **context_menu**: a click beside a link's text closed the menu without following it; a disabled item still ran its `phx-click`
- **range_slider**: a disabled slider still moved with the keyboard, tooltips kept their first value, and a decimal `step` was rounded to whole numbers in the browser. With `pips` the handles sat below the track
- **live_select**: typing over a choice erased the new text; disabled options could be picked; `disabled`, `placeholder` and the slots never followed a later render; after a reconnect tags showed their values
- **carousel**: `loop` did nothing in the browser; with more than one slide in view the wrong one was marked and Next was off; an arrow could scroll the page; a patch went back to the first dot
- **accordion**: without an `id` every update closed it
- **drawer**: a patch closed an open drawer
- **tab_nav**: Enter and Space did nothing in the phone dropdown
- **dropdown_menu**: a click beside a link's text closed the menu without following it
- **popover, dropdown_menu, context_menu, live_select**: Escape also closed the dialog around them
- **input**: `type="range"` without an `id` had none for its hook, and no label or error state. **radio_group**: without an `id` two groups shared radio ids
- **slider**: takes the width it is given; `step="0.1"` keeps its decimals. **textarea**: a first empty line was lost
- **item**: `as="button"` submitted the form around it. **breadcrumb**: every item without a link was the current page
- **input_otp**: a code filled in by a phone (from the SMS) or a password manager kept only its first digit; it is now spread over the slots. A digit typed over another replaces it
- **confirm_dialog**: a field in the dialog kept the text typed the last time it was open
- **stepper**: the line of a vertical stepper ran 4 px beside its markers
- **avatar_group**: faces covered each other's initials
- **hover_card, context_menu**: an open card or menu closed when the LiveView updated
- **tree_view**: a LiveView update folded the folders the person had opened
- **date pickers**: the focused part of the field (day, month, hour) has a clear focus ring, not only a tint
- **alert**: Mix tone text with the card foreground to keep info, success and warning readable against the card in the default light and dark themes.
- **theme_switcher**: Switches theme with CSS transitions paused, so table rows, buttons and inputs change with the rest of the page instead of fading in from the old theme's colours. It works under `style-src 'self'`
- **datetime_picker**: a repeated hour pending a choice showed the red error border and `aria-invalid`. It is a warning now (warning border, no `aria-invalid`) until the choice is made; only the skipped time is an error
- **select**: A required select that fails the browser's validation left focus on the hidden `<select>`. The trigger now takes focus, is marked `aria-invalid` and shows the browser's message under it (`role="alert"`, `aria-describedby`); the message clears when a value is chosen. The browser's own bubble cannot be kept: it closes as soon as focus leaves the `<select>`, so it is replaced rather than moved
- **dialog**: An open dialog closed itself when a parent re-render patched its class (see Changed)

- **avatar**: The image-failed fallback never ran for an avatar with `id` and `src`: the hook name was an expression, so LiveView logged "unknown hook found for .Avatar". It now names the hook in full
- **popover**: The trigger was rendered twice (closed and open copy), so an element with an `id` in it (an avatar) produced duplicate DOM ids. A trigger that does not read `open` now renders once; one that does (`:let={open}`) keeps both copies
- **confirm**: A `<form data-confirm>` also opened the browser's `window.confirm()` on a click inside it (phoenix_html asks for every ancestor of a click). Only the styled dialog shows now, and the submit happens once, on the verb
- **confirm_dialog**: `values` are sent with the event instead of as hidden inputs, so a key named `id` no longer makes LiveView warn about an input named `id`. They still arrive as strings
- **pagination**: The page list wraps inside its container (a wide range at 390 px widened the page)
- **use SutraUI**: `use SutraUI, except: [command_palette: 1]` leaves names out of the imports when they clash with your own functions

### Upgrading from 0.4

Breaking changes, in the order an app meets them:

1. **JavaScript**: merge the generated hooks into your LiveSocket (`import {hooks as sutraHooks} from "phoenix-colocated/sutra_ui"`, `hooks: {...sutraHooks}`) and let esbuild resolve the extracted modules (`sutra_ui/select`, `/toast`, `/confirm`, `/commands`, `/dates`, `/time`, `/forms`, `/sort`, `/markdown`, `/fit`) by adding your `deps` directory to esbuild's `NODE_PATH`. The hooks of `select`, `tooltip` and `hover_card` are now extracted, so without them a `select` shows no styled list and tooltips do not open; the `nonce` attribute of `select` is unused. See the JavaScript Hooks guide
2. **CSP**: `script-src 'self' 'nonce-…'; style-src 'self'; img-src 'self' data:`. `img-src` needs `data:` because the icons in Sutra's stylesheet are data-URI CSS images; `style-src` needs no `unsafe-inline` any more (see skeleton and carousel below)
3. **input**: `<.input type="select">` renders `SutraUI.Select` (a sibling `<label for>`, the `<select>` hidden once the hook runs). Pass `native` for the old browser-only control. A multiple select with nothing chosen posts nothing for its field (browser rule): default it in the handler
4. **select**: `select/1` takes `options` or `field` and renders a real `<select>`; slot-built selects (`select_option`) keep working with a hidden `<input>`, but their `<:trigger>` content is no longer overwritten by the chosen label. Replace them with `options` where the options are plain text
5. **Form spacing**: every `<.input>` type now has one rhythm (`fieldset mb-5 gap-1.5`, up from `mb-2`; the error adds no margin of its own). Forms gain about 12 px between fields: check dense forms
6. **command_dialog**: a div-based `SutraUI.Dialog`; the root is a `div role="dialog"`, the `.CommandDialog` hook is gone, and the CSS is `.dialog-panel.command-dialog`: styles for the native `dialog.command-dialog` must move
7. **toast**: put `<.toast_group flash={@flash} live />` in the layout once. `toast_container/1` is a deprecated wrapper (removed in 0.6); `toast/1` takes `kind` (`variant` is a deprecated alias); the `.toaster`, `.toast-container`, `.toast-success`, `.toast-destructive`, `.toast-show`, `.toast-hide` and `.toast-hidden` CSS is gone (style by `data-kind`/`data-state`); the inline `.ToastContainer` hook is replaced by the extracted `.ToastGroup`
8. **skeleton, carousel**: `width`, `height` and `gap` take classes only (see Removed)
9. **Pickers**: `SutraUI.Calendar` stays as the server-driven month grid and the pickers do not use it. Replace hand-made date `<input>`s with `date_picker` and friends. A datetime now posts an ISO 8601 string with an offset: read it with `SutraUI.Time.parse_datetime/3` (a form without JavaScript posts the wall time `2027-03-15T09:00`, which it also reads). Configure a time zone database (`tz`) for zones
10. **tabs**: `default_value` is no longer required when `value` is given; a call must not mix `patch` and `navigate` tabs
11. **filter_bar, simple_form, toast_container**: each still works and warns when you compile; their docs show what to write instead. Removed in 0.6
12. **Name clashes**: `use SutraUI` now imports `command_palette/1`, `async/1`, `rows_for/1`, `sortable/1`, `form_guard/1`, `chat_log/1`, `chat_message/1`, `chat_divider/1`, `chat_composer/1`, `date_picker/1`, `date_range_picker/1`, `time_picker/1`, `datetime_picker/1`, `segmented/1`, `filter_tabs/1`, `visit/2`, `toast_group/1`, `confirm_dialog/1`, `confirm_host/1`, `open_confirm/1`, `close_confirm/1`, `avatar_group/1`, `relative_time/1`, `local_time/1`, `show_palette/1` and `hide_palette/1`. If your app defines its own function of that name (or any other Sutra name), write `use SutraUI, except: [command_palette: 1]` (a list of `name: arity`, applied to every imported module) or import the modules you need one by one
13. **CSP details** (see the Content-Security-Policy section of the JavaScript Hooks guide): `nonce` is needed on `command_dialog` and goes on the `live_component` call of `SutraUI.LiveSelect`; LiveViews get the nonce through the session (first render) and connect params (after live navigation), with the plug and `on_mount` code in the guide; a strict `style-src 'self'` also rules out external fonts and stylesheets and inline `style=` in your own markup
14. **confirm_dialog `values`**: sent with the event, not as hidden inputs (no more "input named id" warning); a field of your own in the dialog must not be named `id`
15. **Phone sizes**: controls are 40 px high below 640 px (see Changed); drop your own overrides for that, and check dense toolbars
16. **button**: `href` goes through Phoenix's `<.link>`, which raises for a scheme that can run or carry code, such as `data:` or `javascript:`. When you mean it, pass a tuple: `href={{:data, "text/csv,..."}}`

New in 0.5 with nothing to migrate, but named so that code written against drafts matches: `badge` takes `appearance` (not `style`), `relative_time` takes `length` (`:long` or `:short`).

## [0.4.1] - 2026-10-28

Tagged on GitHub only; on Hex these changes ship in 0.5.0.

### Added

- **theme_switcher**: `theme_script/1` renders the pre-paint theme script for the root layout, with an optional `nonce`
- **csp**: Every component that renders a runtime hook script accepts a `nonce` attribute, so apps can use a nonce-based `script-src` instead of `'unsafe-inline'`
- **csp**: No component renders a `style=` attribute any more (except the deprecated CSS-length form of skeleton and carousel `width`/`height`/`gap`), so `style-src 'self'` works when those take classes. Run-time percentages (progress, slider, range slider, upload progress) render `data-pct` / `data-pct-start` / `data-pct-width` (integers 0-100) that the stylesheet maps to custom properties
- **dropdown_menu**: `chevron` attribute (default `true`); `chevron={false}` omits the chevron for icon-only triggers, and an `sr-only` label beside an icon hides it in CSS
- **avatar**: With an `id`, the image-failed fallback runs from a nonce-able hook instead of an inline `onerror` handler

### Changed

- **flash**: The message renders in a `div` (was a `<p>`), so block content is valid; it keeps normal text flow, and icons such as the reconnect spinner sit inline on the text line
- **flash**: Only the close button dismisses; clicking elsewhere on the message (selecting text, following a link) no longer does
- **skeleton, carousel**: `width`, `height` and `gap` take Tailwind classes (`w-48`, `h-72`, `gap-4`). A CSS length (digits plus a unit, or `auto`, e.g. `200px`) still renders as an inline style as before, but that form is **deprecated and goes away in 0.5**; apps that want `style-src 'self'` should pass classes
- **accordion**: Closed panels use the `hidden` class instead of an inline `display: none`
- **popover**: The trigger swaps its closed and open content by `aria-expanded` in CSS instead of toggling inline styles
- **slider, range_slider, progress, file_upload**: Positions and widths come from `data-pct` instead of inline styles (rounded to whole percents until the hook refines them)

### Fixed

- **popover, dropdown_menu**: A closed popover or menu takes no room (`display: none`, with `allow-discrete` and `@starting-style` keeping the animation); closed ones no longer widened phone pages near the right edge
- **dialog**: A dialog taller than the screen scrolls inside the screen; the focus wrap now fills the dialog and the panel keeps its natural width up to its max width
- **button**: Declares `popovertarget`, `popovertargetaction`, `formaction`, `formenctype`, `formmethod`, `formnovalidate`, `formtarget`, `command` and `commandfor` as global attributes, so they pass without compile warnings

## [0.4.0] - 2026-07-04

### Added

- **components**: Added separator, marquee, stepper wizard, hover card, calendar, input OTP, timeline, file upload, context menu, tree view, response, and activity primitives
- **ai**: Added streamed response rendering with text and Markdown reveal modes, plus slot-owned activity rows for user-facing agent progress
- **tests**: Added regression coverage for installer injection, form error visibility, slider styling, and global LiveView button attrs

### Changed

- **docs**: Updated installation, demo copy, component counts, and release-facing examples for `0.4.0`
- **installer**: Preserves web module indentation when inserting `use SutraUI` into `html_helpers`
- **tab_nav**: Uses routed navigation semantics with `aria-current` instead of ARIA tab panel semantics
- **tab_nav**: Owns the former Nav Pills responsive dropdown behavior; it collapses on small screens by default and supports `collapse="never"`

### Removed

- **nav_pills**: Removed the separate `SutraUI.NavPills` component for the major release. Use `SutraUI.TabNav` for routed pill/tab navigation.

### Fixed

- **slider**: Styled standalone sliders through the emitted `.slider` class so they use Sutra UI theme colors instead of browser accent defaults
- **slider**: Normalizes invalid nonpositive `step` values to avoid render-time crashes
- **textarea**: Removed content-based field sizing so the documented `rows` attribute controls the initial height
- **input**: Documented and covered `Phoenix.Component.used_input?/1` behavior so field errors stay hidden until the field is used
- **docs**: Removed stale migration and app-specific scratch markdown that no longer reflected this library

## [0.3.0] - 2026-03-06

### Added

- **drawer**: New `SutraUI.Drawer` component API with `drawer/1`, `drawer_trigger/1`, `drawer_group/1`, `drawer_item/1`, `drawer_submenu/1`, and `drawer_separator/1`
- **input**: New `description` attribute with automatic `aria-describedby` linking across input types
- **install**: New `mix sutra_ui.install` task for CSS setup and `use SutraUI` insertion in `html_helpers`

### Changed

- **docs**: Updated installation flow, cheatsheets, and guides to reflect runtime hooks, unified input patterns, and current APIs
- **live_select**: Updated form integration to structured field payloads (single uses `[value]`, tags use `[id][]`) while preserving backward-compatible decoding
- **component naming**: Sidebar terminology updated to Drawer across library docs, tests, and references

### Breaking Changes

- **sidebar -> drawer**: `SutraUI.Sidebar` and all `sidebar_*` functions were renamed to `SutraUI.Drawer` and `drawer_*`
- **field removed**: `SutraUI.Field` was removed; use unified `SutraUI.Input` with `label`, `description`, and `errors` instead

### Fixed

- **install task**: Corrected `html_helpers` injection matching to avoid inserting `use SutraUI` into `verified_routes`
- **demo/docs parity**: Resolved stale examples for `tab_nav`, form snippets, and LiveSelect event/update patterns

## [0.2.0] - 2026-01-06

### Added

- **input**: Support for `type="switch"` - renders checkbox with `role="switch"` and proper styling
- **input**: Support for `type="range"` - delegates to Slider component with visual fill
- **tab_nav**: Full ARIA tablist pattern with `role="tablist"`, `role="tab"`, `aria-selected`
- **tab_nav**: Keyboard navigation (ArrowLeft/Right, Home, End) with roving tabindex
- **tooltip**: `aria-describedby` linking between trigger and tooltip content
- **tooltip**: `role="tooltip"` on tooltip content element
- **tooltip**: Escape key dismisses tooltip
- **carousel**: `aria-live="polite"` region announces slide changes to screen readers
- **breadcrumb**: Visible focus styles with `focus-visible:ring`

### Changed

- **dialog**: Converted from native `<dialog>` element to div-based overlay for screen sharing compatibility (Zoom, Meet, etc.)
- **dialog**: Now uses `show` attribute for server-controlled visibility (recommended pattern)
- **dialog**: Uses `focus_wrap` from Phoenix.Component for focus management
- **input**: Delegates `type="checkbox"` to `SutraUI.Checkbox`
- **input**: Delegates `type="textarea"` to `SutraUI.Textarea`
- **input**: Delegates `type="switch"` to `SutraUI.Switch`
- **input**: Delegates `type="range"` to `SutraUI.Slider`
- **tooltip**: Changed from CSS `::before` pseudo-element to real `<span role="tooltip">` element

### Breaking Changes

- **dialog**: API changed - use `show={@show_dialog}` and `on_cancel="event"` pattern instead of JS-only control
- **tab_nav**: Now requires `id` attribute (needed for keyboard navigation hook)
- **tooltip**: CSS selector changed from `[data-tooltip]` to `.tooltip-trigger .tooltip-content`

### Fixed

- **dialog**: Now visible during screen sharing (native `<dialog>` top-layer was invisible in Zoom/Meet)
- **tab_nav**: Now properly accessible with screen readers (was missing tablist semantics)
- **tooltip**: Screen readers now announce tooltip content via `aria-describedby`
- **carousel**: Screen readers now announce slide changes
- **breadcrumb**: Keyboard users can now see focus indicator on links

## [0.1.0]

### Added

- Initial release with 43 components
- **Foundation**: button, badge, spinner, kbd
- **Form Controls**: input, textarea, checkbox, switch, radio_group, select, slider, range_slider, live_select, field, simple_form, input_group, filter_bar, label
- **Layout**: card, header, table, item, sidebar
- **Feedback**: alert, progress, skeleton, empty, loading_state, toast, flash
- **Overlay**: dialog, popover, tooltip, dropdown_menu, command
- **Navigation**: tabs, accordion, breadcrumb, pagination, tab_nav
- **Display**: avatar, carousel, theme_switcher
- CSS variables for theme customization (compatible with shadcn/ui themes)
- Dark mode support
- Colocated JavaScript hooks
- Full accessibility (ARIA) support
- Tailwind CSS v4 compatibility
- Zero external icon dependencies - components use inline SVGs
- `usage_rules.md` for AI assistant guidance
