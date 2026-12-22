# The source hash of a widget: the files in assets/js/<widget>/ and assets/js/shared/ except
# the tests, in name order. `mix assets.build` writes it into the built file's first line and
# test/sutra_ui/assets_test.exs compares it, so a build that is older than its source fails.
fn widget ->
  [widget, "shared"]
  |> Enum.flat_map(&Path.wildcard(Path.join(["assets", "js", &1, "**", "*.js"])))
  |> Enum.reject(&String.ends_with?(&1, ".test.js"))
  |> Enum.sort()
  |> Enum.map(&[&1, 0, File.read!(&1), 0])
  |> then(&:crypto.hash(:sha256, &1))
  |> Base.encode16(case: :lower)
  |> binary_part(0, 16)
end
