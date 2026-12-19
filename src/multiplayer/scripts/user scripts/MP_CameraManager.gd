class_name MP_CameraManager extends Node

@export var properties : MP_UserInstanceProperties
@export var cam : Camera3D
@export var obj : Node3D

@export var defib : Node3D
@export var speaker_pan : AudioStreamPlayer2D
@export var socketArray: Array[MP_CameraSocket]

@export var dur : float
var dur_active : float
var dur_original : float
@export var isPlayingSound : bool
var moving = false
var elapsed = 0
var currentPos : Vector3
var currentRot : Vector3
var currentFov : float
var targetPos : Vector3
var targetRot : Vector3
var targetFov : float = 58.5
var activeIndex = 0
var activeSocket : String
var pos_previous : Vector3
var rot_previous : Vector3

var pos_current_defib : Vector3
var pos_next_defib : Vector3

var lerp_previous = ""
var sockets_configured = false

func _ready():
	dur_original = dur
	ConfigureSocketsForArena()
	await get_tree().create_timer(3, false).timeout
	fs2 = true

func ConfigureSocketsForArena():
	if sockets_configured:
		return
	sockets_configured = true
	var r_ofs = GlobalVariables.active_radial_offset
	for i in range(socketArray.size()):
		var dup : MP_CameraSocket = socketArray[i].duplicate()
		if r_ofs > 0.01:
			if dup.socketName.begins_with("sequence socket_") or dup.socketName == "tabletop centerpiece":
				dup.pos.x -= r_ofs
			elif dup.socketName == "health counter":
				dup.pos.y += 0.43
			elif dup.socketName == "select opponent":
				dup.fov = 76.0
			elif dup.socketName == "steal item view":
				dup.pos = Vector3(11.0, 12.2 + r_ofs * 0.28, 0.0)
				dup.rot = Vector3(-42.0, 90.0, 0.0)
				dup.fov = 68.0
		socketArray[i] = dup

func _process(delta):
	LerpMovement()
	UpdateWideArenaPanning(delta)

func UpdateWideArenaPanning(delta : float):
	if !properties.is_active or GlobalVariables.active_table_slot_count <= 4:
		return
	if properties.camera_look != null && properties.camera_look.looking_active:
		return
	var in_aim = (activeSocket == "select opponent" && properties.is_holding_shotgun && !properties.is_shooting)
	var in_steal = (activeSocket == "steal item view" && properties.is_stealing_item)
	if !in_aim && !in_steal:
		return
	if moving && elapsed < dur_active * 0.85:
		return
	var vp = get_viewport()
	if vp == null:
		return
	var rect = vp.get_visible_rect().size
	if rect.x <= 1.0:
		return
	var mpos = vp.get_mouse_position()
	var nx = clampf(mpos.x / rect.x, 0.0, 1.0)
	var ny = clampf(mpos.y / rect.y, 0.0, 1.0)
	var dead_low = 0.34 if in_aim else 0.40
	var dead_high = 0.66 if in_aim else 0.60
	var signed_offset = 0.0
	if nx < dead_low:
		signed_offset = (dead_low - nx) / dead_low
	elif nx > dead_high:
		signed_offset = -((nx - dead_high) / (1.0 - dead_high))
	if in_aim && signed_offset != 0.0:
		signed_offset = signf(signed_offset) * pow(absf(signed_offset), 1.55)
	var max_yaw = 35.0 if in_aim else 56.0
	var desired_yaw = 90.0 + signed_offset * max_yaw
	var desired_pitch = targetRot.x
	if in_steal:
		desired_pitch = lerpf(-26.0, -56.0, ny)
	var desired_rot = Vector3(desired_pitch, desired_yaw, 0.0)
	var pan_speed = 3.8 if in_aim else 7.0
	obj.rotation_degrees = obj.rotation_degrees.lerp(desired_rot, clampf(delta * pan_speed, 0.0, 1.0))

var fs = false
var fs2 = false
var returning_on_previous_lerp = true
func BeginLerp(lerpName : String, moving_slower : bool = false):
	ConfigureSocketsForArena()
	if properties.is_active:
		if lerpName == lerp_previous && returning_on_previous_lerp:
			return
		if properties.camera_look.looking_active:
			lerp_previous = lerpName
			return
		lerp_previous = lerpName
		if fs && fs2: 
			PanSound()
		activeSocket = lerpName
		for i in range(socketArray.size()):
			if (lerpName == socketArray[i].socketName):
				if moving_slower: dur_active = dur_original * 1.5
				else: dur_active = dur
				activeIndex = i
				targetPos = socketArray[i].pos
				targetRot = socketArray[i].rot
				# Shortest yaw path from current orientation
				targetRot.y = obj.rotation_degrees.y + wrapf(targetRot.y - obj.rotation_degrees.y, -180.0, 180.0)
				targetFov = socketArray[i].fov
				pos_current_defib = defib.transform.origin
				pos_next_defib = GetDefibPosition(targetFov)
				currentPos = obj.transform.origin
				currentRot = obj.rotation_degrees
				currentFov = cam.fov
				elapsed = 0
				moving = true
				break
		fs = true

func BeginLerpToSocket(target_socket_number : int, moving_slower : bool = false, fov_override : float = 48.0):
	ConfigureSocketsForArena()
	if !properties.is_active:
		return
	if target_socket_number == properties.socket_number:
		BeginLerp("home", moving_slower)
		return
	var dynamic_name = "dynamic_socket_" + str(target_socket_number)
	if dynamic_name == lerp_previous && returning_on_previous_lerp:
		return
	if properties.camera_look.looking_active:
		lerp_previous = dynamic_name
		return
	lerp_previous = dynamic_name
	if fs && fs2:
		PanSound()
	activeSocket = dynamic_name
	dur_active = (dur_original * 1.5) if moving_slower else dur
	var exact_yaw = GlobalVariables.GetLookYawBetweenSockets(properties.socket_number, target_socket_number, 10.5)
	var shortest_yaw = obj.rotation_degrees.y + wrapf(exact_yaw - obj.rotation_degrees.y, -180.0, 180.0)
	targetPos = Vector3(14.19, 8.56, 0.0)
	targetRot = Vector3(-12.7, shortest_yaw, 0.0)
	targetFov = fov_override
	pos_current_defib = defib.transform.origin
	pos_next_defib = GetDefibPosition(targetFov)
	currentPos = obj.transform.origin
	currentRot = obj.rotation_degrees
	currentFov = cam.fov
	elapsed = 0
	moving = true
	fs = true

func PanSound():
	var pitch = randf_range(.5, 1)
	speaker_pan.pitch_scale = pitch
	if (isPlayingSound): speaker_pan.play()

func SavePrevious():
	rot_previous = cam.rotation_degrees
	pos_previous = cam.transform.origin

func RestoreSocket(saved_socket_name : String, moving_slower : bool = false):
	if saved_socket_name.begins_with("dynamic_socket_"):
		var s_idx = int(saved_socket_name.trim_prefix("dynamic_socket_"))
		BeginLerpToSocket(s_idx, moving_slower)
	elif saved_socket_name != "":
		BeginLerp(saved_socket_name, moving_slower)
	else:
		BeginLerp("home", moving_slower)

func LerpMovement():
	if (moving):
		elapsed += get_process_delta_time()
		var c = clampf(elapsed / dur_active, 0.0, 1.0)
		var raw_done = elapsed >= dur_active
		c = ease(c, 0.2)
		var pos = lerp(currentPos, targetPos, c)
		var rot = lerp(currentRot, targetRot, c)
		var fov = lerp(currentFov, targetFov, c)
		var pos_defib = lerp(pos_current_defib, pos_next_defib, c)
		cam.fov = fov
		obj.transform.origin = pos
		obj.rotation_degrees = rot
		defib.transform.origin = pos_defib
		if raw_done:
			moving = false

func GetDefibPosition(fov : float):
	if fov <= 43.0:
		return Vector3(0.213, -2.315, -2.206)
	elif fov <= 53.0:
		return Vector3(0.224, -2.33, -1.76)
	elif fov <= 62.0:
		return Vector3(0.232, -2.396, -1.448)
	else:
		return Vector3(0.239, -2.385, -1.18)
