class_name MP_ShellEjection extends Node

@export var properties : MP_UserInstanceProperties
@export var animator_eject : AnimationPlayer
@export var animator_fade_out : AnimationPlayer
@export var shell_branch : MP_ShellBranch
@export var speaker_shell_drop : AudioStreamPlayer2D
@export var sounds_shelldrop : Array[AudioStream]

var xray_hull_mat : StandardMaterial3D = null
var xray_brass_mat : StandardMaterial3D = null
var eject_light : OmniLight3D = null

func _ready():
	xray_hull_mat = StandardMaterial3D.new()
	xray_hull_mat.roughness = 0.78
	xray_hull_mat.no_depth_test = true
	xray_hull_mat.render_priority = 15
	xray_hull_mat.emission_enabled = true
	xray_hull_mat.emission_energy_multiplier = 0.16

	xray_brass_mat = StandardMaterial3D.new()
	xray_brass_mat.roughness = 0.65
	xray_brass_mat.no_depth_test = true
	xray_brass_mat.render_priority = 15
	xray_brass_mat.albedo_color = Color(0.56, 0.46, 0.22)
	xray_brass_mat.emission_enabled = true
	xray_brass_mat.emission = Color(0.45, 0.36, 0.16)
	xray_brass_mat.emission_energy_multiplier = 0.10

	if shell_branch != null && shell_branch.shell != null:
		eject_light = OmniLight3D.new()
		eject_light.omni_range = 3.2
		eject_light.light_energy = 0.0
		shell_branch.shell.add_child(eject_light)

func _get_shell_color(shell_type : String) -> Color:
	if GlobalVariables.colorblind:
		return GlobalVariables.colorblind_color_live.darkened(0.28) if shell_type == "live" else GlobalVariables.colorblind_color_blank
	return Color(0.70, 0.17, 0.18) if shell_type == "live" else Color(0.18, 0.38, 0.72)

func EjectShell():
	var shell_to_eject = properties.intermediary.game_state.MAIN_shell_visible_to_eject
	shell_branch.SetState(shell_to_eject)
	ApplyEjectedShellHighlight(shell_to_eject)
	SpawnCenterTableShellShowcase(shell_to_eject)
	animator_fade_out.play("set visible")
	animator_eject.play("eject shell")
	await get_tree().create_timer(.6, false).timeout
	speaker_shell_drop.pitch_scale = randf_range(.9, 1)
	speaker_shell_drop.stream = sounds_shelldrop[randi_range(0, sounds_shelldrop.size() - 1)]
	speaker_shell_drop.play()

func ApplyEjectedShellHighlight(shell_type : String):
	if shell_branch == null or shell_branch.shell == null:
		return
	var col = _get_shell_color(shell_type)
	xray_hull_mat.albedo_color = col
	xray_hull_mat.emission = col
	var mesh_inst : MeshInstance3D = shell_branch.shell
	if mesh_inst.mesh != null:
		if mesh_inst.mesh.get_surface_count() > 0:
			mesh_inst.set_surface_override_material(0, xray_brass_mat)
		if mesh_inst.mesh.get_surface_count() > 1:
			mesh_inst.set_surface_override_material(1, xray_hull_mat)
	mesh_inst.scale = Vector3.ONE * (1.12 if properties.is_active else 1.38)
	if eject_light != null:
		eject_light.light_color = col
		eject_light.light_energy = 0.22

func SpawnCenterTableShellShowcase(shell_type : String):
	if shell_branch == null or shell_branch.shell == null or shell_branch.shell.mesh == null:
		return
	var mp_root = get_tree().root.get_node_or_null("mp_main")
	if mp_root == null:
		return
	var prev = mp_root.get_node_or_null("mp12_center_ejected_shell")
	if prev != null:
		prev.queue_free()

	var holder := Node3D.new()
	holder.name = "mp12_center_ejected_shell"
	mp_root.add_child(holder)

	var col = _get_shell_color(shell_type)
	var start_world := Vector3(0.0, 3.15, 0.0)
	if properties != null && properties.instance_root != null:
		var from_seat = GlobalVariables.GetSocketPointWorld(properties.socket_number, Vector3(7.5, 3.1, 0.0))
		start_world = from_seat.lerp(Vector3(0.0, 3.25, 0.0), 0.72)
	var land_world := Vector3(0.0, 1.85, 0.0)
	holder.global_position = start_world

	var shell_copy := MeshInstance3D.new()
	shell_copy.mesh = shell_branch.shell.mesh
	shell_copy.scale = Vector3.ONE * 2.25
	shell_copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var hull_mat := StandardMaterial3D.new()
	hull_mat.roughness = 0.78
	hull_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hull_mat.no_depth_test = true
	hull_mat.render_priority = 18
	hull_mat.albedo_color = Color(col.r, col.g, col.b, 0.96)
	hull_mat.emission_enabled = true
	hull_mat.emission = col
	hull_mat.emission_energy_multiplier = 0.18

	var cap_mat := StandardMaterial3D.new()
	cap_mat.roughness = 0.65
	cap_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cap_mat.no_depth_test = true
	cap_mat.render_priority = 18
	cap_mat.albedo_color = Color(0.56, 0.46, 0.22, 0.96)
	cap_mat.emission_enabled = true
	cap_mat.emission = Color(0.42, 0.34, 0.15)
	cap_mat.emission_energy_multiplier = 0.10

	if shell_copy.mesh.get_surface_count() > 0:
		shell_copy.set_surface_override_material(0, cap_mat)
	if shell_copy.mesh.get_surface_count() > 1:
		shell_copy.set_surface_override_material(1, hull_mat)
	shell_copy.rotation_degrees = Vector3(68.0, 25.0, 18.0)
	holder.add_child(shell_copy)

	var light := OmniLight3D.new()
	light.light_color = col
	light.omni_range = 3.8
	light.light_energy = 0.26
	holder.add_child(light)

	var lbl := Label3D.new()
	var is_ru := TranslationServer.get_locale() in ["RU", "UA"]
	var shell_word := ""
	if shell_type == "live":
		shell_word = "ГИЛЬЗА: БОЕВОЙ" if is_ru else "EJECTED: LIVE"
	else:
		shell_word = "ГИЛЬЗА: ХОЛОСТОЙ" if is_ru else "EJECTED: BLANK"
	lbl.text = "[ " + shell_word + " ]"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 19
	lbl.pixel_size = 0.0048
	lbl.font_size = 64
	lbl.modulate = col.lightened(0.10)
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.02, 0.02, 0.02, 0.95)
	if properties != null && properties.state_manager != null && properties.state_manager.nametag != null && properties.state_manager.nametag.font != null:
		lbl.font = properties.state_manager.nametag.font
	lbl.position = Vector3(0.0, 0.85, 0.0)
	holder.add_child(lbl)

	AnimateCenterShowcase(holder, shell_copy, hull_mat, cap_mat, lbl, light, start_world, land_world)

func AnimateCenterShowcase(holder : Node3D, shell_copy : MeshInstance3D, hull_mat : StandardMaterial3D, cap_mat : StandardMaterial3D, lbl : Label3D, light : OmniLight3D, start_pos : Vector3, end_pos : Vector3):
	var total_dur := 2.7
	var t := 0.0
	while t < total_dur && is_instance_valid(holder) && holder.is_inside_tree():
		var dt := get_process_delta_time()
		t += dt
		var drop_c := clampf(t / 0.52, 0.0, 1.0)
		var arc_y := sin(drop_c * PI) * 0.85
		holder.global_position = start_pos.lerp(end_pos, ease(drop_c, 0.45)) + Vector3(0.0, arc_y, 0.0)
		if drop_c < 1.0:
			shell_copy.rotation_degrees += Vector3(240.0 * dt, 310.0 * dt, 140.0 * dt)
		else:
			shell_copy.rotation_degrees = shell_copy.rotation_degrees.lerp(Vector3(90.0, shell_copy.rotation_degrees.y + 38.0 * dt, 0.0), clampf(dt * 8.0, 0.0, 1.0))
		if t > 2.0:
			var alpha := clampf(1.0 - ((t - 2.0) / 0.7), 0.0, 1.0)
			hull_mat.albedo_color.a = alpha
			cap_mat.albedo_color.a = alpha
			lbl.modulate.a = alpha
			lbl.outline_modulate.a = alpha
			light.light_energy = 0.26 * alpha
		await get_tree().process_frame
	if is_instance_valid(holder):
		holder.queue_free()

func FadeOutShell():
	if eject_light != null:
		eject_light.light_energy = 0.0
	animator_fade_out.play("fade out")
