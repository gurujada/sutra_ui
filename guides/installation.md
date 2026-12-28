# Installation

This guide walks you through setting up Sutra UI in your Phoenix application.

## Prerequisites

Sutra UI requires:

| Dependency | Minimum Version | Notes |
|------------|-----------------|-------|
| Elixir | 1.20+ | Matches the package constraint |
| Phoenix | **1.8+** | Required for colocated hooks |
| Phoenix LiveView | **1.2+** | Current supported LiveView line |
| Tailwind CSS | **v4** | CSS-first configuration |

> #### Why Phoenix 1.8+? {: .info}
>
> Sutra UI uses [colocated hooks](colocated-hooks.md) - a Phoenix 1.8+ feature that allows JavaScript hooks to live alongside their components. Runtime hooks need no app-side hook file; extracted hooks are merged into LiveSocket.

## Step 1: Add Dependencies

Add `sutra_ui` to your dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:sutra_ui, "~> 0.5.0"}
  ]
end
```

Then fetch dependencies:

```bash
mix deps.get
```

## Step 2: Run the Installer

```bash
mix sutra_ui.install
```

This will:

1. Add `@source` and `@import` lines to your `assets/css/app.css`
2. Add `use SutraUI` to the `html_helpers` function in your web module
3. Merge the hooks into the LiveSocket in `assets/js/app.js` (Step 4)

It changes nothing else, and prints what is left for you: Steps 3, 3b and 4b.

> #### Manual CSS setup {: .tip}
>
> If the installer can't find your `app.css` or you prefer to do it manually, add these lines to `assets/css/app.css`:
>
> ```css
> @import "tailwindcss";
>
> /* Add Sutra UI source paths for Tailwind to scan */
> @source "../../deps/sutra_ui/lib";
>
> /* Import Sutra UI component styles */
> @import "../../deps/sutra_ui/priv/static/sutra_ui.css";
>
> /* Your app's custom styles below... */
> ```

## Step 3: Delete core_components.ex

Sutra UI replaces Phoenix's generated `button`, `input`, `header`, `flash` and `table` (as
`data_table`). It has no `icon` and no `list`.

Phoenix's own `layouts.ex` uses `<.icon>`, so give that helper a module of its own first:

```elixir
# lib/my_app_web/components/icon.ex
defmodule MyAppWeb.Icon do
  use Phoenix.Component

  attr :name, :string, required: true
  attr :class, :any, default: "size-4"

  def icon(%{name: "hero-" <> _} = assigns) do
    ~H"""
    <span class={[@name, @class]} />
    """
  end
end
```

If your app translates form errors, also copy `translate_error/1` to a module of your own (Step 4c).

> #### Icons Are App-Owned {: .info}
>
> Sutra components include internal SVGs only where the component owns the icon.
> For application UI, use your app's existing icon helper or inline accessible
> SVG. Do not use `SutraUI.Icon`; it is not a Sutra API.

**Delete the generated file:**

```bash
rm lib/my_app_web/components/core_components.ex
```

Then change the imports in your `lib/my_app_web.ex`:

```elixir
defmodule MyAppWeb do
  # ...

  defp html_helpers do
    quote do
      # Remove: import MyAppWeb.CoreComponents
      use SutraUI  # already added by the installer
      import MyAppWeb.Icon

      # ... other imports
    end
  end
end
```

> #### Why delete core_components? {: .info}
>
> Both define `button/1`, `input/1` and others, and two imports of one name do not compile.
>
> `mix phx.gen.live` writes Phoenix's components. In what it generates, change `<.table>` to
> `<.data_table>` and write the `<.list>` yourself. It also creates `core_components.ex` again when
> the file is missing: delete it again.

## Step 3b: Remove daisyUI

A new Phoenix 1.8 app comes with daisyUI, which uses the same class names (`btn`, `card`,
`badge`) and wins over Sutra UI's. In `assets/css/app.css` delete:

- the `@plugin "../vendor/daisyui" { ... }` block
- both `@plugin "../vendor/daisyui-theme" { ... }` blocks
- the line `@custom-variant dark (&:where([data-theme=dark], [data-theme=dark] *));`. Sutra UI
  brings its own, for the `dark` class

In `root.html.heex` replace Phoenix's theme `<script>` with
`<SutraUI.ThemeSwitcher.theme_script />`, and use `<.theme_switcher id="theme" />` in place of
`<Layouts.theme_toggle />`.

The page that Phoenix generates at `/` and its layout are drawn with daisyUI and use these helpers.
Replace them with your own.

## Step 4: Colocated Hooks

Most hooks come with their component. The hooks of `dialog`, `select`, the date pickers, `tooltip`, `hover_card`, `toast_group`, `confirm_host`, `form_guard`, `rows_for`, `sortable`, `command_palette`, `relative_time`, `local_time` and `response` are extracted: they do nothing until
your `app.js` has them. `mix sutra_ui.install` adds them. By hand, add to the options you have:

```js
import {hooks as sutraUiHooks} from "phoenix-colocated/sutra_ui"

const liveSocket = new LiveSocket("/live", Socket, {
  params: {_csrf_token: csrfToken},
  hooks: {...sutraUiHooks, ...colocatedHooks}
})
```

All of them but `dialog` import a Sutra UI module (`sutra_ui/select`, `sutra_ui/toast` and so
on), so your esbuild must find `deps` through `NODE_PATH`, the way it finds
`phoenix` and `phoenix_live_view`. A Phoenix app already has this:

```elixir
# config/config.exs
env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
```

`relative_time` and `local_time` also need a time zone database for any zone but "Etc/UTC":
add `{:tz, "~> 0.28"}` and `config :elixir, :time_zone_database, Tz.TimeZoneDatabase`.

> #### Deployment Note {: .warning}
>
> Extracted hooks are written when your code compiles, so compile before esbuild runs:
>
> ```elixir
> # mix.exs
> "assets.deploy": [
>   "compile",  # Must come first
>   "esbuild my_app --minify",
>   "tailwind my_app --minify",
>   "phx.digest"
> ]
> ```

## Step 4b: Toasts, confirmations and forms in the layout

Render one toast stack and one confirm host in the layout your LiveViews use (for example
`Layouts.app`), in place of `<.flash_group>`. Then delete `flash_group/1` from `layouts.ex`: it is
made of the components you removed.

```heex
<.toast_group flash={@flash} live />
<.confirm_host />
<.form_guard />
```

`live` lets the server send toasts (`SutraUI.Toast.send/3`); omit it in a layout rendered by
controllers, where the group shows the flash only. With the host in place every
`data-confirm` opens a styled dialog instead of the browser's `confirm()` box, and a refused
save goes to its first error. The hooks are
the extracted ones from Step 4; to catch clicks before the LiveView connects, also call
`installConfirm()` from `sutra_ui/confirm` in `app.js`.

## Step 4c: Other languages (optional)

The words the components write themselves are English. `SutraUI.Labels` lists them; change them
once, as fixed words or through Gettext:

```elixir
# config/config.exs
config :sutra_ui, labels: %{close: "Cerrar", previous_month: "Mes anterior"}
# or, translated in each request's locale
config :sutra_ui, labels: {MyAppWeb.SutraLabels, :label}
```

Errors of a changeset are translated by your app's own function:

```elixir
config :sutra_ui, error_translator: {MyAppWeb.Errors, :translate_error}
```

That is the `translate_error/1` Phoenix generates in `core_components.ex`: copy it to
`MyAppWeb.Errors` before you delete the file.

## Step 5: Verify Installation

Create a simple test to verify everything works:

```heex
<.button>Hello Sutra UI!</.button>

<.button variant="destructive">
  <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="size-4" aria-hidden="true"><path d="M3 6h18"/><path d="M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6"/><path d="M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2"/><line x1="10" x2="10" y1="11" y2="17"/><line x1="14" x2="14" y1="11" y2="17"/></svg>
  Delete
</.button>

<.button variant="outline" size="sm">Small Outline</.button>
```

If you see styled buttons, you're ready to go!

## Troubleshooting

### Components render but have no styles

**Cause:** `sutra_ui.css` is not imported, or Tailwind does not scan the sources.

**Fix:** Both lines belong in your `app.css`:

```css
@source "../../deps/sutra_ui/lib";
@import "../../deps/sutra_ui/priv/static/sutra_ui.css";
```

Then restart your Phoenix server and asset watcher.

### Buttons and cards look wrong, or half styled

**Cause:** daisyUI is still in `app.css` (see Step 3b).

### "undefined function" errors for components

**Cause:** Components not imported.

**Fix:** Add `use SutraUI` to your `html_helpers` or import specific components.

### Conflicts with core_components

**Cause:** Both `core_components.ex` and Sutra UI define components like `button/1`, `input/1`, etc.

**Fix:** Delete `lib/my_app_web/components/core_components.ex` and remove its import from your web module (see Step 3).

### Selects, dialogs, toasts or date pickers do nothing

**Cause:** The extracted hooks are not in your LiveSocket, or esbuild cannot find them. The
browser's console says `unknown hook`.

**Fix:** See Step 4. Running `mix sutra_ui.install` again adds what is missing.

### CSS variables not applying

**Cause:** Sutra UI styles not imported or loaded after your overrides.

**Fix:** Ensure the import order is correct:

```css
@import "tailwindcss";
@source "../../deps/sutra_ui/lib";
@import "../../deps/sutra_ui/priv/static/sutra_ui.css";

/* Your overrides AFTER sutra_ui.css */
:root {
  --primary: oklch(0.65 0.20 145);
}
```

### Dark mode not working

**Cause:** No `dark` class on the `<html>` element, or Phoenix's own `@custom-variant dark` is
still in `app.css` (see Step 3b).

**Fix:** Add the theme switcher and render `<SutraUI.ThemeSwitcher.theme_script />`
in the root layout's `<head>`, or manually toggle the class:

```heex
<.theme_switcher id="theme-toggle" />
```

Or control it manually:

```javascript
document.documentElement.classList.toggle('dark')
```

## Next Steps

- [Live Demo](https://sutraui.gurujada.com) - Browse components and examples
- [Theming Guide](theming.md) - Customize colors and styles
- [Components Cheatsheet](components.cheatmd) - Quick reference for all components
- [JavaScript Hooks](colocated-hooks.md) - Understanding colocated hooks
