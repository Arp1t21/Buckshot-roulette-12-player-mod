extends RefCounted

const SEAT_ACCENT_PALETTE = [
	Color(0.42, 0.72, 0.56),
	Color(0.46, 0.64, 0.82),
	Color(0.78, 0.62, 0.40),
	Color(0.70, 0.48, 0.74),
	Color(0.44, 0.74, 0.74),
	Color(0.80, 0.50, 0.48),
	Color(0.64, 0.74, 0.44),
	Color(0.56, 0.56, 0.82),
	Color(0.78, 0.68, 0.48),
	Color(0.48, 0.76, 0.64),
	Color(0.76, 0.52, 0.64),
	Color(0.58, 0.70, 0.78),
]

static func _make_box(parent : Node3D, box_size : Vector3, pos : Vector3, mat : Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
	return mi

static func build_player_desk_zone(instance_root : Node3D, properties : Node, total_slots : int) -> void:
	if instance_root == null or properties == null:
		return
	var existing = instance_root.get_node_or_null("mp12_desk_zone")
	if existing != null:
		existing.queue_free()
	if total_slots <= 4:
		return

	var root := Node3D.new()
	root.name = "mp12_desk_zone"
	instance_root.add_child(root)

	var is_local : bool = bool(properties.is_active)
	var sock : int = int(properties.socket_number)
	var accent : Color = Color(0.52, 0.95, 0.62) if is_local else SEAT_ACCENT_PALETTE[posmod(sock, SEAT_ACCENT_PALETTE.size())]

	var mat_pad := StandardMaterial3D.new()
	mat_pad.albedo_color = Color(0.075, 0.09, 0.085) if is_local else Color(0.065, 0.072, 0.075)
	mat_pad.roughness = 0.92
	mat_pad.metallic = 0.08

	var mat_border := StandardMaterial3D.new()
	mat_border.albedo_color = accent.darkened(0.12)
	mat_border.emission_enabled = true
	mat_border.emission = accent
	mat_border.emission_energy_multiplier = 0.55 if is_local else 0.28
	mat_border.roughness = 0.55

	var mat_grid := StandardMaterial3D.new()
	mat_grid.albedo_color = accent.lerp(Color(0.75, 0.78, 0.75), 0.45)
	mat_grid.emission_enabled = true
	mat_grid.emission = accent
	mat_grid.emission_energy_multiplier = 0.22 if is_local else 0.12
	mat_grid.roughness = 0.7

	# Tabletop surface sits right at y ~ 0.124 in user_instance local coordinates
	var y_pad := 0.118
	var y_line := 0.125

	# Left bank (slots 0, 1, 4, 5: z in [+1.60 .. +6.36], x in [4.72 .. 10.32])
	# Right bank (slots 2, 3, 6, 7: z in [-6.36 .. -1.60], x in [4.72 .. 10.32])
	for side_sign in [1.0, -1.0]:
		var cz : float = 3.98 * side_sign
		var cx : float = 7.52
		var sx : float = 5.60
		var sz : float = 4.76
		_make_box(root, Vector3(sx, 0.010, sz), Vector3(cx, y_pad, cz), mat_pad)

		# Outer border around this 2x2 bank
		var bt := 0.075
		_make_box(root, Vector3(sx + bt, 0.013, bt), Vector3(cx, y_line, cz + sz * 0.5), mat_border)
		_make_box(root, Vector3(sx + bt, 0.013, bt), Vector3(cx, y_line, cz - sz * 0.5), mat_border)
		_make_box(root, Vector3(bt, 0.013, sz + bt), Vector3(cx - sx * 0.5, y_line, cz), mat_border)
		_make_box(root, Vector3(bt, 0.013, sz + bt), Vector3(cx + sx * 0.5, y_line, cz), mat_border)

		# Inner 2x2 cross divider separating the 4 item slots
		_make_box(root, Vector3(sx - 0.16, 0.011, 0.045), Vector3(cx, y_line, cz), mat_grid)
		_make_box(root, Vector3(0.045, 0.011, sz - 0.16), Vector3(cx, y_line, cz), mat_grid)

	# Dark recessed screen well right beneath the raised flat health display (so diagonal seats without a table hole have a crisp black screen cavity!)
	var mat_screen_well := StandardMaterial3D.new()
	mat_screen_well.albedo_color = Color(0.012, 0.014, 0.012)
	mat_screen_well.roughness = 0.96
	_make_box(root, Vector3(2.10, 0.014, 2.55), Vector3(7.79, 0.128, 0.0), mat_screen_well)

	# Connecting front bar linking this player's left & right item banks right behind their health pit
	_make_box(root, Vector3(0.62, 0.010, 3.24), Vector3(10.01, y_pad, 0.0), mat_pad)
	_make_box(root, Vector3(0.075, 0.013, 3.28), Vector3(10.32, y_line, 0.0), mat_border)

	# Flat stencil label on the connecting bar so item ownership is unmistakable even from top-down Adrenaline view
	var lbl := Label3D.new()
	var is_ru := TranslationServer.get_locale() in ["RU", "UA"]
	var raw_name := str(properties.user_name).replace("[BOT] ", "")
	if is_local:
		lbl.text = ("ВАШ СТОЛ" if is_ru else "YOUR DESK")
	else:
		lbl.text = raw_name.left(12).to_upper()
	lbl.pixel_size = 0.0042
	lbl.font_size = 64
	lbl.modulate = accent.lightened(0.28)
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.02, 0.02, 0.02, 0.92)
	if properties.state_manager != null && properties.state_manager.nametag != null && properties.state_manager.nametag.font != null:
		lbl.font = properties.state_manager.nametag.font
	lbl.position = Vector3(10.00, 0.132, 0.0)
	lbl.rotation_degrees = Vector3(-90.0, 90.0, 0.0)
	root.add_child(lbl)
