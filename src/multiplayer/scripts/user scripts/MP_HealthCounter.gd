class_name MP_HealthCounter extends Node

@export var properties : MP_UserInstanceProperties
@export var cam : MP_CameraManager
var intermed : MP_InteractionIntermed

@export var ui_main_parent : Node3D
@export var ui_divider1 : Node3D
@export var ui_divider2 : Node3D
@export var animator_dividers : AnimationPlayer
@export var animator_selector : AnimationPlayer
@export var ui_led_parent: Node3D
@export var ui_charge_array : Array[Node3D]
@export var ui_charge_array_temp : Array[Node3D]
@export var ui_charge_array_side_left : Array[Node3D]
@export var ui_charge_array_side_right : Array[Node3D]
@export var charge_to_blink_vertical : Node3D
@export var charge_to_blink_horizontal : Node3D
@export var charge_blink_delay : float

@export var ui_round_indicator_base : Node3D
@export var ui_round_indicator_selector : Node3D
@export var pos_array_rounds : Array[Node3D]

@export var ui_parent_winner : Node3D
@export var animator_winner : AnimationPlayer

@export var speaker_horizontal_line_bootup : AudioStreamPlayer2D
@export var speaker_round_indicator_wave : AudioStreamPlayer2D
@export var speaker_round_indicator_hum : AudioStreamPlayer2D
@export var speaker_shutdown : AudioStreamPlayer2D
@export var speaker_health_bootup : AudioStreamPlayer3D
@export var speaker_reduce_health : AudioStreamPlayer3D
@export var speaker_space : AudioStreamPlayer2D
@export var speaker_increase_health : AudioStreamPlayer3D

var xray_bolt_mat : StandardMaterial3D = null
var floating_hp_root : Node3D = null
var floating_hp_sprites : Array[Sprite3D] = []
var _last_xray_active : bool = false
var _last_floating_hp : int = -1
var _last_hovered : bool = false

var _pit_display_lifted : bool = false

func _ready():
	intermed = properties.intermediary
	LiftFlatHealthDisplayForExpandedTable()
	ClearDisplay()
	SetupAimHealthHighlight()

func LiftFlatHealthDisplayForExpandedTable():
	if _pit_display_lifted or GlobalVariables.active_table_slot_count <= 4:
		return
	_pit_display_lifted = true
	var lift_y := 0.43
	if ui_led_parent != null && ui_led_parent.get_parent() is Node3D:
		(ui_led_parent.get_parent() as Node3D).position.y += lift_y
	if ui_round_indicator_base != null && ui_round_indicator_base.get_parent() is Node3D:
		(ui_round_indicator_base.get_parent() as Node3D).position.y += lift_y
	if ui_parent_winner != null:
		ui_parent_winner.position.y += lift_y

func SetupAimHealthHighlight():
	var charge_tex : Texture2D = load("res://multiplayer/textures/mp_health counter charge1.png")
	xray_bolt_mat = StandardMaterial3D.new()
	xray_bolt_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	xray_bolt_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	xray_bolt_mat.no_depth_test = true
	xray_bolt_mat.render_priority = 14
	xray_bolt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	xray_bolt_mat.albedo_color = Color(0.38, 0.80, 0.48, 0.92)
	if charge_tex != null:
		xray_bolt_mat.albedo_texture = charge_tex

	if properties != null && properties.instance_root != null:
		floating_hp_root = Node3D.new()
		floating_hp_root.name = "mp12_aim_hp_highlight"
		floating_hp_root.position = Vector3(12.85, 4.95, 0.0)
		floating_hp_root.visible = false
		properties.instance_root.add_child.call_deferred(floating_hp_root)
		for idx in range(6):
			var sp := Sprite3D.new()
			sp.texture = charge_tex
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.no_depth_test = true
			sp.shaded = false
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			sp.render_priority = 16
			sp.pixel_size = 0.0046
			sp.visible = false
			floating_hp_root.add_child(sp)
			floating_hp_sprites.append(sp)

func _process(_delta):
	UpdateAimHealthHighlight()

func UpdateAimHealthHighlight():
	if intermed == null:
		intermed = properties.intermediary
	if intermed == null or properties == null or properties.is_active:
		if _last_xray_active:
			ApplyMonitorXRayState(false, false)
		return

	var viewer = intermed.intermed_properties
	var hp = clampi(properties.health_current, 0, 6)
	var should_highlight = (
		hp > 0
		&& viewer != null
		&& viewer.is_holding_shotgun
		&& !viewer.is_shooting
	)
	var is_hovered = false
	if should_highlight && properties.hover_pan != null && intermed.intermed_activeParent != null:
		is_hovered = (intermed.intermed_activeParent == properties.hover_pan.mesh_instance)

	if should_highlight != _last_xray_active or (should_highlight && (hp != _last_floating_hp or is_hovered != _last_hovered)):
		ApplyMonitorXRayState(should_highlight, is_hovered)
		RefreshFloatingBolts(should_highlight, hp, is_hovered)
		_last_xray_active = should_highlight
		_last_floating_hp = hp
		_last_hovered = is_hovered

func ApplyMonitorXRayState(enable_xray : bool, is_hovered : bool):
	if xray_bolt_mat != null:
		if properties.health_current == 1:
			xray_bolt_mat.albedo_color = Color(0.85, 0.36, 0.28, 0.95) if !is_hovered else Color(0.95, 0.58, 0.36, 0.98)
		else:
			xray_bolt_mat.albedo_color = Color(0.58, 0.90, 0.66, 0.98) if is_hovered else Color(0.38, 0.80, 0.48, 0.92)
	for arr in [ui_charge_array_temp, ui_charge_array]:
		for node in arr:
			if node is MeshInstance3D:
				(node as MeshInstance3D).material_override = xray_bolt_mat if enable_xray else null
	if !enable_xray && floating_hp_root != null:
		floating_hp_root.visible = false

func RefreshFloatingBolts(enable_xray : bool, hp : int, is_hovered : bool):
	if floating_hp_root == null:
		return
	floating_hp_root.visible = enable_xray && (hp > 0)
	if !floating_hp_root.visible:
		return
	var spacing := 0.56 if !is_hovered else 0.64
	var start_z := -0.5 * float(hp - 1) * spacing
	var tint := Color(0.50, 1.0, 0.62, 0.94)
	if hp == 1:
		tint = Color(1.0, 0.42, 0.34, 0.98)
	if is_hovered:
		tint = tint.lightened(0.35)
	var sc := Vector3.ONE * (1.24 if is_hovered else 1.0)
	for i in range(floating_hp_sprites.size()):
		var sp = floating_hp_sprites[i]
		sp.visible = (i < hp)
		if i < hp:
			# Place along local Z so around the table circle the charges spread horizontally left-to-right!
			sp.position = Vector3(0.0, 0.0, start_z + float(i) * spacing)
			sp.modulate = tint
			sp.scale = sc

func BootupDisplay_ShowCurrentRound():
	cam.BeginLerp("health counter")
	await get_tree().create_timer(.4, false).timeout
	var current_round = intermed.game_state.MAIN_active_round_index
	if current_round <= 2:
		ui_round_indicator_selector.transform.origin = pos_array_rounds[current_round].transform.origin
	ClearDisplay()
	await get_tree().create_timer(.2, false).timeout
	if properties.is_active: speaker_round_indicator_hum.play()
	ui_round_indicator_base.visible = true
	await get_tree().create_timer(.6, false).timeout
	if properties.is_active: 
		animator_selector.play("loop")
		if intermed.game_state.MAIN_active_round_index != 0:
			intermed.music_manager.LoadTrack(intermed.game_state.MAIN_active_round_index, false, true)
	ui_round_indicator_selector.visible = true
	await get_tree().create_timer(1.4, false).timeout
	if properties.is_active: speaker_round_indicator_hum.stop()
	ClearDisplay()
	if properties.is_active: speaker_space.play()
	await get_tree().create_timer(.3, false).timeout

func BootupDisplay_Health():
	cam.BeginLerp("health counter")
	await get_tree().create_timer(.4, false).timeout
	if properties.is_active: speaker_space.stop()
	if properties.is_active: speaker_horizontal_line_bootup.play()
	ui_led_parent.visible = true
	ui_divider1.visible = true; ui_divider2.visible = true
	animator_dividers.play("show")
	await get_tree().create_timer(.5, false).timeout
	if properties.is_active: speaker_horizontal_line_bootup.stop()
	var starting_health = intermed.game_state.MAIN_active_round_dict.starting_health
	properties.health_current = starting_health
	prev_health = properties.health_current
	properties.health_on_round_start = starting_health
	CancelBlink()
	for i in range(mini(starting_health, ui_charge_array.size())):
		ui_charge_array[i].visible = true
		ui_charge_array_temp[i].visible = true
	if properties.is_active: speaker_health_bootup.play()
	await get_tree().create_timer(.1, false).timeout
	intermed.game_state.turn_order.StartIndicator(intermed.game_state.MAIN_active_turn_order)
	await get_tree().create_timer(.5, false).timeout

var blinking_last_charge = false
func BlinkLastCharge():
	while blinking_last_charge:
		if blinking_last_charge:
			charge_to_blink_horizontal.visible = true
			charge_to_blink_vertical.visible = true
		await get_tree().create_timer(charge_blink_delay, false).timeout
		if blinking_last_charge:
			charge_to_blink_horizontal.visible = false
			charge_to_blink_vertical.visible = false
		await get_tree().create_timer(charge_blink_delay, false).timeout

func StartBlink():
	if blinking_last_charge:
		return
	blinking_last_charge = true
	BlinkLastCharge()

func CancelBlink():
	blinking_last_charge = false
	charge_to_blink_horizontal.visible = true
	charge_to_blink_vertical.visible = true

var prev_health = 0
var healing_health = false
func UpdateDisplay():
	var health = clampi(properties.health_current, 0, ui_charge_array.size())
	
	if prev_health != null && health < prev_health && !properties.is_active:
		speaker_reduce_health.play()
	
	if healing_health:
		speaker_increase_health.play()
		healing_health = false
	
	if health == 1:
		StartBlink()
	else:
		CancelBlink()
	
	prev_health = health
	if health == 0: 
		clearing_turn_order = false
		ClearDisplay()
		clearing_turn_order = true
		return
	
	ui_led_parent.visible = true
	ui_divider1.visible = true
	ui_divider2.visible = true
	for i in ui_charge_array: i.visible = false
	for i in ui_charge_array_temp: i.visible = false
	for i in range(health):
		ui_charge_array[i].visible = true
		ui_charge_array_temp[i].visible = true
	print("updated health display with value: ", health)

var clearing_turn_order = true
var fs = false
func ClearDisplay():
	if !ui_round_indicator_base.visible && properties.is_active:
		if fs: 
			speaker_shutdown.play()
	fs = true
	if clearing_turn_order && intermed != null && intermed.game_state != null:
		intermed.game_state.turn_order.parent.visible = false
	ui_parent_winner.visible = false
	for i in ui_charge_array: i.visible = false
	for i in ui_charge_array_temp: i.visible = false
	ui_round_indicator_base.visible = false
	ui_round_indicator_selector.visible = false
	ui_divider1.visible = false; ui_divider2.visible = false
	ui_led_parent.visible = false
	animator_dividers.play("RESET")
	animator_selector.play("RESET")

func DisableDisplay():
	ui_main_parent.visible = false

func EnableDisplay():
	ui_main_parent.visible = true

func ClearDisplay_Charges():
	for i in ui_charge_array: i.visible = false
	for i in ui_charge_array_temp: i.visible = false

func ShowWinState():
	ui_parent_winner.visible = true
	animator_winner.play("loop")
