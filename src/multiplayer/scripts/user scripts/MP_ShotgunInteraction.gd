class_name MP_ShotgunInteraction extends Node

const GodContractHelper = preload("res://multiplayer/scripts/MP_GodContractHelper.gd")

@export var self_hover_obj : Node3D
@export var cursor : MP_CursorManager
@export var controller : MP_ControllerManager
@export var properties : MP_UserInstanceProperties
@export var animator_shotgun : AnimationPlayer
@export var animator_shotgun_thirdperson : AnimationPlayer
@export var cam : MP_CameraManager
@export var localparent_shotgun : Node3D
@export var localparent_shotgun_cut_segment : Node3D
@export var localanimator_cut_segment : AnimationPlayer
@export var ui_you : Control
@export var look_manager : MP_UserLook
@export var anim_light_muzzle : AnimationPlayer
@export var anim_recoil_thirdperson : AnimationPlayer
@export var anim_recoil_firstperson : AnimationPlayer
@export var anim_muzzle_cone : AnimationPlayer
@export var cam_shaker : MP_CameraShaker
@export var smoke : MP_SmokeParticles
@export var muzzle_flash_plane : Node3D
@export var bp_shotgun_target_selection : Control
@export var btn_shotgun_target_selection_you : Button

@export var speaker_shotgun_foley_firstperson : AudioStreamPlayer2D
@export var speaker_shotgun_foley_thirdperson : AudioStreamPlayer2D
@export var speaker_blank : AudioStreamPlayer2D
@export var speaker_live : AudioStreamPlayer2D
@export var speaker_barrelgrow : AudioStreamPlayer2D
@export var speaker_bodygrow : AudioStreamPlayer2D
@export var sounds_live : Array[AudioStream]
@export var sounds_blank : Array[AudioStream]
@export var sound_fp_pickup_shotgun : AudioStream
@export var sound_fp_shotgun_forward : AudioStream
@export var sound_fp_shotgun_left : AudioStream
@export var sound_fp_shotgun_right : AudioStream
@export var sound_fp_shotgun_self_attempt : AudioStream
@export var sound_fp_shotgun_self_transition : AudioStream
@export var sound_fp_shotgun_drop: AudioStream
@export var sound_tp_pickup_shotgun : AudioStream
@export var sound_tp_shotgun_forward : AudioStream
@export var sound_tp_shotgun_left : AudioStream
@export var sound_tp_shotgun_right : AudioStream
@export var sound_tp_shotgun_self_attempt : AudioStream
@export var sound_tp_shotgun_self_transition : AudioStream
@export var sound_tp_shotgun_drop : AudioStream

var globalparent_shotgun_main : Node3D
var globalparent_shotgun_forestock : Node3D
var globalparent_shotgun_window : Node3D
var globalparent_shotgun_cut_segment_mesh : Node3D

var globalparent_shotgun_main_geometry : GeometryInstance3D

var intermediary : MP_InteractionIntermed
var globalparent_shotgun : Node3D
var globalparent_shotgun_cut_segment : Node3D
var globalanimator_cut_segment : AnimationPlayer
var intbranch_shotgun : MP_InteractionBranch

var active_shooter_socket_target : int
var active_shooter_socket_target_direction : String
var active_shooter_socket_self : int
var active_shooter_shell : String
var active_shooter_sequence_length_after_eject : int
var active_shooter_shotgun_damage : int = 1

const AIM_PIVOT_LOCAL := Vector3(14.19, 0.0, 0.0)
const AIM_PIVOT_TP_LOCAL := Vector3(14.8, 0.0, 0.0)
var cam_secondary_parent : Node3D = null
var tp_view_parent : Node3D = null
var using_diagonal_aim : bool = false
var current_aim_yaw_deg : float = 0.0
var target_aim_yaw_deg : float = 0.0
var aim_lerp_speed : float = 10.0

func _ready():
	process_priority = 50
	cam.BeginLerp("home")
	if cam != null && cam.obj != null && cam.obj.get_child_count() > 0 && cam.obj.get_child(0) is Node3D:
		cam_secondary_parent = cam.obj.get_child(0)
	if properties != null && properties.instance_root != null:
		tp_view_parent = properties.instance_root.get_node_or_null("user third person view")
	intermediary = get_node("/root/mp_main/standalone managers/interactions/interaction intermediary")
	intbranch_shotgun = intermediary.intbranch_shotgun
	globalparent_shotgun = intermediary.globalparent_shotgun
	globalparent_shotgun_cut_segment = intermediary.globalparent_shotgun_cut_segment
	globalanimator_cut_segment = intermediary.globalanimator_cut_segment
	globalparent_shotgun_main = intermediary.globalparent_shotgun_main
	globalparent_shotgun_forestock = intermediary.globalparent_shotgun_forestock
	globalparent_shotgun_window = intermediary.globalparent_shotgun_window
	globalparent_shotgun_cut_segment_mesh = intermediary.globalparent_shotgun_cut_segment_mesh

func _process(delta):
	Lerp_ShotgunTransparency()
	UpdateDiagonalShotgunAim(delta)

func ResetDiagonalShotgunAim():
	using_diagonal_aim = false
	current_aim_yaw_deg = 0.0
	target_aim_yaw_deg = 0.0
	if localparent_shotgun != null:
		localparent_shotgun.transform = Transform3D.IDENTITY
	if cam_secondary_parent != null:
		cam_secondary_parent.transform = Transform3D.IDENTITY
	if tp_view_parent != null:
		tp_view_parent.transform = Transform3D.IDENTITY

func UpdateDiagonalShotgunAim(delta : float):
	if !using_diagonal_aim && absf(current_aim_yaw_deg) < 0.05:
		return
	current_aim_yaw_deg = lerpf(current_aim_yaw_deg, target_aim_yaw_deg, clampf(delta * aim_lerp_speed, 0.0, 1.0))
	if !using_diagonal_aim && absf(current_aim_yaw_deg) < 0.08:
		ResetDiagonalShotgunAim()
		return
	var rad = deg_to_rad(current_aim_yaw_deg)
	var b = Basis(Vector3.UP, rad)
	if localparent_shotgun != null:
		localparent_shotgun.transform = Transform3D(b, AIM_PIVOT_LOCAL - b * AIM_PIVOT_LOCAL)
	if properties.is_active:
		if cam_secondary_parent != null && cam != null && cam.obj != null && properties.instance_root != null:
			var inst_up = properties.instance_root.global_transform.basis.y.normalized()
			cam_secondary_parent.global_transform.basis = Basis(inst_up, rad) * cam.obj.global_transform.basis
	else:
		if tp_view_parent != null:
			tp_view_parent.transform = Transform3D(b, AIM_PIVOT_TP_LOCAL - b * AIM_PIVOT_TP_LOCAL)

func _unhandled_input(event):
	if GlobalVariables.mp_debug_keys_enabled:
		if (event.is_action_pressed("h") && properties.socket_number == intermediary.game_state.MAIN_active_current_turn_socket):
			var user_properties = properties.intermediary.instance_handler.instance_property_array.duplicate()
			for property in user_properties:
				if property.health_current == 0:
					user_properties.erase(property)
			var socket_to_shoot = user_properties[randi_range(0, user_properties.size() - 1)].socket_number
			var packet = {
				"packet category": "MP_PacketVerification",
				"packet alias": "pickup shotgun request",
				"sent_from": "client",
				"packet_id": 10,
				"sent_from_socket": properties.socket_number,
			}
			intermediary.packets.PipeData(packet)
			await get_tree().create_timer(4, false).timeout
			look_manager.LookAtDirection(GetDirection(properties.socket_number, socket_to_shoot))
			await get_tree().create_timer(.1, false).timeout
			Shoot(null, socket_to_shoot)

func PickupShotgun():
	properties.FreeLookCameraForUser_Disable()
	GlobalVariables.cursor_state_after_toggle = false
	cursor.SetCursor(false, false)
	properties.permissions.SetMainPermission(false)
	properties.permissions.SetItemPermissions(false)
	intbranch_shotgun.interactionAllowed = false
	var packet = {
		"packet category": "MP_PacketVerification",
		"packet alias": "pickup shotgun request",
		"sent_from": "client",
		"packet_id": 10,
		"sent_from_socket": properties.socket_number,
	}
	intermediary.packets.send_p2p_packet_directly_to_host(GlobalSteam.STEAM_ID, packet)
	if GlobalVariables.mp_debugging: intermediary.packets.PipeData(packet)

func DropShotgun():
	properties.is_holding_shotgun = false
	ResetDiagonalShotgunAim()
	if properties.is_active:
		animator_shotgun.play("drop shotgun")
		PlaySound_ShotgunFoley(true, "drop")
		ui_you.get_child(0).play("hide")
		look_manager.checking = false
		for i in range(intermediary.instance_handler.instance_property_array.size()):
			intermediary.instance_handler.instance_property_array[i].hover_pan.Disable()
		await get_tree().create_timer(.39, false).timeout
		SetShotgunVisible_Local(false)
		SetShotgunVisible_Global(true)
	else:
		animator_shotgun_thirdperson.play("drop shotgun thirdperson")
		properties.oscillator_manager.LerpToOriginal("hands")
		PlaySound_ShotgunFoley(false, "drop")
		await get_tree().create_timer(.39, false).timeout
		SetShotgunVisible_Local(false)
		SetShotgunVisible_Global(true)

func ReceivePacket_PickUpShotgun(packet : Dictionary = {}):
	var sent_from = packet.sent_from_socket
	if sent_from == properties.socket_number:
		ResetDiagonalShotgunAim()
		properties.is_shooting = false
		properties.is_on_secondary_interaction = true
		properties.intermediary.game_state.BeginTimeoutForSocket("shotgun target selection", properties.intermediary.game_state.MAIN_timeout_duration_shotgun_target_selection, properties.socket_number)
		properties.is_holding_shotgun = true
		if properties.is_active:
			PickupShotgun_FirstPerson()
		else:
			PickupShotgun_ThirdPerson(packet)

func PickupShotgun_FirstPerson():
	SetShotgunVisible_Local(true)
	SetShotgunVisible_Global(false)
	PlaySound_ShotgunFoley(true, "pickup")
	animator_shotgun.play("pick up shotgun")
	await get_tree().create_timer(1.15, false).timeout
	cam.BeginLerp("select opponent")
	await get_tree().create_timer(.4, false).timeout
	ui_you.get_child(0).play("show")
	GlobalVariables.cursor_state_after_toggle = true
	cursor.SetCursor(true, true)
	look_manager.checking = true
	for i in range(intermediary.instance_handler.instance_property_array.size()):
		intermediary.instance_handler.instance_property_array[i].hover_pan.SetState()
	SetTargetControllerPrompts(true)

func SetTargetControllerPrompts(state : bool):
	if state:
		bp_shotgun_target_selection.visible = true
		if cursor.controller_active: btn_shotgun_target_selection_you.grab_focus()
		controller.previousFocus = btn_shotgun_target_selection_you
	else:
		bp_shotgun_target_selection.visible = false

func PickupShotgun_ThirdPerson(_packet_dictionary : Dictionary = {}):
	SetShotgunVisible_Local(true)
	SetShotgunVisible_Global(false)
	properties.oscillator_manager.LerpToOriginal("hands")
	animator_shotgun_thirdperson.play("pick up shotgun thirdperson")
	PlaySound_ShotgunFoley(false, "pickup")

func Shoot(hoverpan_intbranch : MP_InteractionBranch, overriding_intbranch_with_socket : int = -1):
	properties.intermediary.game_state.StopTimeoutForSocket("turn", properties.socket_number)
	if properties.is_active: ui_you.get_child(0).play("hide")
	var self_socket = properties.socket_number
	var selected_socket : int
	if overriding_intbranch_with_socket == -1:
		selected_socket = hoverpan_intbranch.properties.socket_number
	else:
		selected_socket = overriding_intbranch_with_socket
	look_manager.checking = false
	
	var packet = {
		"packet category": "MP_PacketVerification",
		"packet alias": "shoot user request",
		"sent_from": "client",
		"packet_id": 12,
		"sent_from_socket": self_socket,
		"socket_to_shoot": selected_socket,
	}
	intermediary.packets.send_p2p_packet_directly_to_host(GlobalSteam.STEAM_ID, packet)
	if GlobalVariables.mp_debugging: intermediary.packets.PipeData(packet)
	
	for i in range(intermediary.instance_handler.instance_property_array.size()):
		intermediary.instance_handler.instance_property_array[i].hover_pan.Disable()
	GlobalVariables.cursor_state_after_toggle = false
	cursor.SetCursor(false, false)
	SetTargetControllerPrompts(false)

func ReceivePacket_Shoot(packet_dictionary : Dictionary = {}):
	intermediary.game_state.MAIN_shooter_shell = packet_dictionary.shooter_shell
	intermediary.game_state.MAIN_sequence_length_on_outcome = packet_dictionary.shooter_sequence_length_after_eject + 1
	intermediary.game_state.MAIN_shell_to_eject = packet_dictionary.shooter_shell
	active_shooter_socket_self = packet_dictionary.shooter_socket_self
	active_shooter_socket_target = packet_dictionary.shooter_socket_target
	active_shooter_shell = packet_dictionary.shooter_shell
	active_shooter_sequence_length_after_eject = packet_dictionary.shooter_sequence_length_after_eject
	active_shooter_socket_target_direction = packet_dictionary.shooter_socket_target_direction
	active_shooter_shotgun_damage = 2 if packet_dictionary.barrel_sawed_off else 1
	
	var sent_from = packet_dictionary.sent_from_socket
	if sent_from == properties.socket_number:
		intermediary.game_state.RecordShotForTargetStreak(active_shooter_socket_self, active_shooter_socket_target, active_shooter_shell)
		properties.is_on_secondary_interaction = false
		properties.is_shooting = true
		properties.intermediary.game_state.StopTimeoutForSocket("shotgun target selection", properties.socket_number)
		properties.has_turn = false
		if properties.is_active:
			Shoot_FirstPerson(packet_dictionary)
		else:
			Shoot_ThirdPerson(packet_dictionary)

func Shoot_FirstPerson(packet_dictionary : Dictionary = {}):
	var anim_dir = active_shooter_socket_target_direction
	if GlobalVariables.active_table_slot_count > 4 && active_shooter_socket_target != active_shooter_socket_self:
		anim_dir = "forward"
		var exact_yaw = GlobalVariables.GetLookYawBetweenSockets(properties.socket_number, active_shooter_socket_target, 12.8)
		current_aim_yaw_deg = wrapf(cam.obj.rotation_degrees.y - 90.0, -180.0, 180.0)
		target_aim_yaw_deg = wrapf(exact_yaw - 90.0, -180.0, 180.0)
		aim_lerp_speed = 11.0
		using_diagonal_aim = true
	else:
		ResetDiagonalShotgunAim()
	animator_shotgun.play("user shoot " + anim_dir)
	PlaySound_ShotgunFoley(false, active_shooter_socket_target_direction)
	cam.moving = false
	if using_diagonal_aim:
		await get_tree().create_timer(2.85, false).timeout
		target_aim_yaw_deg = 0.0
		aim_lerp_speed = 7.5
		await get_tree().create_timer(0.75, false).timeout
		ResetDiagonalShotgunAim()
	else:
		await get_tree().create_timer(3.6, false).timeout
	properties.is_shooting = false
	properties.is_holding_shotgun = false
	SetShotgunVisible_Global(true)
	SetShotgunVisible_Local(false)
	await get_tree().create_timer(.2, false).timeout
	CheckIfEndingTurn(packet_dictionary)

func Shoot_ThirdPerson(packet_dictionary : Dictionary = {}):
	var anim_dir = active_shooter_socket_target_direction
	if GlobalVariables.active_table_slot_count > 4 && active_shooter_socket_target != active_shooter_socket_self:
		anim_dir = "forward"
		var exact_yaw = GlobalVariables.GetLookYawBetweenSockets(properties.socket_number, active_shooter_socket_target, 12.8)
		current_aim_yaw_deg = 0.0
		target_aim_yaw_deg = wrapf(exact_yaw - 90.0, -180.0, 180.0)
		aim_lerp_speed = 11.0
		using_diagonal_aim = true
		look_manager.LookAtDirection("forward")
	else:
		ResetDiagonalShotgunAim()
		look_manager.LookAtDirection(active_shooter_socket_target_direction)
	animator_shotgun_thirdperson.play("user shoot " + anim_dir + " thirdperson")
	PlaySound_ShotgunFoley(false, active_shooter_socket_target_direction)
	await get_tree().create_timer(.25, false).timeout
	LookAtShooting()
	await get_tree().create_timer(1.9, false).timeout
	ReturnFromLookAtShooting()
	if using_diagonal_aim:
		await get_tree().create_timer(0.85, false).timeout
		target_aim_yaw_deg = 0.0
		aim_lerp_speed = 7.5
		await get_tree().create_timer(0.8, false).timeout
		ResetDiagonalShotgunAim()
	else:
		await get_tree().create_timer(1.65, false).timeout
	properties.is_shooting = false
	properties.is_holding_shotgun = false
	SetShotgunVisible_Global(true)
	SetShotgunVisible_Local(false)
	CheckIfEndingTurn(packet_dictionary)

func PlaySound_ShotgunFoley(first_person : bool, direction : String):
	var active_stream : AudioStream
	var active_speaker : AudioStreamPlayer2D
	if first_person:
		active_speaker = speaker_shotgun_foley_firstperson
		match direction:
			"pickup": active_stream = sound_fp_pickup_shotgun
			"forward": active_stream = sound_fp_shotgun_forward
			"left": active_stream = sound_fp_shotgun_left
			"right": active_stream = sound_fp_shotgun_right
			"self": active_stream = sound_fp_shotgun_self_attempt
			"transition": active_stream = sound_fp_shotgun_self_transition
			"drop": active_stream = sound_fp_shotgun_drop
	else:
		active_speaker = speaker_shotgun_foley_thirdperson
		match direction:
			"pickup": active_stream = sound_tp_pickup_shotgun
			"forward": active_stream = sound_tp_shotgun_forward
			"left": active_stream = sound_tp_shotgun_left
			"right": active_stream = sound_tp_shotgun_right
			"self": active_stream = sound_tp_shotgun_self_attempt
			"transition": active_stream = sound_tp_shotgun_self_transition
			"drop": active_stream = sound_tp_shotgun_drop
	active_speaker.stream = active_stream
	active_speaker.play()

func SmokeParticles():
	var smoke_pos : Vector3
	if using_diagonal_aim:
		var base_fwd = Vector3(1.22, 4.682, -0.7)
		var b = Basis(Vector3.UP, deg_to_rad(current_aim_yaw_deg))
		smoke_pos = AIM_PIVOT_LOCAL + b * (base_fwd - AIM_PIVOT_LOCAL)
		smoke.SpawnSmoke(smoke_pos)
		return
	match active_shooter_socket_target_direction:
		"left": smoke_pos = Vector3(4.802, 4.605, 8.245)
		"right": smoke_pos = Vector3(5.588, 5.625, -10.395)
		"forward": smoke_pos = Vector3(1.22, 4.682, -.7)
		"self": smoke_pos = Vector3(12.091, 4.061, -.287)
	smoke.SpawnSmoke(smoke_pos)

func BloodParticles():
	var instance_being_shot : MP_UserInstanceProperties
	var splatter_rotation : Vector3
	for instance in intermediary.instance_handler.instance_property_array:
		if instance.socket_number == active_shooter_socket_target:
			instance_being_shot = instance
			break
	var splatter_direction = GetDirection(active_shooter_socket_target, active_shooter_socket_self)
	match splatter_direction:
		"left": splatter_rotation = Vector3(0, 47, 0)
		"forward": splatter_rotation = Vector3(0, 0, 0)
		"self": splatter_rotation = Vector3(0, 0, 0)
		"right": splatter_rotation = Vector3(0, -55, 0)
	if instance_being_shot != null:
		instance_being_shot.particles_shooting.SpawnBlood(splatter_rotation)

var previous_socket : String
func LookAtShooting():
	for instance in intermediary.instance_handler.instance_property_array:
		if instance.is_active:
			previous_socket = instance.cam.activeSocket
			if GlobalVariables.active_table_slot_count <= 4:
				var dir_1 = GetDirection(instance.socket_number, properties.socket_number)
				var dir_2 = GetDirection(instance.socket_number, active_shooter_socket_target)
				instance.cam.BeginLerp("user shoot " + dir_1 + " " + dir_2)
			else:
				var focus_socket = active_shooter_socket_target if active_shooter_socket_target != instance.socket_number else properties.socket_number
				instance.cam.BeginLerpToSocket(focus_socket, false, 52.0)

func ReturnFromLookAtShooting():
	for instance in intermediary.instance_handler.instance_property_array:
		if instance.is_active:
			instance.cam.RestoreSocket(previous_socket)

func EndTurnRequest():
	pass

func CheckIfEndingTurn(packet_dictionary : Dictionary):
	var handing_turn_over = true
	var sequence_empty = false
	var user_has_won_with_socket = CheckIfUserHasWon()
	if active_shooter_socket_target == active_shooter_socket_self && active_shooter_shell == "blank":
		handing_turn_over = false
	if active_shooter_sequence_length_after_eject == 0:
		sequence_empty = true
	if !packet_dictionary.ending_turn_after_shot:
		properties.FreeLookCameraForUser_Enable()
		if properties.is_active:
			GlobalVariables.cursor_state_after_toggle = true
			cursor.SetCursor(true, true)
			properties.permissions.SetMainPermission(true)
			properties.SetTurnControllerPrompts(true)
		properties.has_turn = true
		if properties.cpu_enabled:
			intermediary.roundManager.ScheduleBotTurn(properties)
	else:
		if (GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID) or GlobalVariables.mp_debugging:
			intermediary.roundManager.UserEndTurn_Packet(active_shooter_socket_self, handing_turn_over, sequence_empty, user_has_won_with_socket)

func ShootingOutcome():
	await get_tree().create_timer(.1, false).timeout
	var current_shell = intermediary.game_state.MAIN_shooter_shell
	if intermediary.game_state.MAIN_sequence_length_on_outcome == 1:
		for property in intermediary.instance_handler.instance_property_array:
			property.running_fast_revival = true
	
	if current_shell == "live":
		PlaySound_LiveFire()
		anim_light_muzzle.play("flash")
		MuzzleFlashPlane()
		intermediary.anim_pp_muzzle_flash.play("pp muzzle flash")
		if !properties.is_active: anim_recoil_thirdperson.play("recoil third person")
		else: anim_recoil_firstperson.play("recoil first person")
		if properties.is_active: cam_shaker.Shake()
		for property in properties.intermediary.instance_handler.instance_property_array:
			if property.socket_number == active_shooter_socket_target:
				property.cam_shaker.Shake()
				break
		anim_muzzle_cone.play("flash cone")
		SmokeParticles()
		BloodParticles()
	else:
		PlaySound_BlankFire()
	
	if current_shell == "live":
		properties.stat_damage_dealt += active_shooter_shotgun_damage
	if current_shell == "live" && active_shooter_socket_target == active_shooter_socket_self:
		properties.stat_number_of_times_shot_self_with_live += 1
	
	if current_shell == "live" && active_shooter_socket_target == active_shooter_socket_self:
		if properties.is_active:
			animator_shotgun.play("RESET")
			properties.oscillator_manager.LerpToOriginal("shotgun")
			ShotgunBarrel_Grow()
		else: 
			animator_shotgun_thirdperson.play("user shoot self transition_live thirdperson")
			FailsafeAfterSelfShot()
	if current_shell == "blank" && active_shooter_socket_target == active_shooter_socket_self:
		if properties.is_active: 
			PlaySound_ShotgunFoley(true, "transition")
			animator_shotgun.play("user shoot self transition_blank")
		else:
			PlaySound_ShotgunFoley(false, "transition")
			animator_shotgun_thirdperson.play("user shoot self transition_blank thirdperson")
	
	if current_shell == "live":
		for instance in intermediary.instance_handler.instance_property_array:
			if instance.socket_number == active_shooter_socket_target:
				instance.health_current = maxi(0, instance.health_current - active_shooter_shotgun_damage)
				if instance.health_current == 0:
					GodContractHelper.try_trigger_death_revival(instance)
				var dir = GetDirection(instance.socket_number, active_shooter_socket_self)
				instance.death.DeathRequest(dir)
	
	RemoveFirstShellFromSequence()
	CheckIfFinalShot()

func CheckIfFinalShot():
	var num_of_users_alive = 0
	for property in intermediary.instance_handler.instance_property_array:
		if property.health_current != 0:
			num_of_users_alive += 1
	if num_of_users_alive == 1:
		intermediary.music_manager.EndTrack_FadeOut()
		if GlobalVariables.debug_round_index_to_end_game_at == intermediary.game_state.MAIN_active_round_index:
			intermediary.music_manager.FadeInOutroTrack()
			intermediary.music_manager.StopSpeakersAfterFinalShot()
			if intermediary.game_state.MAIN_active_environmental_event == "ice machine":
				intermediary.environmental_event.StopIceMachine()

func CheckIfFinalShot_OnLastDisconnect():
	intermediary.music_manager.EndTrack_FadeOut()
	if GlobalVariables.debug_round_index_to_end_game_at == intermediary.game_state.MAIN_active_round_index:
		intermediary.music_manager.FadeInOutroTrack()
		intermediary.music_manager.StopSpeakersAfterFinalShot()
		if intermediary.game_state.MAIN_active_environmental_event == "ice machine":
			intermediary.environmental_event.StopIceMachine()

func PlaySound_BlankFire():
	speaker_blank.stream = sounds_blank[randi_range(0, sounds_blank.size() - 1)]
	speaker_blank.play()

func PlaySound_LiveFire():
	speaker_live.stream = sounds_live[randi_range(0, sounds_live.size() - 1)]
	speaker_live.play()

func MuzzleFlashPlane():
	muzzle_flash_plane.visible = true
	await get_tree().create_timer(0.05, false).timeout
	muzzle_flash_plane.visible = false

func FailsafeAfterSelfShot():
	await get_tree().create_timer(.4, false).timeout
	SetShotgunTransparency_Global(1, true)
	SetShotgunVisible_Global(true)
	SetShotgunVisible_Local(false)
	ShotgunBarrel_Grow()
	FadeInShotgun_Global()

func RemoveFirstShellFromSequence():
	intermediary.game_state.MAIN_shell_visible_to_eject = intermediary.game_state.MAIN_shell_to_eject
	if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
		intermediary.game_state.MAIN_active_sequence_dict.sequence_in_shotgun.remove_at(0)

func ShotgunBarrel_Remove():
	globalparent_shotgun_cut_segment.visible = false
	localparent_shotgun_cut_segment.visible = false
	globalanimator_cut_segment.play("barrel remove")
	localanimator_cut_segment.play("barrel remove local")
	intermediary.game_state.MAIN_barrel_sawed_off = true

func ShotgunBarrel_Grow():
	if !intermediary.game_state.MAIN_barrel_sawed_off: return
	speaker_barrelgrow.play()
	globalparent_shotgun_cut_segment.visible = true
	localparent_shotgun_cut_segment.visible = true
	globalanimator_cut_segment.play("barrel grow")
	localanimator_cut_segment.play("barrel grow local")
	intermediary.game_state.MAIN_barrel_sawed_off = false

func CheckIfUserHasWon():
	var num_of_users_alive = 0
	var user_alive_socket = -1
	for i in intermediary.instance_handler.instance_property_array:
		if i.health_current != 0:
			num_of_users_alive += 1
			user_alive_socket = i.socket_number
	if num_of_users_alive == 1: 
		return user_alive_socket
	return -1

func SetShotgunVisible_Global(setting_visible : bool):
	globalparent_shotgun_main.visible = setting_visible
	globalparent_shotgun_forestock.visible = setting_visible

func SetShotgunVisible_Local(setting_visible : bool):
	localparent_shotgun.visible = setting_visible

func SetShotgunTransparency_Global(transparency : float, casting_shadows : bool):
	globalparent_shotgun_main.transparency = transparency
	globalparent_shotgun_forestock.transparency = transparency
	globalparent_shotgun_window.transparency = transparency
	globalparent_shotgun_cut_segment_mesh.transparency = transparency
	globalparent_shotgun_main.cast_shadow = casting_shadows
	globalparent_shotgun_forestock.cast_shadow = casting_shadows
	globalparent_shotgun_window.cast_shadow = casting_shadows
	globalparent_shotgun_cut_segment_mesh.cast_shadow = casting_shadows

func FadeInShotgun_Global():
	speaker_bodygrow.play()
	start_transparency = 1
	end_transparency = 0
	elapsed_transparency = 0
	lerping_transparency = true
	await get_tree().create_timer(dur_transparency, false).timeout
	lerping_transparency = false
	SetShotgunTransparency_Global(0, true)

var dur_transparency = .5
var lerping_transparency = false
var elapsed_transparency = 0
var start_transparency = 0
var end_transparency = 0
func Lerp_ShotgunTransparency():
	if lerping_transparency:
		elapsed_transparency += get_process_delta_time()
		var c = clampf(elapsed_transparency / dur_transparency, 0.0, 1.0)
		var val = lerp(start_transparency, end_transparency, c)
		globalparent_shotgun_main.transparency = val
		globalparent_shotgun_forestock.transparency = val
		globalparent_shotgun_window.transparency = val
		globalparent_shotgun_cut_segment_mesh.transparency = val

func IgnoringPacket(packet_dictionary : Dictionary = {}):
	var sent_from = packet_dictionary.sent_from_socket
	if (sent_from == properties.socket_number) && properties.is_active: return true
	if (sent_from != properties.socket_number): return true
	return false

func GetDirection(self_socket, selected_socket):
	return GlobalVariables.GetRelativeDirection(int(self_socket), int(selected_socket))
