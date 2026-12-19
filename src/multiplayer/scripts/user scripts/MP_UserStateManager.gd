class_name MP_UserStateManager extends Node

const BotHelper = preload("res://multiplayer/scripts/MP_BotHelper.gd")

@export var properties : MP_UserInstanceProperties
@export var nametag : Label3D
@export var cam : Camera3D

@export_group("INSIDE_INSTANCE SET STATE")
@export var array_inside_obj : Array[Node3D]
@export var array_inside_ui : Array[Control]
@export_group("OUTSIDE_INSTANCE SET STATE")
@export var array_outside_obj : Array[Node3D]
@export var array_outside_ui : Array[Control]

var base_display_name : String = ""
var _last_status_suffix : String = ""
var _last_modulate : Color = Color.WHITE

func _ready():
	SetState()

func _process(_delta):
	UpdateDynamicNametagStatus()

func _unhandled_input(event):
	if event.is_action_pressed("m") && GlobalVariables.mp_debugging:
		nametag.visible = !nametag.visible

func SetState():
	for i in array_outside_obj: i.visible = !properties.is_active
	for i in array_outside_ui: i.visible = !properties.is_active
	for i in array_inside_obj: i.visible = properties.is_active
	for i in array_inside_ui: i.visible = properties.is_active
	if nametag != null:
		var visible_name = BotHelper.resolve_name(int(properties.user_id), properties.user_name)
		base_display_name = visible_name.left(19)
		nametag.text = base_display_name
		_last_status_suffix = ""

func UpdateDynamicNametagStatus():
	if nametag == null or properties == null or properties.is_active:
		return
	if properties.intermediary == null or properties.intermediary.game_state == null:
		return
	if base_display_name == "":
		base_display_name = BotHelper.resolve_name(int(properties.user_id), properties.user_name).left(19)

	var gs = properties.intermediary.game_state
	var is_ru := TranslationServer.get_locale() in ["RU", "UA"]
	var suffix := ""
	var desired_color := Color.WHITE

	var imm_left : int = gs.GetGodImmunityTurnsRemaining(properties.socket_number)
	if imm_left > 0 && properties.health_current > 0:
		suffix = ("\n[ИММУНИТЕТ: %d]" % imm_left) if is_ru else ("\n[IMMUNE: %d]" % imm_left)
		desired_color = Color(1.0, 0.90, 0.42)
	else:
		var max_shots := GlobalVariables.active_max_consecutive_shots
		if max_shots > 0 && properties.health_current > 0 && gs.MAIN_target_streak_socket == properties.socket_number && gs.MAIN_target_streak_count > 0:
			var viewer_sock : int = int(gs.MAIN_active_current_turn_socket)
			if properties.intermediary.intermed_properties != null:
				viewer_sock = properties.intermediary.intermed_properties.socket_number
			if gs.IsTargetProtectedFromConsecutiveShots(viewer_sock, properties.socket_number):
				suffix = ("\n[ЗАЩИТА %d/%d]" % [gs.MAIN_target_streak_count, max_shots]) if is_ru else ("\n[LOCKED %d/%d]" % [gs.MAIN_target_streak_count, max_shots])
				desired_color = Color(1.0, 0.65, 0.32)
			else:
				suffix = "\n[%d/%d]" % [gs.MAIN_target_streak_count, max_shots]
				desired_color = Color(0.88, 0.92, 1.0)

	if suffix != _last_status_suffix or desired_color != _last_modulate:
		nametag.text = base_display_name + suffix
		nametag.modulate = desired_color
		_last_status_suffix = suffix
		_last_modulate = desired_color

func SetCameraAsCurrent():
	cam.current = true
