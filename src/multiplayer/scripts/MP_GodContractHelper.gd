extends RefCounted

const ITEM_ID : int = 11

static func _get_cache() -> Dictionary:
	if not Engine.has_meta("mp12_god_contract_cache"):
		Engine.set_meta("mp12_god_contract_cache", {})
	return Engine.get_meta("mp12_god_contract_cache")

static func get_contract_face_material() -> StandardMaterial3D:
	var cache := _get_cache()
	if cache.has("face_mat") && cache["face_mat"] != null:
		return cache["face_mat"]
	var mat := StandardMaterial3D.new()
	var tex : Texture2D = load("res://misc/release form bloody god.png")
	if tex != null:
		mat.albedo_texture = tex
	mat.albedo_color = Color(0.96, 0.93, 0.88, 1.0)
	var norm : Texture2D = load("res://models/backroom blockout5/backroom blockout6_paper normal map.png")
	if norm != null:
		mat.normal_enabled = true
		mat.normal_texture = norm
		mat.normal_scale = 0.55
	mat.roughness = 0.88
	mat.metallic = 0.02
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color(0.26, 0.14, 0.10)
	mat.emission_energy_multiplier = 0.25
	cache["face_mat"] = mat
	return mat

static func get_contract_paper_edge_material() -> StandardMaterial3D:
	var cache := _get_cache()
	if cache.has("edge_mat") && cache["edge_mat"] != null:
		return cache["edge_mat"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.74, 0.68, 0.58)
	mat.roughness = 0.92
	cache["edge_mat"] = mat
	return mat

static func make_contract_visual_mesh_node(node_name : String = "mesh_god_contract") -> MeshInstance3D:
	var base := MeshInstance3D.new()
	base.name = node_name
	var sheet := BoxMesh.new()
	sheet.size = Vector3(1.80, 0.032, 1.39)
	base.mesh = sheet
	base.material_override = get_contract_paper_edge_material()

	var top_page := MeshInstance3D.new()
	top_page.name = "god_page_surface"
	var qm := QuadMesh.new()
	qm.size = Vector2(1.37, 1.78)
	top_page.mesh = qm
	top_page.material_override = get_contract_face_material()
	top_page.position = Vector3(0.0, 0.018, 0.0)
	top_page.rotation_degrees = Vector3(-90.0, 90.0, 0.0)
	base.add_child(top_page)

	var bot_page := MeshInstance3D.new()
	bot_page.name = "god_page_underside"
	bot_page.mesh = qm
	bot_page.material_override = get_contract_face_material()
	bot_page.position = Vector3(0.0, -0.018, 0.0)
	bot_page.rotation_degrees = Vector3(90.0, -90.0, 0.0)
	base.add_child(bot_page)
	return base

static func get_contract_packed_scene() -> PackedScene:
	var cache := _get_cache()
	if cache.has("packed_scene") && cache["packed_scene"] != null:
		return cache["packed_scene"]

	var cig_scene : PackedScene = load("res://multiplayer/instances/item instances/mp_item_cigarettes.tscn")
	if cig_scene == null:
		return null
	var root : Node3D = cig_scene.instantiate()
	root.name = "item parent_god contract"
	root.position = Vector3(0.0, 0.04, 0.0)

	var pickup_ind = root.get_child(0)
	var branch = root.get_child(1)
	branch.item_id = ITEM_ID
	branch.itemName = "god contract"
	branch.which_hand_to_grab_with = "L"
	branch.has_secondary_interaction = false

	pickup_ind.itemName = "GOD'S CONTRACT"
	pickup_ind.itemDescription = "REVIVES BEARER ON DEATH + TARGET IMMUNITY."

	var old_mesh = root.get_node_or_null("mesh_cigarettes") as MeshInstance3D
	if old_mesh != null:
		var sheet := BoxMesh.new()
		sheet.size = Vector3(1.80, 0.032, 1.39)
		old_mesh.mesh = sheet
		old_mesh.material_override = get_contract_paper_edge_material()

		var qm := QuadMesh.new()
		qm.size = Vector2(1.37, 1.78)

		var top_page := MeshInstance3D.new()
		top_page.name = "god_page_surface"
		top_page.mesh = qm
		top_page.material_override = get_contract_face_material()
		top_page.position = Vector3(0.0, 0.018, 0.0)
		top_page.rotation_degrees = Vector3(-90.0, 90.0, 0.0)
		old_mesh.add_child(top_page)
		top_page.owner = root

		var bot_page := MeshInstance3D.new()
		bot_page.name = "god_page_underside"
		bot_page.mesh = qm
		bot_page.material_override = get_contract_face_material()
		bot_page.position = Vector3(0.0, -0.018, 0.0)
		bot_page.rotation_degrees = Vector3(90.0, -90.0, 0.0)
		old_mesh.add_child(bot_page)
		bot_page.owner = root

	var ps := PackedScene.new()
	ps.pack(root)
	root.free()
	cache["packed_scene"] = ps
	return ps

static func register_in_game_state(game_state : Node) -> void:
	if game_state == null:
		return
	for existing in game_state.MAIN_item_resource_array:
		if existing != null && existing.id == ITEM_ID:
			return
	var template_res : MP_ItemResource = null
	for r in game_state.MAIN_item_resource_array:
		if r != null && r.id == 4:
			template_res = r
			break
	if template_res == null && !game_state.MAIN_item_resource_array.is_empty():
		template_res = game_state.MAIN_item_resource_array[0]
	if template_res == null:
		return

	var res : MP_ItemResource = template_res.duplicate(true)
	res.id = ITEM_ID
	res.name = "god contract"
	res.instance = get_contract_packed_scene()
	res.distribution_enabled = GlobalVariables.active_god_contract_enabled
	res.max_amount_on_table = 1
	res.max_amount_on_table_global = 3
	var punch_sfx : AudioStream = load("res://audio/signature machine letter punch.ogg")
	if punch_sfx != null:
		res.sound_initial_interaction_fp = punch_sfx
		res.sound_initial_interaction_tp = punch_sfx
	# Flatten grid resting height so the paper contract lies flush on the desk pad
	var adjusted_positions : Array[Vector3] = []
	for p in res.pos_grid_offset_array_local:
		adjusted_positions.append(Vector3(p.x, 0.145, p.z))
	res.pos_grid_offset_array_local = adjusted_positions
	# Tailored briefcase pull & hover pose so the bloody contract faces the player cleanly while picking a desk slot
	res.pos_in_briefcase_local = Vector3(8.95, -0.45, -0.15)
	res.rot_in_briefcase_local = Vector3(0.0, 0.0, -162.0)
	res.pos_out_briefcase_local = Vector3(8.95, 3.05, -0.15)
	res.rot_out_briefcase_local = Vector3(-5.0, 4.0, -34.0)
	game_state.MAIN_item_resource_array.append(res)

static func ensure_user_item_slot_11(properties : Node) -> void:
	if properties == null:
		return
	if properties.user_item_array_hand_L.size() <= ITEM_ID && properties.user_item_array_hand_L.size() > 4:
		var hand_l_ref : Node3D = properties.user_item_array_hand_L[4]
		var hand_r_ref : Node3D = properties.user_item_array_hand_R[4]
		var mesh_l_ref : Node3D = properties.user_item_array_mesh_L[4]
		var mesh_r_ref : Node3D = properties.user_item_array_mesh_R[4]

		var mesh_l_contract := make_contract_visual_mesh_node("mesh_god_contract_hand_L")
		mesh_l_contract.scale = Vector3.ONE * 0.55
		mesh_l_contract.visible = false
		if mesh_l_ref != null && mesh_l_ref.get_parent() != null:
			mesh_l_ref.get_parent().add_child(mesh_l_contract)
			mesh_l_contract.transform = mesh_l_ref.transform
			mesh_l_contract.scale = Vector3.ONE * 0.55

		var mesh_r_contract := make_contract_visual_mesh_node("mesh_god_contract_hand_R")
		mesh_r_contract.scale = Vector3.ONE * 0.55
		mesh_r_contract.visible = false
		if mesh_r_ref != null && mesh_r_ref.get_parent() != null:
			mesh_r_ref.get_parent().add_child(mesh_r_contract)
			mesh_r_contract.transform = mesh_r_ref.transform
			mesh_r_contract.scale = Vector3.ONE * 0.55

		while properties.user_item_array_hand_L.size() <= ITEM_ID:
			properties.user_item_array_hand_L.append(hand_l_ref)
		while properties.user_item_array_hand_R.size() <= ITEM_ID:
			properties.user_item_array_hand_R.append(hand_r_ref)
		while properties.user_item_array_mesh_L.size() <= ITEM_ID:
			properties.user_item_array_mesh_L.append(mesh_l_contract)
		while properties.user_item_array_mesh_R.size() <= ITEM_ID:
			properties.user_item_array_mesh_R.append(mesh_r_contract)
		properties.user_item_array_mesh_L[ITEM_ID] = mesh_l_contract
		properties.user_item_array_mesh_R[ITEM_ID] = mesh_r_contract
		while properties.user_item_array_offset_y.size() <= ITEM_ID:
			properties.user_item_array_offset_y.append(0.624)

	var has_user_res := false
	for ur in properties.user_item_resource_array:
		if ur != null && ur.id == ITEM_ID:
			has_user_res = true
			break
	if !has_user_res && !properties.user_item_resource_array.is_empty():
		var ref_ur : MP_ItemResource_User = null
		for ur in properties.user_item_resource_array:
			if ur != null && ur.id == 4:
				ref_ur = ur
				break
		if ref_ur == null:
			ref_ur = properties.user_item_resource_array[0]
		if ref_ur != null:
			var dup_ur : MP_ItemResource_User = ref_ur.duplicate(true)
			dup_ur.id = ITEM_ID
			properties.user_item_resource_array.append(dup_ur)

static func spawn_contract_into_player_slot(properties : Node, slot_index : int) -> bool:
	if properties == null or slot_index < 0 or slot_index >= 8:
		return false
	var gs = properties.intermediary.game_state
	var contract_res : MP_ItemResource = null
	for r in gs.MAIN_item_resource_array:
		if r != null && r.id == ITEM_ID:
			contract_res = r
			break
	if contract_res == null or contract_res.instance == null:
		return false
	var inst : Node3D = contract_res.instance.instantiate()
	properties.item_manager.item_spawn_parent_local.add_child(inst)
	inst.transform.origin = contract_res.pos_grid_offset_array_local[slot_index]
	inst.rotation_degrees = contract_res.rot_grid_offset_array_local[slot_index]
	inst.get_child(1).local_grid_index = slot_index
	inst.get_child(1).socket_number = properties.socket_number
	properties.user_inventory[slot_index] = {
		"item_id": ITEM_ID,
		"item_local_grid_index": slot_index,
	}
	properties.user_inventory_instance_array[slot_index] = inst
	properties.user_inventory_count_by_item_id[ITEM_ID] += 1
	gs.global_item_count_on_table_by_id[ITEM_ID] += 1
	gs.Global_AddItemToInventory(properties.socket_number, inst, ITEM_ID, slot_index)
	return true

static func try_trigger_death_revival(victim : Node) -> bool:
	if victim == null or victim.intermediary == null or victim.intermediary.game_state == null:
		return false
	var gs = victim.intermediary.game_state
	gs.EnsureSocketInventoryExists(victim.socket_number)
	var sock_inv : Array = gs.MAIN_inventory_by_socket[victim.socket_number]
	var found_slot : int = -1
	for s_idx in range(sock_inv.size()):
		if sock_inv[s_idx] != {} && int(sock_inv[s_idx].get("item_id", -1)) == ITEM_ID:
			found_slot = s_idx
			break
	if found_slot == -1:
		for s_idx in range(victim.user_inventory.size()):
			if victim.user_inventory[s_idx] != {} && int(victim.user_inventory[s_idx].get("item_id", -1)) == ITEM_ID:
				found_slot = s_idx
				break
	if found_slot == -1:
		return false

	# Consume the contract mesh & inventory entry
	var contract_node : Node3D = null
	if sock_inv[found_slot] != {} && sock_inv[found_slot].has("item_instance"):
		contract_node = sock_inv[found_slot].item_instance
	elif found_slot < victim.user_inventory_instance_array.size():
		contract_node = victim.user_inventory_instance_array[found_slot]

	gs.Global_RemoveItemFromInventory(victim.socket_number, found_slot)
	victim.user_inventory[found_slot] = {}
	victim.user_inventory_instance_array[found_slot] = null

	if contract_node != null && is_instance_valid(contract_node):
		_play_contract_revival_vfx(victim, contract_node.global_position)
		contract_node.queue_free()
	else:
		_play_contract_revival_vfx(victim, GlobalVariables.GetSocketPointWorld(victim.socket_number, Vector3(8.5, 1.2, 0.0)))

	# Revive player with 1 charge & grant N-turn shotgun target immunity!
	victim.health_current = 1
	var imm_turns : int = maxi(0, GlobalVariables.active_god_contract_immunity_turns)
	gs.GrantGodContractImmunity(victim.socket_number, imm_turns)
	return true

static func _play_contract_revival_vfx(victim : Node, world_pos : Vector3) -> void:
	var tree := victim.get_tree()
	if tree == null:
		return
	var mp_root = tree.root.get_node_or_null("mp_main")
	if mp_root == null:
		return

	var sfx := AudioStreamPlayer.new()
	var god_audio : AudioStream = load("res://audio/god.ogg")
	if god_audio == null:
		god_audio = load("res://audio/signature machine letter punch.ogg")
	if god_audio != null:
		sfx.stream = god_audio
		sfx.volume_db = -2.0
		mp_root.add_child(sfx)
		sfx.play()
		sfx.finished.connect(sfx.queue_free)

	var fx_root := Node3D.new()
	fx_root.name = "mp12_god_revival_fx"
	mp_root.add_child(fx_root)
	fx_root.global_position = world_pos + Vector3(0.0, 1.35, 0.0)

	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.85, 0.38)
	flash.omni_range = 14.0
	flash.light_energy = 5.0
	fx_root.add_child(flash)

	var banner := Label3D.new()
	var is_ru := TranslationServer.get_locale() in ["RU", "UA"]
	var imm := maxi(0, GlobalVariables.active_god_contract_immunity_turns)
	if is_ru:
		banner.text = "КОНТРАКТ БОГА: ВОСКРЕШЕНИЕ!\n[ИММУНИТЕТ: " + str(imm) + " ХОД.]"
	else:
		banner.text = "GOD'S CONTRACT: REVIVED!\n[IMMUNE: " + str(imm) + " TURNS]"
	banner.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	banner.no_depth_test = true
	banner.render_priority = 22
	banner.pixel_size = 0.0054
	banner.font_size = 64
	banner.modulate = Color(1.0, 0.90, 0.42, 1.0)
	banner.outline_size = 10
	banner.outline_modulate = Color(0.08, 0.02, 0.02, 0.96)
	if victim.state_manager != null && victim.state_manager.nametag != null && victim.state_manager.nametag.font != null:
		banner.font = victim.state_manager.nametag.font
	fx_root.add_child(banner)

	var t := 0.0
	while t < 2.8 && is_instance_valid(fx_root) && fx_root.is_inside_tree():
		var dt := victim.get_process_delta_time()
		t += dt
		fx_root.global_position.y += 0.55 * dt
		var alpha := clampf(1.0 - maxf(0.0, t - 1.8), 0.0, 1.0)
		banner.modulate.a = alpha
		banner.outline_modulate.a = alpha
		flash.light_energy = 5.0 * clampf(1.0 - (t / 1.4), 0.0, 1.0)
		await tree.process_frame
	if is_instance_valid(fx_root):
		fx_root.queue_free()

static func set_item_colliders_enabled(item_node : Node, enabled : bool) -> void:
	if item_node == null or !is_instance_valid(item_node):
		return
	for ch in item_node.get_children():
		if ch is CollisionShape3D:
			(ch as CollisionShape3D).disabled = !enabled
		set_item_colliders_enabled(ch, enabled)

static func _nearest_rot(from_rot : Vector3, to_rot : Vector3) -> Vector3:
	return Vector3(
		from_rot.x + wrapf(to_rot.x - from_rot.x, -180.0, 180.0),
		from_rot.y + wrapf(to_rot.y - from_rot.y, -180.0, 180.0),
		from_rot.z + wrapf(to_rot.z - from_rot.z, -180.0, 180.0))

static func _get_spook_state(properties : Node) -> Dictionary:
	if !properties.has_meta("mp12_god_spook_state"):
		properties.set_meta("mp12_god_spook_state", {
			"token": 0,
			"speaker": null,
			"light": null,
			"muted_music": false,
		})
	return properties.get_meta("mp12_god_spook_state")

static func _cleanup_spook_audio_and_light(properties : Node, state : Dictionary) -> void:
	var spk = state.get("speaker", null)
	if spk != null && is_instance_valid(spk):
		spk.stop()
		spk.queue_free()
	state["speaker"] = null
	var lgt = state.get("light", null)
	if lgt != null && is_instance_valid(lgt):
		lgt.queue_free()
	state["light"] = null
	if bool(state.get("muted_music", false)):
		state["muted_music"] = false
		if properties != null && is_instance_valid(properties) && properties.intermediary != null:
			var mm = properties.intermediary.music_manager
			if mm != null && mm.speakerController_music != null:
				mm.speakerController_music.FadeIn()

static func cancel_spook_reveal(properties : Node) -> void:
	if properties == null or !is_instance_valid(properties):
		return
	var state := _get_spook_state(properties)
	state["token"] = int(state.get("token", 0)) + 1
	_cleanup_spook_audio_and_light(properties, state)

# Reproduces the singleplayer GrabSpook ("grab form") reveal animation (music cut, pitched-down god.ogg drone,
# close-up rise into camera, creepy twitch, silent hold), then instead of putting it back into the box,
# smoothly settles the contract into the held-above-desk placement pose so the player can place it anywhere.
static func play_spook_reveal_and_hold(properties : Node, item_inst : Node3D, res : MP_ItemResource, from_briefcase : bool) -> bool:
	if properties == null or !is_instance_valid(properties) or item_inst == null or !is_instance_valid(item_inst) or res == null:
		return false
	var tree := properties.get_tree()
	if tree == null:
		return false

	cancel_spook_reveal(properties)
	var state := _get_spook_state(properties)
	var my_token : int = int(state.get("token", 0)) + 1
	state["token"] = my_token

	set_item_colliders_enabled(item_inst, false)
	if item_inst.get_child_count() > 0 && item_inst.get_child(0) is MP_PickupIndicator:
		var pi : MP_PickupIndicator = item_inst.get_child(0)
		pi.lerpEnabled = false
		pi.SnapToMin()
	if item_inst.get_child_count() > 2 && item_inst.get_child(2) is MP_SeparateLerp:
		(item_inst.get_child(2) as MP_SeparateLerp).StopLerp()

	# Cut background music dead silent & play singleplayer god.ogg drone (pitch 0.30, volume +5.01 dB)
	if properties.intermediary != null && properties.intermediary.music_manager != null:
		var mm = properties.intermediary.music_manager
		if mm.speaker_music != null && mm.speaker_music.playing && mm.speakerController_music != null:
			mm.speakerController_music.SnapVolume(false)
			state["muted_music"] = true

	var god_stream : AudioStream = load("res://audio/god.ogg")
	if god_stream != null:
		var spk := AudioStreamPlayer.new()
		spk.name = "mp12_speaker_god_spook"
		spk.stream = god_stream
		spk.volume_db = 5.01
		spk.pitch_scale = 0.30
		spk.bus = "Master"
		properties.add_child(spk)
		spk.play()
		state["speaker"] = spk

	var face_pos := Vector3(10.55, 5.58, -0.05)
	var face_rot := Vector3(0.0, 0.0, -32.0)
	var face_scale := Vector3(1.85, 1.85, 1.85)
	var twitch_rot := Vector3(11.5, 11.0, -29.5)
	var mid_pos := Vector3(9.32, 2.65, -0.18)
	var mid_scale := Vector3(1.38, 1.38, 1.38)
	var hold_pos : Vector3 = res.pos_out_briefcase_local
	var hold_rot : Vector3 = res.rot_out_briefcase_local
	var hold_scale := Vector3.ONE

	# Gentle reading fill light so the bloody contract & GOD signature stay readable at any of the 12 outer seats
	var fill_light : OmniLight3D = null
	if item_inst.get_parent() is Node3D:
		fill_light = OmniLight3D.new()
		fill_light.name = "mp12_god_spook_light"
		fill_light.light_color = Color(0.95, 0.90, 0.84)
		fill_light.omni_range = 4.5
		fill_light.light_energy = 0.0
		fill_light.position = face_pos + Vector3(1.15, 1.35, 0.0)
		item_inst.get_parent().add_child(fill_light)
		state["light"] = fill_light

	var start_pos : Vector3
	var start_rot : Vector3
	var start_scale : Vector3
	var mid_rot : Vector3
	if from_briefcase:
		start_pos = res.pos_in_briefcase_local
		start_rot = res.rot_in_briefcase_local
		start_scale = Vector3(0.92, 0.92, 0.92)
		mid_rot = Vector3(-8.0, 10.0, -142.0)
		item_inst.transform.origin = start_pos
		item_inst.rotation_degrees = start_rot
		item_inst.scale = start_scale
	else:
		start_pos = item_inst.transform.origin
		start_rot = item_inst.rotation_degrees
		start_scale = item_inst.scale
		mid_rot = _nearest_rot(start_rot, Vector3(-6.0, 8.0, -78.0))
		face_rot = _nearest_rot(mid_rot, face_rot)
		twitch_rot = Vector3(face_rot.x + 11.5, face_rot.y + 11.0, face_rot.z + 2.5)
		hold_rot = _nearest_rot(face_rot, hold_rot)

	const T_MID := 0.30
	const T_FACE := 0.65
	const T_TWITCH_PEAK := 0.70
	const T_TWITCH_END := 0.80
	const T_HOLD_END := 2.65
	const T_SETTLE_END := 3.10

	var t := 0.0
	var restored_audio := false
	while t < T_SETTLE_END:
		if !is_instance_valid(properties) or !properties.is_inside_tree() or !is_instance_valid(item_inst):
			_cleanup_spook_audio_and_light(properties, state)
			return false
		if int(state.get("token", 0)) != my_token:
			return false

		var dt : float = minf(properties.get_process_delta_time(), 0.04 * maxf(1.0, Engine.time_scale))
		t += dt

		if t < T_MID:
			var c := clampf(t / T_MID, 0.0, 1.0)
			var ec := ease(c, 0.65)
			item_inst.transform.origin = start_pos.lerp(mid_pos, ec)
			item_inst.rotation_degrees = start_rot.lerp(mid_rot, ec)
			item_inst.scale = start_scale.lerp(mid_scale, ec)
			if fill_light != null && is_instance_valid(fill_light):
				fill_light.light_energy = 0.14 * ec
		elif t < T_FACE:
			var c := clampf((t - T_MID) / (T_FACE - T_MID), 0.0, 1.0)
			var ec := ease(c, 0.55)
			item_inst.transform.origin = mid_pos.lerp(face_pos, ec)
			item_inst.rotation_degrees = mid_rot.lerp(face_rot, ec)
			item_inst.scale = mid_scale.lerp(face_scale, ec)
			if fill_light != null && is_instance_valid(fill_light):
				fill_light.light_energy = lerpf(0.14, 0.42, ec)
		elif t < T_TWITCH_PEAK:
			var c := clampf((t - T_FACE) / (T_TWITCH_PEAK - T_FACE), 0.0, 1.0)
			item_inst.transform.origin = face_pos
			item_inst.rotation_degrees = face_rot.lerp(twitch_rot, c)
			item_inst.scale = face_scale
		elif t < T_TWITCH_END:
			var c := clampf((t - T_TWITCH_PEAK) / (T_TWITCH_END - T_TWITCH_PEAK), 0.0, 1.0)
			item_inst.transform.origin = face_pos
			item_inst.rotation_degrees = twitch_rot.lerp(face_rot, c)
			item_inst.scale = face_scale
		elif t < T_HOLD_END:
			item_inst.transform.origin = face_pos
			item_inst.rotation_degrees = face_rot
			item_inst.scale = face_scale
		else:
			if !restored_audio:
				restored_audio = true
				var spk_done = state.get("speaker", null)
				if spk_done != null && is_instance_valid(spk_done):
					spk_done.stop()
					spk_done.queue_free()
				state["speaker"] = null
				if bool(state.get("muted_music", false)):
					state["muted_music"] = false
					if properties.intermediary != null && properties.intermediary.music_manager != null && properties.intermediary.music_manager.speakerController_music != null:
						properties.intermediary.music_manager.speakerController_music.FadeIn()
				if properties.item_manager != null:
					properties.item_manager.PlayItemPullSound_FirstPerson()
			var c := clampf((t - T_HOLD_END) / (T_SETTLE_END - T_HOLD_END), 0.0, 1.0)
			var ec := ease(c, -2.0)
			item_inst.transform.origin = face_pos.lerp(hold_pos, ec)
			item_inst.rotation_degrees = face_rot.lerp(hold_rot, ec)
			item_inst.scale = face_scale.lerp(hold_scale, ec)
			if fill_light != null && is_instance_valid(fill_light):
				fill_light.light_energy = 0.42 * (1.0 - ec)

		await tree.process_frame

	if !is_instance_valid(properties) or int(state.get("token", 0)) != my_token or !is_instance_valid(item_inst):
		_cleanup_spook_audio_and_light(properties, state)
		return false

	_cleanup_spook_audio_and_light(properties, state)
	item_inst.transform.origin = hold_pos
	item_inst.rotation_degrees = hold_rot
	item_inst.scale = hold_scale
	return true
