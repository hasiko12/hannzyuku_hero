extends TestSuite


func init_suite() -> void:
	tests = [
		"test_spring_months",
		"test_summer_months",
		"test_autumn_months",
		"test_winter_months",
		"test_season_changed_signal_emitted",
		"test_no_signal_within_same_season",
		"test_season_name",
		"test_season_description",
		"test_palette_has_required_keys",
		"test_palette_per_season",
	]


# ============================================================
# Month → Season mapping
# ============================================================

func test_spring_months() -> void:
	var sm := preload("res://scripts/systems/season_manager.gd")
	assert(sm.get_season_for_month(1) == sm.Season.SPRING, "Month 1 should be SPRING")
	assert(sm.get_season_for_month(2) == sm.Season.SPRING, "Month 2 should be SPRING")
	assert(sm.get_season_for_month(3) == sm.Season.SPRING, "Month 3 should be SPRING")
	print("  PASS: spring months")


func test_summer_months() -> void:
	var sm := preload("res://scripts/systems/season_manager.gd")
	assert(sm.get_season_for_month(4) == sm.Season.SUMMER, "Month 4 should be SUMMER")
	assert(sm.get_season_for_month(5) == sm.Season.SUMMER, "Month 5 should be SUMMER")
	assert(sm.get_season_for_month(6) == sm.Season.SUMMER, "Month 6 should be SUMMER")
	print("  PASS: summer months")


func test_autumn_months() -> void:
	var sm := preload("res://scripts/systems/season_manager.gd")
	assert(sm.get_season_for_month(7) == sm.Season.AUTUMN, "Month 7 should be AUTUMN")
	assert(sm.get_season_for_month(8) == sm.Season.AUTUMN, "Month 8 should be AUTUMN")
	assert(sm.get_season_for_month(9) == sm.Season.AUTUMN, "Month 9 should be AUTUMN")
	print("  PASS: autumn months")


func test_winter_months() -> void:
	var sm := preload("res://scripts/systems/season_manager.gd")
	assert(sm.get_season_for_month(10) == sm.Season.WINTER, "Month 10 should be WINTER")
	assert(sm.get_season_for_month(11) == sm.Season.WINTER, "Month 11 should be WINTER")
	assert(sm.get_season_for_month(12) == sm.Season.WINTER, "Month 12 should be WINTER")
	print("  PASS: winter months")


# ============================================================
# Signal behavior
# ============================================================

func test_season_changed_signal_emitted() -> void:
	# Simulate month 3 ending (Spring → Summer transition)
	var manager := _create_manager()
	manager.current_season = manager.Season.SPRING

	var signal_received := [false]
	var received_new := [-1]
	var received_old := [-1]
	manager.season_changed.connect(func(new_s: int, old_s: int) -> void:
		signal_received[0] = true
		received_new[0] = new_s
		received_old[0] = old_s
	)

	# Month 3 ends → next month is 4 (SUMMER)
	manager._on_month_ended(3)

	assert(signal_received[0], "season_changed should fire on season boundary")
	assert(received_new[0] == manager.Season.SUMMER, "New season should be SUMMER")
	assert(received_old[0] == manager.Season.SPRING, "Old season should be SPRING")
	print("  PASS: season_changed signal emitted")

	manager.free()


func test_no_signal_within_same_season() -> void:
	# Simulate month 1 ending (Spring month 1 → Spring month 2)
	var manager := _create_manager()
	manager.current_season = manager.Season.SPRING

	var signal_received := [false]
	manager.season_changed.connect(func(_new_s: int, _old_s: int) -> void:
		signal_received[0] = true
	)

	# Month 1 ends → next month is 2 (still SPRING)
	manager._on_month_ended(1)

	assert(not signal_received[0], "season_changed should NOT fire within same season")
	print("  PASS: no signal within same season")

	manager.free()


# ============================================================
# Accessors
# ============================================================

func test_season_name() -> void:
	var manager := _create_manager()
	manager.current_season = manager.Season.SPRING
	assert(manager.get_season_name() == "春", "Spring name should be 春")
	manager.current_season = manager.Season.SUMMER
	assert(manager.get_season_name() == "夏", "Summer name should be 夏")
	manager.current_season = manager.Season.AUTUMN
	assert(manager.get_season_name() == "秋", "Autumn name should be 秋")
	manager.current_season = manager.Season.WINTER
	assert(manager.get_season_name() == "冬", "Winter name should be 冬")
	print("  PASS: season names")
	manager.free()


func test_season_description() -> void:
	var manager := _create_manager()
	manager.current_season = manager.Season.SPRING
	assert(manager.get_season_description() != "", "Description should not be empty")
	print("  PASS: season description")
	manager.free()


# ============================================================
# Color palettes
# ============================================================

var _required_palette_keys := [
	"bg", "grass_light", "grass_dark", "mountain", "peak",
	"snow_cap", "river", "river_bank",
]


func test_palette_has_required_keys() -> void:
	var manager := _create_manager()
	var palette: Dictionary = manager.get_palette()
	for key in _required_palette_keys:
		assert(palette.has(key), "Palette should have key: " + key)
	print("  PASS: palette has required keys")
	manager.free()


func test_palette_per_season() -> void:
	var manager := _create_manager()
	var seasons := [
		manager.Season.SPRING,
		manager.Season.SUMMER,
		manager.Season.AUTUMN,
		manager.Season.WINTER,
	]
	for season in seasons:
		var palette: Dictionary = manager.get_palette_for_season(season)
		for key in _required_palette_keys:
			assert(palette.has(key), "Season %d palette missing key: %s" % [season, key])
			assert(palette[key] is Color, "Palette value should be Color for key: " + key)
	print("  PASS: palette per season")
	manager.free()


# ============================================================
# Helper
# ============================================================

func _create_manager() -> Node:
	var script := preload("res://scripts/systems/season_manager.gd")
	var node := Node.new()
	node.set_script(script)
	# Don't add to tree — avoid _ready() connecting to GameCalendar
	return node
