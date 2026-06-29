extends Node

## Manages seasons based on the current month. Provides season-aware color palettes
## for terrain rendering and emits signals on season transitions.

enum Season { SPRING, SUMMER, AUTUMN, WINTER }

signal season_changed(new_season: Season, old_season: Season)

var current_season: Season = Season.SPRING

# Season color palettes for terrain rendering
# Each palette contains colors keyed by terrain element
const SEASON_PALETTES := {
	Season.SPRING: {
		"bg": Color(0.20, 0.35, 0.18),
		"grass_light": Color(0.24, 0.42, 0.20),
		"grass_dark": Color(0.18, 0.30, 0.15),
		"mountain": Color(0.45, 0.40, 0.32, 0.6),
		"peak": Color(0.55, 0.50, 0.42, 0.7),
		"snow_cap": Color(0.92, 0.90, 0.95, 0.5),
		"river": Color(0.25, 0.50, 0.90, 0.7),
		"river_bank": Color(0.35, 0.55, 0.35, 0.5),
		"cherry": Color(0.95, 0.75, 0.80, 0.3),
	},
	Season.SUMMER: {
		"bg": Color(0.15, 0.38, 0.12),
		"grass_light": Color(0.18, 0.45, 0.14),
		"grass_dark": Color(0.12, 0.32, 0.10),
		"mountain": Color(0.40, 0.38, 0.28, 0.6),
		"peak": Color(0.50, 0.48, 0.38, 0.7),
		"snow_cap": Color(0.0, 0.0, 0.0, 0.0),
		"river": Color(0.15, 0.40, 0.85, 0.8),
		"river_bank": Color(0.25, 0.50, 0.30, 0.5),
		"cherry": Color(0.0, 0.0, 0.0, 0.0),
	},
	Season.AUTUMN: {
		"bg": Color(0.30, 0.25, 0.12),
		"grass_light": Color(0.40, 0.30, 0.14),
		"grass_dark": Color(0.28, 0.22, 0.10),
		"mountain": Color(0.50, 0.38, 0.22, 0.6),
		"peak": Color(0.60, 0.48, 0.30, 0.7),
		"snow_cap": Color(0.90, 0.85, 0.80, 0.4),
		"river": Color(0.25, 0.40, 0.70, 0.7),
		"river_bank": Color(0.40, 0.45, 0.28, 0.5),
		"cherry": Color(0.0, 0.0, 0.0, 0.0),
	},
	Season.WINTER: {
		"bg": Color(0.35, 0.38, 0.42),
		"grass_light": Color(0.45, 0.48, 0.52),
		"grass_dark": Color(0.30, 0.33, 0.38),
		"mountain": Color(0.55, 0.55, 0.58, 0.6),
		"peak": Color(0.70, 0.70, 0.75, 0.7),
		"snow_cap": Color(0.95, 0.95, 1.0, 0.8),
		"river": Color(0.35, 0.50, 0.70, 0.6),
		"river_bank": Color(0.50, 0.52, 0.55, 0.5),
		"cherry": Color(0.0, 0.0, 0.0, 0.0),
	},
}

const SEASON_NAMES := {
	Season.SPRING: "春",
	Season.SUMMER: "夏",
	Season.AUTUMN: "秋",
	Season.WINTER: "冬",
}

const SEASON_DESCRIPTIONS := {
	Season.SPRING: "花咲く春の季節",
	Season.SUMMER: "灼熱の夏の季節",
	Season.AUTUMN: "紅葉の秋の季節",
	Season.WINTER: "雪降る冬の季節",
}


func _ready() -> void:
	current_season = get_season_for_month(GameCalendar.current_month)
	if GameCalendar:
		GameCalendar.month_ended.connect(_on_month_ended)


func _on_month_ended(month: int) -> void:
	# month is the ended month; the next month is (month % 12) + 1
	var next_month := (month % 12) + 1
	var new_season := get_season_for_month(next_month)
	if new_season != current_season:
		var old_season := current_season
		current_season = new_season
		season_changed.emit(new_season, old_season)


static func get_season_for_month(month: int) -> Season:
	match month:
		1, 2, 3:
			return Season.SPRING
		4, 5, 6:
			return Season.SUMMER
		7, 8, 9:
			return Season.AUTUMN
		10, 11, 12:
			return Season.WINTER
		_:
			return Season.SPRING


func get_season_name() -> String:
	return SEASON_NAMES[current_season]


func get_season_description() -> String:
	return SEASON_DESCRIPTIONS[current_season]


func get_palette() -> Dictionary:
	return SEASON_PALETTES[current_season]


func get_palette_for_season(season: Season) -> Dictionary:
	return SEASON_PALETTES[season]
