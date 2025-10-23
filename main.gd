extends Node2D

# === GAME LOGIC ===
var ore: float = 0.0
var alloys: float = 0.0
var ore_per_click: float = 1.0
var ore_per_second: float = 0.0
var upgrade_cost: float = 10.0
var last_time: int = 0

# === UI NODES ===
@onready var ore_label = $CanvasLayer/Control/OreLabel
@onready var mine_button = $CanvasLayer/Control/MineButton
@onready var upgrade_button = $CanvasLayer/Control/UpgradeButton
@onready var upgrade_cost_label = $CanvasLayer/Control/UpgradeCostLabel
@onready var craft_button = $CanvasLayer/Control/CraftButton
@onready var alloy_label = $CanvasLayer/Control/AlloyLabel
@onready var ad_button = $CanvasLayer/Control/AdButton

const SAVE_FILE = "user://starforge_save.json"

func _ready():
	# Connect buttons
	mine_button.pressed.connect(_on_mine)
	upgrade_button.pressed.connect(_on_upgrade)
	craft_button.pressed.connect(_on_craft)
	ad_button.pressed.connect(_on_ad)
	
	# Connect timer
	$AutoMineTimer.timeout.connect(_on_auto_mine_timeout)
	
	# Load game + offline earnings
	_load_game()
	_handle_offline_earnings()
	
	# Start auto-mining
	$AutoMineTimer.start()
	
	# Debug: Confirm startup
	print("MVP Started! Save file path: ", ProjectSettings.globalize_path(SAVE_FILE))

func _process(_delta):
	# Update UI every frame
	ore_label.text = "Ore: " + str(int(ore))
	upgrade_cost_label.text = "Upgrade Cost: " + str(int(upgrade_cost))
	alloy_label.text = "Alloys: " + str(int(alloys))

func _on_mine():
	ore += ore_per_click
	print("Mined: ", ore_per_click, " ore. Total: ", int(ore))
	# Alert for mining
	_show_alert("+" + str(int(ore_per_click)) + " Ore", mine_button.position + Vector2(220, 0), Color(0, 0.75, 1, 1))  # Bright Blue
	_save_game()

func _on_upgrade():
	if ore >= upgrade_cost:
		ore -= upgrade_cost
		ore_per_second += 1.0
		ore_per_click += 0.5
		upgrade_cost = int(upgrade_cost * 1.5)
		print("Upgraded! OPS: ", ore_per_second)
		_save_game()
	else:
		print("Not enough ore!")

func _on_craft():
	if ore >= 5:
		ore -= 5
		alloys += 1
		alloy_label.text = "Alloys: " + str(int(alloys))
		# Alert for crafting
		_show_alert("+1 Alloy", craft_button.position + Vector2(220, 0), Color(1, 0.84, 0, 1))  # Golden Yellow
		_save_game()
	else:
		_show_alert("Need 5 Ore!", craft_button.position + Vector2(220, 0), Color(1, 0, 0, 1))  # Red

func _on_ad():
	ore += 100
	print("Ad reward: +100 ore")
	# Alert for ad
	_show_alert("+100 Ore (Ad)", ad_button.position + Vector2(220, 0), Color(1, 0.5, 0, 1))  # Bright Orange
	_save_game()

func _on_auto_mine_timeout():
	if ore_per_second > 0:
		ore += ore_per_second
		print("Auto-mined: ", ore_per_second)
		# Alert for auto-mining
		_show_alert("+" + str(int(ore_per_second)) + " Ore (Auto)", mine_button.position + Vector2(220, 20), Color(0.7, 0.5, 1, 1))  # Light Purple
		_save_game()

func _handle_offline_earnings():
	var now = int(Time.get_unix_time_from_system())
	if last_time > 0:
		var time_away = min(now - last_time, 86400)
		var offline_ore = time_away * ore_per_second * 0.5
		if offline_ore > 0:
			ore += offline_ore
			print("Offline earnings: ", int(offline_ore), " ore")
			# Alert for offline earnings
			_show_alert("+" + str(int(offline_ore)) + " Ore (Offline)", Vector2(50, 350), Color(0.2, 0.8, 0.2, 1))  # Soft Green
	last_time = now
	_save_game()

func _show_alert(text: String, position: Vector2, color: Color):
	var alert_label = Label.new()
	alert_label.text = text
	alert_label.position = position
	alert_label.modulate = color
	alert_label.add_theme_font_size_override("font_size", 24)  # Bigger font
	alert_label.add_theme_font_override("font", load("res://fonts/default_font.tres"))  # Default bold (if available)
	$CanvasLayer/Control.add_child(alert_label)
	var tween = create_tween()
	tween.tween_property(alert_label, "position:y", position.y - 50, 1.5)  # Float up, 1.5s
	tween.parallel().tween_property(alert_label, "modulate:a", 0.0, 1.5)  # Fade out
	tween.tween_callback(alert_label.queue_free)

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_game()
		print("Game closed, saved!")
		get_tree().quit()

func _save_game():
	var data = {
		"ore": ore,
		"alloys": alloys,
		"ore_per_click": ore_per_click,
		"ore_per_second": ore_per_second,
		"upgrade_cost": upgrade_cost,
		"last_time": last_time
	}
	var file = FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		file.close()
		print("Saved successfully to: ", ProjectSettings.globalize_path(SAVE_FILE))
	else:
		var err = FileAccess.get_open_error()
		print("Save failed! Error: ", err, " Path: ", ProjectSettings.globalize_path(SAVE_FILE))

func _load_game():
	if FileAccess.file_exists(SAVE_FILE):
		var file = FileAccess.open(SAVE_FILE, FileAccess.READ)
		if file:
			var text = file.get_as_text()
			file.close()
			var json = JSON.new()
			var error = json.parse(text)
			if error == OK:
				var data = json.get_data()
				ore = data.get("ore", 0.0)
				alloys = data.get("alloys", 0.0)
				ore_per_click = data.get("ore_per_click", 1.0)
				ore_per_second = data.get("ore_per_second", 0.0)
				upgrade_cost = data.get("upgrade_cost", 10.0)
				last_time = data.get("last_time", 0)
				print("Loaded successfully: Ore = ", ore, " Alloys = ", alloys)
			else:
				print("JSON parse error: ", json.get_error_message(), " at line ", json.get_error_line())
		else:
			print("Load failed! File open error: ", FileAccess.get_open_error())
	else:
		print("No save file found at: ", ProjectSettings.globalize_path(SAVE_FILE))
