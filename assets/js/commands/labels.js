// The English words the command palette draws, by their SutraUI.Labels keys.

import { labels } from "../shared/labels.js";

export const ENGLISH = {
  command_placeholder: "Type a command or search...",
  command_empty: "No results found.",
  command_palette: "Command palette",
  commands: "Commands",
  palette_trail: "Where you are",
  palette_open: "Open the command palette",
  keyboard_shortcuts: "Keyboard shortcuts",
  recent: "Recent",
  more: "More",
  destructive: "(destructive)",
  cancel: "Cancel",
  confirm_key: "confirm",
  back_key: "go back",
  type_then_enter: "Type, then press Enter",
  type_value_enter: "Type a value and press Enter",
  type_value: "Type a value first",
  searching: "Searching…",
  results_none: "No results",
  results_one: "1 result",
  results: "%{count} results",
  unavailable: "Not available",
  command_failed: "That did not work",
  search_failed: "Search failed",
  command_gone: "That is no longer available",
  not_allowed: "You are not allowed to do that",
  pick_choice: "Pick one of the choices",
  pick_result: "Pick one of the results",
  text_too_long: "Use at most %{count} characters",
};

/** The words for a widget element: the app's own from `data-labels`, English otherwise. */
export const words = (json) => labels(ENGLISH, json);

/** English only: the default where no words are passed. */
export const english = words();
