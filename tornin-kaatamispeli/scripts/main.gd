extends Node3D

const PROJECTILE_SCENE = preload("res://scenes/projectile.tscn")

@onready var camera: Camera3D = $Camera3D
@onready var ui: Control = $ui
@onready var win_label: Label = $ui/winlabel
@onready var restart_button: Button = $ui/restartbutton
@onready var score_label: Label = $ui/scorelabel
@onready var ammo_label: Label = $ui/ammolabel

var total_blocks: int = 0
var score: int = 0
var max_ammo: int = 5
var current_ammo: int = 5
var game_over: bool = false

var block_initial_y: Dictionary = {}
var fallen_blocks: Array = []

func _ready() -> void:
	var blocks = get_tree().get_nodes_in_group("tower_block")
	var scorable_count: int = 0

	for block in blocks:
		block_initial_y[block] = block.global_position.y
		if not block.is_in_group("block_gray"):
			scorable_count += 1

	total_blocks = scorable_count
	current_ammo = max_ammo

	score_label.visible = true
	ammo_label.visible = true
	win_label.visible = false
	restart_button.visible = false

	restart_button.pressed.connect(_on_restart_pressed)
	update_ui_display()

func _process(_delta: float) -> void:
	if game_over:
		return
	check_win_and_score()

func get_block_points(block: Node) -> int:
	if block.is_in_group("block_gold"):
		return 50
	if block.is_in_group("block_red"):
		return -5
	if block.is_in_group("block_gray"):
		return 0
	return 10

func check_win_and_score() -> void:
	var blocks = get_tree().get_nodes_in_group("tower_block")

	for block in blocks:
		if block.is_in_group("block_gray"):
			continue
		if fallen_blocks.has(block):
			continue
		if not block_initial_y.has(block):
			continue

		var start_y: float = block_initial_y[block]
		if start_y - block.global_position.y > 2.0:
			fallen_blocks.append(block)
			score += get_block_points(block)
			update_ui_display()

	if total_blocks > 0 and fallen_blocks.size() >= total_blocks * 0.8:
		trigger_end_game("Voitit pelin!")

func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if current_ammo > 0:
			shoot()

	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		restart_game()

func shoot() -> void:
	current_ammo -= 1
	update_ui_display()

	var projectile = PROJECTILE_SCENE.instantiate() as RigidBody3D
	get_tree().current_scene.add_child(projectile)

	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_direction = camera.project_ray_normal(mouse_pos)

	projectile.global_position = ray_origin + ray_direction * 1.5
	projectile.apply_central_impulse(ray_direction * 45.0)

	if current_ammo == 0:
		get_tree().create_timer(2.0).timeout.connect(check_game_over_conditions)

func check_game_over_conditions() -> void:
	if not game_over:
		trigger_end_game("Ammukset loppuivat! Peli ohi.")

func update_ui_display() -> void:
	score_label.text = "Pisteet: " + str(score)
	ammo_label.text = "Ammukset: " + str(current_ammo) + " / " + str(max_ammo)

func trigger_end_game(message: String) -> void:
	game_over = true
	win_label.text = message
	win_label.visible = true
	restart_button.visible = true

func _on_restart_pressed() -> void:
	restart_game()

func restart_game() -> void:
	get_tree().reload_current_scene()
