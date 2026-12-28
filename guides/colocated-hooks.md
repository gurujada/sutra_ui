# JavaScript Hooks

Sutra UI uses **colocated hooks**, a Phoenix 1.8+ feature that allows JavaScript hooks to be defined alongside their components. Most hooks use the runtime form. The others are extracted, and need the generated `phoenix-colocated/sutra_ui` hooks merged into your LiveSocket: see the table below.

## What Are Colocated Hooks?

Colocated hooks are JavaScript hooks defined directly within component files using a special `<script>` tag. Sutra UI uses the runtime form by default:

```elixir
def my_component(assigns) do
  ~H"""
  <div id={@id} phx-hook=".MyHook">
    Content here
  </div>

  <script :type={Phoenix.LiveView.ColocatedHook} name=".MyHook" runtime>
    {
      mounted() {
        this.el.dataset.ready = "true"
      }
    }
  </script>
  """
end
```

> #### Phoenix 1.8+ Required {: .warning}
>
> Runtime colocated hooks require Phoenix 1.8 or later. They are rendered by the component and do not need to be imported in `assets/js/app.js`.

## How Sutra UI Uses Colocated Hooks

Several Sutra UI components use colocated hooks for interactivity:

| Component | Hook | Mode | Purpose |
|-----------|------|------|---------|
| `dialog` | `.Dialog` | Extracted | Show/hide modal (div-based for screen share compatibility) |
| `response` | `SutraUI.Response.Response` | Extracted | Smooth text reveal; formulas and copy buttons in Markdown (imports `sutra_ui/markdown`) |
| `avatar` | `SutraUI.Avatar.Avatar` | Runtime | Fallback when the image fails, with an `id` |
| `calendar` | `SutraUI.Calendar.Calendar` | Runtime | Arrow keys between days, with an `id` and a `select_event` |
| `carousel` | `.Carousel` | Runtime | Scroll snap, navigation |
| `command` | `.Command` | Runtime | Command menu: filtering and keys |
| `command_palette` | `.CommandPalette` | Extracted | Command palette, the app's Cmd+K (imports `sutra_ui/commands`) |
| `context_menu` | `.ContextMenu` | Runtime | Right-click menu behavior |
| `drawer` | `.Drawer` | Runtime | Drawer open/close state |
| `dropdown_menu` | `.DropdownMenu` | Runtime | Menu positioning, keyboard nav |
| `file_upload` | `SutraUI.FileUpload.FileUpload` | Runtime | Drag/drop state when an upload is provided |
| `hover_card` | `.HoverCard` | Extracted | Delayed hover/focus preview (imports `sutra_ui/fit`) |
| `input_otp` | `.InputOTP` | Runtime | Paste distribution and keyboard movement |
| `live_select` | `.LiveSelect` | Runtime | Async search, tags |
| `popover` | `.Popover` | Runtime | Popover dismissal and positioning |
| `range_slider` | `.RangeSlider` | Runtime | Dual-handle slider |
| `date_picker`, `date_range_picker`, `time_picker`, `datetime_picker` | `.DatePicker` | Extracted | Segmented field, calendar popover or sheet, zones (imports `sutra_ui/dates`, which bundles `fit` and `time`) |
| `select` | `.Select` | Extracted | Styled list over the real `<select>` (imports `sutra_ui/select`, which bundles `fit`) |
| `slider` | `.Slider` | Runtime | Range input behavior |
| `tab_nav` | `.TabNav` | Runtime | Routed navigation keyboard focus and mobile dropdown |
| `tabs` | `.Tabs` | Runtime | Keyboard navigation |
| `relative_time` | `.RelativeTime` | Extracted | Shared page timer for relative words (imports `sutra_ui/time`) |
| `local_time` | `.LocalTime` | Extracted | Viewer-zone hint (imports `sutra_ui/time`) |
| `toast_group` | `.ToastGroup` | Extracted | Toast timers, exit animation, connection notice (imports `sutra_ui/toast`) |
| `form_guard` | `.FormGuard` | Extracted | First error after a refused save, unsaved forms (imports `sutra_ui/forms`) |
| `rows_for` | `.RowsFor` | Extracted | Drag, arrow keys and focus of form rows (imports `sutra_ui/sort`) |
| `sortable` | `.Sortable` | Extracted | Drag and arrow keys of a list, and its order while the server answers (imports `sutra_ui/sort`) |
| `chat_log` | `.Chat` | Runtime | Follows the newest message |
| `chat_composer` | `.ChatComposer` | Runtime | Enter to send, grows, empties |
| `confirm_host` | `.ConfirmHost` | Extracted | Catches `data-confirm` before LiveView and phoenix_html (imports `sutra_ui/confirm`) |
| `theme_switcher` | `.ThemeSwitcher` | Runtime | Theme toggle event dispatch |
| `tooltip` | `.Tooltip` | Extracted | Tooltip visibility and positioning (imports `sutra_ui/fit`) |
| `tree_view` | `SutraUI.TreeView.TreeView` | Runtime | Keyboard navigation when `id` is set |

The extracted ones do nothing until the generated `phoenix-colocated/sutra_ui` hooks are in your
LiveSocket. `mix sutra_ui.install` adds them.

## Library Modules (`sutra_ui/<widget>`)

Small behaviour (open/close, focus, keys, up to a few hundred lines) stays in the colocated
hook. A widget with real logic gets one source module in the library's `assets/js/<widget>/`,
with its own tests, and a thin hook that imports it. Every extracted hook but `dialog` uses one:
`commands`, `confirm`, `dates`, `fit`, `forms`, `markdown`, `select`, `sort`, `time` and `toast`.

A runtime hook is an inline `<script>` and cannot import, so a hook that uses a module is an
**extracted** hook: your app's esbuild bundles it, and resolves `sutra_ui/time` through `deps`
in `NODE_PATH`, the way it resolves `phoenix` and `phoenix_live_view` (the root `package.json`
exports it). No npm, no extra config:

```elixir
# the component
<script :type={Phoenix.LiveView.ColocatedHook} name=".RelativeTime">
  import {RelativeTime} from "sutra_ui/time"
  export default RelativeTime
</script>
```

```javascript
// app.js, as for dialog
import {hooks as sutraHooks} from "phoenix-colocated/sutra_ui"
const liveSocket = new LiveSocket("/live", Socket, {hooks: {...sutraHooks}, ...})
```

### Adding a module (maintainers)

1. Create `assets/js/<widget>/index.js`: plain ES modules with JSDoc types, no dependencies
   (locale, zone and number formatting come from the browser's `Intl`). Put tests beside the
   source as `*.test.js` and run them with `node --test assets/js/`.
2. Export the hook objects (`mounted`, `updated`, `destroyed`) from `index.js`.
3. Add `"./<widget>": "./priv/static/<widget>.js"` to the `exports` of the root `package.json`.
4. Run `mix assets.build` (the `esbuild` Hex package, dev only; it needs no npm). It bundles
   each `assets/js/*/index.js` to `priv/static/<widget>.js` with a first line holding the
   source hash. Commit the built file: it ships on Hex.
5. In the component, add the thin extracted hook shown above.

`test/sutra_ui/assets_test.exs` fails when a built file is older than its source (the hash in
its first line no longer matches `assets/js/<widget>/`, tests excluded), when `package.json`
does not export the widget, or when its version differs from `mix.exs`.

## Content-Security-Policy

Runtime hooks render an inline `<script>` that registers the hook, so a strict
`script-src` blocks them unless the script carries a nonce. Every Sutra UI component that
renders a runtime hook accepts a `nonce` attribute and puts it on that script:

```heex
<.dropdown_menu id="actions" nonce={@csp_nonce}><:trigger>Actions</:trigger>...</.dropdown_menu>
<.popover id="info" nonce={@csp_nonce}><:trigger>Info</:trigger>...</.popover>
```

Generate a nonce per request in a plug, put it in `conn.assigns`, send the same value in the
`Content-Security-Policy` header, and render the theme script with it in the root layout:

```heex
<head>
  <SutraUI.ThemeSwitcher.theme_script nonce={@csp_nonce} />
</head>
```

With that, an app can use:

```
script-src 'self' 'nonce-<nonce>'; style-src 'self'; img-src 'self' data:
```

Neither `script-src` nor `style-src` needs `'unsafe-inline'`. `img-src` needs `data:` because the icons Sutra's stylesheet draws (select chevrons, checkmarks and the like) are data-URI CSS images. What Sutra UI renders that a CSP sees:

| Output | Where | Policy needed |
|--------|-------|---------------|
| Runtime hook `<script>` | every component with a runtime hook (`nonce` attribute) | `script-src` nonce |
| Pre-paint theme script | `theme_script/1` (`nonce` attribute) | `script-src` nonce |

No component renders a `style=` attribute. Run-time numbers (progress, slider and range slider
positions, upload progress) are rendered as `data-pct` attributes (an integer 0-100) that the
stylesheet maps to a `--pct` custom property; hooks that move things while you drag set styles
through the DOM (`el.style.left = ...`), which a CSP allows. Collapsed accordion panels use the
`hidden` class, and the popover trigger shows its open or closed content by `aria-expanded`.
`skeleton` (`width`, `height`) and `carousel` (`width`, `height`, `gap`) take Tailwind classes only; the CSS-length form (`"200px"`) was removed in 0.5. Extracted hooks are bundled into your JavaScript and need
no nonce.

### Where the nonce goes

- Components with a runtime hook take `nonce={@csp_nonce}` themselves: `dropdown_menu`, `popover`, `chat_log`, `chat_composer`, `avatar` (with an `id`), `command`, `command_dialog`, `tree_view`, `input` with `type="range"` and so on.
- `SutraUI.LiveSelect` is a LiveComponent: pass it on the `live_component` call, `<.live_component module={SutraUI.LiveSelect} id="tags" nonce={@csp_nonce} ... />`.
- Extracted hooks (`dialog`, `select`, `confirm_host`, `form_guard`, `rows_for`, `sortable`, `tooltip`, `toast_group`, `response`, `command_palette`, `hover_card`, `relative_time`, `local_time`, the pickers) are bundled into your JavaScript and need no nonce.

### Getting the nonce to LiveViews

A plug sees the request, but a LiveView's own mount (and live navigation) does not. Store the
nonce in the session in the plug, read it in an `on_mount` on first render, and read it from the
connect params after a live navigation (the socket reconnects with new params):

```elixir
# plug, in the :browser pipeline
def put_csp(conn, _opts) do
  nonce = 16 |> :crypto.strong_rand_bytes() |> Base.url_encode64(padding: false)

  conn
  |> Plug.Conn.assign(:csp_nonce, nonce)
  |> Plug.Conn.put_session(:csp_nonce, nonce)
  |> Plug.Conn.put_resp_header(
    "content-security-policy",
    "script-src 'self' 'nonce-#{nonce}'; style-src 'self'; img-src 'self' data:"
  )
end

# on_mount, in the live_session
def on_mount(:csp_nonce, _params, session, socket) do
  nonce =
    if Phoenix.LiveView.connected?(socket) do
      # connect params carry the nonce of the page the socket was opened from
      Phoenix.LiveView.get_connect_params(socket)["csp_nonce"] || session["csp_nonce"]
    else
      session["csp_nonce"]
    end

  {:cont, Phoenix.Component.assign(socket, :csp_nonce, nonce)}
end
```

```js
// app.js: send the page's nonce with every (re)connect
const nonce = document.querySelector("meta[name='csp-nonce']")?.content
new LiveSocket("/live", Socket, {params: () => ({_csrf_token: token, csp_nonce: nonce})})
```

Render `<meta name="csp-nonce" content={@csp_nonce}>` in the root layout. The nonce is only
needed on the markup the server renders for a script it inserts; it is not a secret from the page.

### A strict `style-src 'self'` binds your markup too

Sutra UI renders no `style=` attribute, but the policy applies to your own templates: no
inline `style=`, no `<style>` blocks, no external stylesheet or font host (self-host the fonts),
and `img-src` must list every image host you load from.

### Dialog values named `id`

`confirm_dialog` sends its `values` with the event, not as hidden inputs, so a key named `id`
does not trigger LiveView's warning about an input named `id`. Your own form fields inside a
dialog must still avoid that name.

## The Hook Name Convention

Most Sutra UI colocated hook scripts use short dot names (e.g., `.Tabs`).
When `phx-hook` lives in the same component that renders the script, reference
that short name:

```heex
<!-- The phx-hook value matches the script name -->
<div id="my-dialog" phx-hook=".Dialog" class="dialog">...</div>
```

Phoenix also generates a fully qualified hook name such as
`SutraUI.TreeView.TreeView`. Sutra uses that form when the rendered
`phx-hook` must point at a hook from another generated scope or from a
conditional assignment.

## Custom Events

Public Sutra UI browser events use the `sutra-ui:` namespace.

```javascript
document.dispatchEvent(new CustomEvent('sutra-ui:drawer', {
  detail: { id: 'main-drawer', action: 'open' }
}))
```

### Listening to Events

Listen for Sutra UI events in your JavaScript:

```javascript
document.addEventListener('sutra-ui:drawer', (e) => {
  // Update local UI or analytics from e.detail.
})
```

LiveSelect search is a LiveView event (not a `sutra-ui:*` browser event):

```elixir
def handle_event("live_select_change", %{"text" => text, "id" => id}, socket) do
  options = MyApp.search_options(text)
  send_update(SutraUI.LiveSelect, id: id, options: options)
  {:noreply, socket}
end
```

### Event Reference

| Event | Component | Detail |
|-------|-----------|--------|
| `sutra-ui:drawer` | Drawer | `{ id }` toggles; `{ id, action }` opens/closes when `action` is `"open"` or `"close"` |
| `sutra-ui:set-theme` | ThemeSwitcher | `{ theme }` |
| `sutra-ui:range-slide` | RangeSlider | `{ min, max }` |
| `sutra-ui:range-change` | RangeSlider | `{ min, max }` |
| `sutra-ui:ask` | `confirm_host` | `{ prompt, yes }`, dispatched on `window`: asks, and calls `yes` |
| `sutra-ui:saved` | `form_guard` | Dispatch it on a `data-unsaved` form that you saved without a submit |

## Using JS Commands with Hooks

Sutra UI provides helper functions that work with colocated hooks:

```heex
<%!-- Show a dialog --%>
<.button phx-click={SutraUI.Dialog.show_dialog("my-dialog")}>Open</.button>

<%!-- Hide a dialog --%>
<.button phx-click={SutraUI.Dialog.hide_dialog("my-dialog")}>Close</.button>
```

These helpers dispatch events that the hooks listen for:

```elixir
def show_dialog(js \\ %JS{}, id) do
  JS.dispatch(js, "phx:show-dialog", to: "##{id}")
end
```

## Extending Hooks

You can extend Sutra UI hooks in your application by creating your own colocated hooks that build on the component behavior.

### Example: Custom Dialog with Analytics

```elixir
defmodule MyAppWeb.Components.TrackedDialog do
  use Phoenix.Component
  alias Phoenix.LiveView.ColocatedHook

  import SutraUI.Dialog, only: [dialog: 1]

  attr :id, :string, required: true
  attr :show, :boolean, default: false
  attr :on_cancel, :any, default: nil
  slot :inner_block, required: true
  slot :title
  slot :description
  slot :footer

  def tracked_dialog(assigns) do
    ~H"""
    <div id={"#{@id}-tracker"} phx-hook=".TrackedDialog" data-dialog-id={@id}>
      <.dialog id={@id} show={@show} on_cancel={@on_cancel}>
        <:title :if={@title != []}>{render_slot(@title)}</:title>
        <:description :if={@description != []}>{render_slot(@description)}</:description>
        {render_slot(@inner_block)}
        <:footer :if={@footer != []}>{render_slot(@footer)}</:footer>
      </.dialog>
    </div>

    <script :type={ColocatedHook} name=".TrackedDialog" runtime>
      {
        mounted() {
          const dialogId = this.el.dataset.dialogId
          const dialog = document.getElementById(dialogId)

          dialog.addEventListener('phx:show-dialog', () => {
            // Track dialog open
            analytics.track('dialog_opened', { id: dialogId })
          })
        }
      }
    </script>
    """
  end
end
```

The event comes from `show_dialog/2`. A dialog opened with `show` sends none: track that in your
LiveView.

## Build Considerations

### Compilation Order

Extracted hooks are written when your code compiles, so run `mix compile` before esbuild:

```elixir
# mix.exs - custom release alias
defp aliases do
  [
    "assets.deploy": [
      "compile",  # Compile first
      "tailwind my_app --minify",
      "esbuild my_app --minify",
      "phx.digest"
    ]
  ]
end
```

### Development Mode

In development, runtime hooks are compiled and reloaded when you change component files.

### Production Builds

Runtime hooks are rendered by their components. Extracted hooks are bundled by
Phoenix and must be merged into your LiveSocket as shown in the installation
guide.

## Troubleshooting

### Hook not mounting

**Symptoms:** Component renders but interactions don't work.

**Causes:**
1. Missing `phx-hook` attribute
2. Wrong hook name (`.HookName` for local colocated hooks, or the generated fully qualified name for extracted/cross-scope hooks)
3. Phoenix version < 1.8

**Fix:**
```heex
<!-- Ensure hook is specified -->
<div id="my-id" phx-hook=".HookName">...</div>
```

A `phx-hook` given as an expression (`phx-hook={@src && ".Avatar"}`) is not rewritten to the
module-prefixed name, and LiveView logs "unknown hook". Use a literal `phx-hook=".Name"`, or the full name
(`SutraUI.Avatar.Avatar`) when the value is computed.

### "Hook not found" errors

**Symptoms:** Console error about missing hook.

**Cause:** Component not compiled, runtime hook script not rendered, or hook name mismatch.

**Fix:**
```bash
mix compile --force
```

### Events not firing

**Symptoms:** `phx-click` with JS commands doesn't trigger hook.

**Cause:** Event name mismatch between JS command and hook listener.

**Fix:** Verify the event names match:
```elixir
# JS command dispatches:
JS.dispatch("phx:show-dialog", to: "#dialog")

# Hook listens for:
this.el.addEventListener("phx:show-dialog", ...)
```

## Extracted Hooks

For special cases, Phoenix also supports extracted colocated hooks without the
`runtime` attribute:

```heex
<script :type={Phoenix.LiveView.ColocatedHook} name=".ExtractedHook">
  export default {
    mounted() {
      // Bundled into app JavaScript by Phoenix
    }
  }
</script>
```

Use extracted hooks only when bundler processing is required. Sutra UI's default
is runtime hooks.

## Next Steps

- [Live Demo](https://sutraui.gurujada.com) - Browse interactive component examples
- [Components Cheatsheet](components.cheatmd) - All components with examples
- [Accessibility Guide](accessibility.md) - Keyboard navigation patterns
- [Installation Guide](installation.md) - Setup instructions
