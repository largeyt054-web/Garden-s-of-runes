extends RefCounted

const LABELS := {
	"apple": "Apple", "log": "Log", "sap": "Tree Sap",
	"base_seeds": "Base Seeds", "grass_essence": "Grass Essence",
	"minnow": "Silver Minnow", "perch": "Pond Perch", "carp": "Golden Carp",
}
const COLORS := {
	"apple": Color("#bf5b49"), "log": Color("#9b6747"), "sap": Color("#d9913f"),
	"base_seeds": Color("#bb9961"), "grass_essence": Color("#689659"),
	"minnow": Color("#769491"), "perch": Color("#65907b"), "carp": Color("#ce964d"),
}
const ICONS := {
	"apple": ["...+....", "..++....", ".#####+.", "###h###.", "###h###.", ".#####..", "..###..."],
	"log": ["...####.", "..#####h", ".#####hh", "#####h+h", "####hh+h", "###h+h..", ".hhh...."],
	"sap": ["...h....", "..hh....", "..###...", ".##h##..", ".##h##..", ".#####..", "..###..."],
	"base_seeds": ["..h.....", ".hh..h..", ".#..hh..", ".......h", ".+...hh#", "++....#.", ".#......"],
	"grass_essence": ["...h....", "..hhh...", ".h###h..", "h##h##h.", ".h###h..", "..hhh...", "...h...."],
	"minnow": ["....+...", "..###..+", ".#h###++", ".#####++", "..###..+", "....+..."],
	"perch": ["...++...", "..#+#..+", ".#h###++", ".##+##++", "..#+#..+", "...++..."],
	"carp": ["..+++...", "..####.+", ".#h#h#++", ".##h##++", "..###..+", "...+...."],
}
const FISH := ["minnow", "perch", "carp"]

static func clean_counts(raw: Variant) -> Dictionary:
	var counts := {}
	if raw is Dictionary:
		for key in LABELS:
			var count: Variant = raw.get(key, 0)
			if count is int and count > 0:
				counts[key] = count
	return counts

static func draw_icon(canvas: Control, key: String) -> void:
	var color: Color = COLORS[key]
	var rows: Array = ICONS[key]
	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			var pixel := row[x]
			if pixel == ".":
				continue
			var tint := color.lightened(0.35) if pixel == "h" else color.darkened(0.27) if pixel == "+" else color
			canvas.draw_rect(Rect2(x * 2, y * 2, 2, 2), tint)
