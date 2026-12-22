// The words a widget draws itself. The English is in the widget's labels.js (the same words as
// SutraUI.Labels, checked by test/sutra_ui/labels_test.exs); the page's `data-labels` carries
// only the ones the app changed.

/**
 * @param {Record<string, string>} defaults
 * @param {string | undefined} [json] the element's `data-labels`
 * @returns {(key: string, values?: Record<string, any>) => string}
 */
export function labels(defaults, json) {
  let own = {};
  try {
    own = JSON.parse(json || "{}") ?? {};
  } catch {
    // Not JSON: keep the English.
  }
  return (key, values = {}) =>
    String(own[key] ?? defaults[key] ?? key).replace(/%\{(\w+)\}/g, (mark, name) => (name in values ? String(values[name]) : mark));
}
