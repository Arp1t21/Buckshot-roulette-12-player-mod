class_name MP_ItemInteraction extends Node

const GodContractHelper = preload("res://multiplayer/scripts/MP_GodContractHelper.gd")

@export var properties : MP_UserInstanceProperties
@export var pos_pickup_item : Node3D
@export var hands : MP_HandManager

@export var animator_items_firstperson : AnimationPlayer
@export var animator_items_thirdperson : AnimationPlayer
@export var shotgun : MP_ShotgunInteraction
@export var shell_branch_inspection : MP_ShellBranch
@export var jammer : MP_Jammer

var active_item_parent : Node3D
var active_pickup_indicator : MP_PickupIndicator
var active_interaction_branch : MP_InteractionBranch
var active_separate_lerp : MP_SeparateLerp
var active_id : int
var active_item_has_secondary_interaction : bool

# God's Contract stolen via Adrenaline: held like a briefcase item, then placed on any free desk slot
var contract_place_pending : bool = false
var contract_place_packet : Dictionary = {}
var contract_held_instance : Node3D = null
var contract_place_token : int = 0
const CONTRACT_PLACE_PACKET_REQUEST_ID : int = 92
const CONTRACT_PLACE_PACKET_ID : int = 93
const CONTRACT_PLACE_HUMAN_TIMEOUT : float = 20.0

var debug_index = -1
func _unhandled_input(event):
	if GlobalVariables.mp_debugging:
		if event.is_action_pressed("8") && properties.socket_number == properties.intermediary.game_state.MAIN_active_current_turn_socket:
			debug_index += 1
			InteractWithItemRequest(properties.user_inventory_instance_array[debug_index])

func InteractWithItemRequest(item_object_parent : Node3D, stealing_item : bool = false):
	properties.permissions.SetMainPermission(false)
	GetItemVariables(item_object_parent)
	var packet = {
		"packet category": "MP_PacketVerification",
		"packet alias": "interact with item request",
		"sent_from": "client",
		"packet_id": 22,
		"item_socket_number": active_interaction_branch.socket_number,
		"local_grid_index": active_interaction_branch.local_grid_index,
		"item_id": active_id,
		"stealing_item": stealing_item,
		"sent_from_socket": properties.socket_number,
	}
	properties.intermediary.packets.send_p2p_packet_directly_to_host(GlobalSteam.STEAM_ID, packet)
	if GlobalVariables.mp_debugging: properties.intermediary.packets.PipeData(packet)

func RevertJammer():
	jammer.speaker_fp_jammer_bootup_idle.stop()
	jammer.speaker_tp_jammer_bootup_idle.stop()
	animator_items_firstperson.play("RESET")
	animator_items_thirdperson.play("RESET")

func InteractWIthItemRequest_Secondary(secondary_interaction_dictionary : Dictionary):
	var item_id = secondary_interaction_dictionary.values()[0]
	var packet = {
		"packet category": "MP_PacketVerification",
		"packet alias": "secondary item interaction request",
		"sent_from": "client",
		"packet_id": 24,
		"sent_from_socket": properties.socket_number,
		"item_id": secondary_interaction_dictionary.item_id,
		"has_exit_animation": false,
		"item_selected_socket_number": 0,
		"item_selected_local_grid_index": 0,
	}
	match item_id:
		3: #jammer
			packet.item_selected_socket_number = secondary_interaction_dictionary.item_selected_socket_number
			packet.has_exit_animation = true
		8: #adrenaline
			packet.item_selected_local_grid_index = secondary_interaction_dictionary.item_selected_local_grid_index
			packet.has_exit_animation = false
	properties.intermediary.packets.send_p2p_packet_directly_to_host(GlobalSteam.STEAM_ID, packet)
	if GlobalVariables.mp_debugging: properties.intermediary.packets.PipeData(packet)

func ReceivePacket_InteractWithItem(packet : Dictionary):
	if packet.socket_number == properties.socket_number:
		properties.has_turn = (packet.item_id == 8 or packet.item_id == 3)
		properties.intermediary.game_state.MAIN_phone_verbal_shell = packet.phone_verbal_shell
		properties.intermediary.game_state.MAIN_phone_verbal_index = packet.phone_verbal_index
		properties.intermediary.game_state.MAIN_shell_to_eject = packet.current_shell_in_chamber
		properties.is_interacting_with_item = true
		if packet.stealing_item:
			properties.intermediary.game_state.StopTimeoutForSocket("adrenaline", properties.socket_number)
		if properties.is_active: 
			InteractWithItem_FirstPerson(packet)
		else:
			InteractWithItem_ThirdPerson(packet)

func ReceivePacket_InteractWithItem_Secondary(packet : Dictionary):
	if packet.socket_number == properties.socket_number:
		properties.has_turn = false
		if packet.item_id == 3:
			properties.intermediary.game_state.StopTimeoutForSocket("jammer", properties.socket_number)
		if properties.is_active: 
			InteractWithItem_FirstPerson_Secondary(packet)
		else:
			InteractWithItem_ThirdPerson_Secondary(packet)

func InteractWithItem_FirstPerson(packet : Dictionary):
	properties.permissions.SetMainPermission(false)
	if packet.stealing_item:
		properties.SetAdrenalineControllerPrompts(false)
		properties.permissions.SetItemPermissions(false, true)
		properties.is_stealing_item = false
		properties.is_on_secondary_interaction = false
	var local_grid_index = packet.local_grid_index
	var item_object : Node3D = properties.intermediary.game_state.MAIN_inventory_by_socket[packet.item_socket_number][local_grid_index].item_instance
	var is_contract_steal : bool = packet.stealing_item && int(packet.item_id) == GlobalVariables.ITEM_ID_GOD_CONTRACT
	if is_contract_steal:
		_mark_contract_place_pending(packet)
	RemoveItemFromInventory(local_grid_index, packet.item_socket_number)
	GetItemVariables(item_object)
	ChangeGameStateWithItem(active_id, packet)
	if is_contract_steal:
		BeginStolenContractPlacement_FirstPerson(item_object)
		return
	if !packet.stealing_item:
		animator_items_firstperson.play("RESET")
	else:
		properties.intermediary.filter.PanLowPass_In()
		PanCameraBack()
	await(PickupItem(active_item_parent))
	match active_id:
		1, 2, 5:
			shotgun.SetShotgunVisible_Global(false)
			shotgun.SetShotgunVisible_Local(true)
		3:
			properties.cam.moving = false
	
	var active_stream : AudioStream
	for res in properties.intermediary.game_state.MAIN_item_resource_array:
		if res.id == active_id:
			active_stream = res.sound_initial_interaction_fp
	properties.item_manager.speaker_fp_initial_interaction.stream = active_stream
	properties.item_manager.speaker_fp_initial_interaction.play()

	if active_id == GlobalVariables.ITEM_ID_GOD_CONTRACT:
		# Manual use of your own contract simply burns it
		await get_tree().create_timer(0.35, false).timeout
		EndItemInteraction(packet)
		return
	
	var animation_name = "use item id " + str(active_id) + " first person"
	animator_items_firstperson.play(animation_name)
	if active_item_has_secondary_interaction: return
	await get_tree().create_timer(animator_items_firstperson.get_animation(animation_name).length, false).timeout
	match active_id:
		1, 2, 5:
			shotgun.SetShotgunVisible_Global(true)
			shotgun.SetShotgunVisible_Local(false)
	await get_tree().create_timer(.2, false).timeout
	EndItemInteraction(packet)

func InteractWithItem_ThirdPerson(packet : Dictionary):
	var local_grid_index = packet.local_grid_index
	var item_object : Node3D = properties.intermediary.game_state.MAIN_inventory_by_socket[packet.item_socket_number][local_grid_index].item_instance
	var is_contract_steal : bool = packet.stealing_item && int(packet.item_id) == GlobalVariables.ITEM_ID_GOD_CONTRACT
	if is_contract_steal:
		_mark_contract_place_pending(packet)
	if packet.stealing_item:
		properties.is_stealing_item = false
		properties.is_on_secondary_interaction = false
	RemoveItemFromInventory(local_grid_index, packet.item_socket_number)
	GetItemVariables(item_object)
	ChangeGameStateWithItem(active_id, packet)
	animator_items_thirdperson.play("RESET")
	await(hands.Hand_PickupItem(local_grid_index, active_id, active_interaction_branch.which_hand_to_grab_with, item_object))
	match active_id:
		1, 5:
			shotgun.SetShotgunVisible_Global(false)
			shotgun.SetShotgunVisible_Local(true)
		3:
			jammer.speaker_tp_jammer_bootup_idle.play()
	
	if active_id == GlobalVariables.ITEM_ID_GOD_CONTRACT && is_contract_steal:
		# Keep holding the stolen contract in hand until the thief chooses a free desk slot
		return

	var active_stream : AudioStream
	for res in properties.intermediary.game_state.MAIN_item_resource_array:
		if res.id == active_id:
			active_stream = res.sound_initial_interaction_tp
	properties.item_manager.speaker_tp_initial_interaction.stream = active_stream
	properties.item_manager.speaker_tp_initial_interaction.play()

	if active_id == GlobalVariables.ITEM_ID_GOD_CONTRACT:
		await get_tree().create_timer(0.35, false).timeout
		hands.ResetItemHands()
		await get_tree().create_timer(0.2, false).timeout
		EndItemInteraction(packet)
		return
	
	var animation_name = "use item id " + str(active_id) + " third person"
	animator_items_thirdperson.play(animation_name)
	if active_item_has_secondary_interaction && packet.item_id != 8:
		await get_tree().create_timer(animator_items_thirdperson.get_animation(animation_name).length, false).timeout
		var animation_name_idle = "use item id " + str(active_id) + " third person_secondary idle"
		animator_items_thirdperson.play(animation_name_idle)
		return
	await get_tree().create_timer(animator_items_thirdperson.get_animation(animation_name).length, false).timeout
	match active_id:
		1, 5:
			shotgun.SetShotgunVisible_Global(true)
			shotgun.SetShotgunVisible_Local(false)
	await get_tree().create_timer(.2, false).timeout
	EndItemInteraction(packet)

func InteractWithItem_FirstPerson_Secondary(packet : Dictionary):
	if packet.has_exit_animation:
		animator_items_firstperson.play("use item id " + str(packet.item_id) + " first person_secondary exit")
	match packet.item_id:
		3: #jammer
			properties.is_viewing_jammer = false
			var previous_camera_socket = properties.cam.activeSocket
			var property_to_jam : MP_UserInstanceProperties = properties.GetSocketProperties(packet.item_selected_socket_number)
			if property_to_jam != null:
				jammer.speaker_fp_jammer_bootup_idle.stop()
				properties.LookAtSocket(packet.item_selected_socket_number, false)
				await get_tree().create_timer(.4, false).timeout
				property_to_jam.jammer_manager.Jammer_Enable()
				await get_tree().create_timer(.4, false).timeout
				if !packet.ending_turn_after_item_use:
					properties.cam.RestoreSocket(previous_camera_socket)
				properties.jammer_manager.looping = false
			EndItemInteraction(packet)

func InteractWithItem_ThirdPerson_Secondary(packet : Dictionary):
	if packet.has_exit_animation:
		animator_items_thirdperson.play("use item id " + str(packet.item_id) + " third person_secondary exit")
	match packet.item_id:
		3: #jammer
			jammer.speaker_tp_jammer_bootup_idle.stop()
			properties.is_viewing_jammer = false
			var active_property : MP_UserInstanceProperties
			for property in properties.intermediary.instance_handler.instance_property_array:
				if property.is_active:
					active_property = property
					break
			var previous_camera_socket = active_property.cam.activeSocket if active_property != null else "home"
			var property_to_jam : MP_UserInstanceProperties = properties.GetSocketProperties(packet.item_selected_socket_number)
			if property_to_jam != null:
				if active_property != null:
					active_property.LookAtSocket(packet.item_selected_socket_number, false)
				await get_tree().create_timer(.4, false).timeout
				property_to_jam.jammer_manager.Jammer_Enable()
				await get_tree().create_timer(.4, false).timeout
				if !packet.ending_turn_after_item_use && active_property != null:
					active_property.cam.RestoreSocket(previous_camera_socket)
			EndItemInteraction(packet)

func EndItemInteraction(with_packet : Dictionary):
	if with_packet.item_id == 3:
		properties.is_on_secondary_interaction = false
	properties.is_interacting_with_item = false
	if with_packet.ending_turn_after_item_use:
		if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
			var shotgun_empty = properties.intermediary.game_state.MAIN_active_sequence_dict.sequence_in_shotgun.size() == 0
			properties.intermediary.roundManager.UserEndTurn_Packet(properties.socket_number, true, shotgun_empty, -1)
		return
	properties.has_turn = true
	if properties.is_active:
		properties.permissions.SetMainPermission(true)
		properties.SetTurnControllerPrompts(true)

func ReturnJammerAfterTimeout():
	properties.is_interacting_with_item = false
	properties.jammer_manager.looping = false
	if properties.is_active:
		jammer.speaker_fp_jammer_bootup_idle.stop()
		animator_items_firstperson.play("use item id 3 first person_secondary exit")
	else:
		jammer.speaker_tp_jammer_bootup_idle.stop()
		animator_items_thirdperson.play("use item id 3 third person_secondary exit")

func ChangeGameStateWithItem(_item_id : int, packet : Dictionary = {}):
	properties.stat_number_of_items_used += 1
	match active_id:
		2: #magnifying glass
			shell_branch_inspection.SetState_Inspecting(packet.current_shell_in_chamber)
		3: #jammer
			properties.is_viewing_jammer = true
			properties.is_on_secondary_interaction = true
			properties.intermediary.game_state.BeginTimeoutForSocket("jammer", properties.intermediary.game_state.MAIN_timeout_duration_jammer, properties.socket_number)
		4: #cigarettes
			properties.stat_number_of_cigarettes_smoked += 1
			if properties.health_current < properties.health_on_round_start:
				properties.health_current += 1
				await get_tree().create_timer(3.8, false).timeout
				properties.health_counter.healing_health = true
				properties.health_counter.UpdateDisplay()
		5: #beer
			shotgun.RemoveFirstShellFromSequence()
		8: #adrenaline
			await get_tree().create_timer(1.2, false).timeout
			properties.is_stealing_item = true
			properties.is_on_secondary_interaction = true
			properties.intermediary.game_state.BeginTimeoutForSocket("adrenaline", properties.intermediary.game_state.MAIN_timeout_duration_adrenaline, properties.socket_number)
			for property in properties.intermediary.instance_handler.instance_property_array:
				if property.socket_number != properties.socket_number:
					property.cam.BeginLerp("home", true)
		9: #inverter
			if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
				var shell_in_chamber = properties.intermediary.game_state.MAIN_active_sequence_dict.sequence_in_shotgun[0]
				properties.intermediary.game_state.MAIN_active_sequence_dict.sequence_in_shotgun[0] = "blank" if shell_in_chamber == "live" else "live"
		10: #indicator remote
			properties.intermediary.game_state.turn_order.FlipTurnOrder()

func RemoveItemFromInventory(at_local_grid_index : int, item_at_socket_number : int):
	for user_property in properties.intermediary.instance_handler.instance_property_array:
		if user_property.socket_number == item_at_socket_number:
			properties.intermediary.game_state.Global_RemoveItemFromInventory(user_property.socket_number, at_local_grid_index)
			user_property.user_inventory[at_local_grid_index] = {}
			user_property.user_inventory_instance_array[at_local_grid_index] = null
			return
	properties.intermediary.game_state.Global_RemoveItemFromInventory(item_at_socket_number, at_local_grid_index)

func PickupItem(item_object_parent : Node3D):
	var active_stream : AudioStream
	for res in properties.intermediary.game_state.MAIN_item_resource_array:
		if res.id == active_id:
			active_stream = res.sound_pick_up_fp
	properties.item_manager.speaker_fp_grab_item_on_table.stream = active_stream
	properties.item_manager.speaker_fp_grab_item_on_table.play()
	
	var pickup_duration = .6
	active_pickup_indicator.lerpEnabled = false
	var original_transform = item_object_parent.global_transform
	item_object_parent.get_parent().remove_child(item_object_parent)
	pos_pickup_item.get_parent().add_child(item_object_parent)
	item_object_parent.global_transform = original_transform
	active_separate_lerp.StartLerp(item_object_parent.transform.origin, pos_pickup_item.transform.origin, item_object_parent.rotation_degrees, pos_pickup_item.rotation_degrees, -2, pickup_duration)
	await get_tree().create_timer(pickup_duration, false).timeout
	active_item_parent.queue_free()

func GetItemVariables(item_object_parent : Node3D):
	active_item_parent = item_object_parent
	active_pickup_indicator = item_object_parent.get_child(0)
	active_interaction_branch = item_object_parent.get_child(1)
	active_separate_lerp = item_object_parent.get_child(2)
	active_id = active_interaction_branch.item_id
	active_item_has_secondary_interaction = active_interaction_branch.has_secondary_interaction

func TurnOrderSwapVisuals():
	for user_property in properties.intermediary.instance_handler.instance_property_array:
		if user_property.is_active:
			var previous_socket = user_property.cam.activeSocket
			user_property.cam.BeginLerp("tabletop centerpiece", true)
			await get_tree().create_timer(.6, false).timeout
			user_property.intermediary.game_state.turn_order.StartIndicator(user_property.intermediary.game_state.MAIN_active_turn_order)
			await get_tree().create_timer(1.2, false).timeout
			user_property.cam.RestoreSocket(previous_socket, true)

func _find_first_empty_slot() -> int:
	for idx in range(properties.user_inventory.size()):
		if properties.user_inventory[idx] == {}:
			return idx
	return -1

func _find_random_empty_slot() -> int:
	var free_slots := []
	for idx in range(properties.user_inventory.size()):
		if properties.user_inventory[idx] == {}:
			free_slots.append(idx)
	if free_slots.is_empty():
		return -1
	return free_slots[randi_range(0, free_slots.size() - 1)]

func _nearest_rot(from_rot : Vector3, to_rot : Vector3) -> Vector3:
	return Vector3(
		from_rot.x + wrapf(to_rot.x - from_rot.x, -180.0, 180.0),
		from_rot.y + wrapf(to_rot.y - from_rot.y, -180.0, 180.0),
		from_rot.z + wrapf(to_rot.z - from_rot.z, -180.0, 180.0))

func _get_contract_resource() -> MP_ItemResource:
	for r in properties.intermediary.game_state.MAIN_item_resource_array:
		if r != null && r.id == GlobalVariables.ITEM_ID_GOD_CONTRACT:
			return r
	return null

func _is_host_authority() -> bool:
	return GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID or GlobalVariables.mp_debugging

# ---------------- God's Contract: steal -> hold -> place on chosen free slot ----------------
func _mark_contract_place_pending(packet : Dictionary):
	contract_place_pending = true
	contract_place_packet = packet.duplicate(true)
	contract_place_token += 1
	contract_held_instance = null
	if _is_host_authority():
		var delay : float = randf_range(1.3, 1.8) if properties.cpu_enabled else CONTRACT_PLACE_HUMAN_TIMEOUT
		_host_auto_place_contract(contract_place_token, delay)

func _host_auto_place_contract(token : int, delay : float):
	await get_tree().create_timer(delay, false).timeout
	if !is_inside_tree() or token != contract_place_token or !contract_place_pending:
		return
	var slot := _find_random_empty_slot()
	if slot == -1:
		contract_place_pending = false
		GodContractHelper.cancel_spook_reveal(properties)
		var end_packet : Dictionary = contract_place_packet if !contract_place_packet.is_empty() else {"item_id": GlobalVariables.ITEM_ID_GOD_CONTRACT, "ending_turn_after_item_use": false}
		EndItemInteraction(end_packet)
		return
	PlaceStolenContractRequest(slot)

func BeginStolenContractPlacement_FirstPerson(item_object : Node3D):
	var my_token := contract_place_token
	contract_held_instance = item_object
	properties.intermediary.filter.PanLowPass_In()
	properties.item_manager.SetIntakeCollider(false)
	properties.item_manager.SetGridColliders(false)
	properties.cursor.SetCursor(false, false)
	var res := _get_contract_resource()
	if res != null:
		properties.item_manager.speaker_fp_grab_item_on_table.stream = res.sound_pick_up_fp
		properties.item_manager.speaker_fp_grab_item_on_table.play()
	properties.item_manager.PlayItemPullSound_FirstPerson()
	if active_pickup_indicator != null:
		active_pickup_indicator.lerpEnabled = false
		active_pickup_indicator.SnapToMin()
	if active_interaction_branch != null:
		active_interaction_branch.interactionAllowed = false
	# Transition camera immediately to the thief's desk/briefcase view while the stolen contract rises into face
	properties.cam.BeginLerp("item briefcase")
	var spawn_parent : Node3D = properties.item_manager.item_spawn_parent_local
	if item_object != null && is_instance_valid(item_object) && spawn_parent != null:
		var gt := item_object.global_transform
		if item_object.get_parent() != null:
			item_object.get_parent().remove_child(item_object)
		spawn_parent.add_child(item_object)
		item_object.global_transform = gt
		item_object.scale = Vector3.ONE
	# Play the exact singleplayer GrabSpook reveal (music cut, pitched god.ogg drone, face close-up, twitch, hold),
	# then settle into placement pose instead of returning to box so the player chooses where to place it!
	var reveal_ok : bool = await GodContractHelper.play_spook_reveal_and_hold(properties, item_object, res, false)
	if !reveal_ok or my_token != contract_place_token or !contract_place_pending:
		return
	properties.item_manager.SetIntakeCollider(false)
	properties.item_manager.SetGridColliders(true)
	GlobalVariables.cursor_state_after_toggle = true
	properties.cursor.SetCursor(true, true)

func PlaceStolenContractRequest(on_grid_index : int):
	var packet = {
		"packet category": "MP_PacketVerification",
		"packet alias": "place stolen contract request",
		"sent_from": "client",
		"packet_id": CONTRACT_PLACE_PACKET_REQUEST_ID,
		"sent_from_socket": properties.socket_number,
		"local_grid_index": on_grid_index,
	}
	var sender_id : int = GlobalSteam.HOST_ID if properties.cpu_enabled else GlobalSteam.STEAM_ID
	properties.intermediary.packets.send_p2p_packet_directly_to_host(sender_id, packet)
	if GlobalVariables.mp_debugging: properties.intermediary.packets.PipeData(packet)

func ReceivePacket_PlaceStolenContract(dict : Dictionary):
	if int(dict.socket_number) != properties.socket_number:
		return
	if !contract_place_pending:
		return
	contract_place_pending = false
	contract_place_token += 1
	var slot : int = int(dict.local_grid_index)
	var end_packet : Dictionary = contract_place_packet
	if properties.is_active:
		await PlaceStolenContract_FirstPerson(slot)
	else:
		await PlaceStolenContract_ThirdPerson(slot)
	if end_packet.is_empty():
		end_packet = {"item_id": GlobalVariables.ITEM_ID_GOD_CONTRACT, "ending_turn_after_item_use": false}
	EndItemInteraction(end_packet)

func _register_contract_counts():
	var gs = properties.intermediary.game_state
	var cid : int = GlobalVariables.ITEM_ID_GOD_CONTRACT
	if cid < properties.user_inventory_count_by_item_id.size():
		properties.user_inventory_count_by_item_id[cid] += 1
	if cid < gs.global_item_count_on_table_by_id.size():
		gs.global_item_count_on_table_by_id[cid] += 1

func PlaceStolenContract_FirstPerson(slot : int):
	GodContractHelper.cancel_spook_reveal(properties)
	properties.item_manager.SetGridColliders(false)
	var inst : Node3D = contract_held_instance
	contract_held_instance = null
	var res := _get_contract_resource()
	if inst == null or !is_instance_valid(inst) or res == null or properties.user_inventory[slot] != {}:
		if inst != null && is_instance_valid(inst):
			inst.queue_free()
		var fallback_slot : int = slot if properties.user_inventory[slot] == {} else _find_first_empty_slot()
		if fallback_slot != -1:
			GodContractHelper.spawn_contract_into_player_slot(properties, fallback_slot)
	else:
		var gs = properties.intermediary.game_state
		var cid : int = GlobalVariables.ITEM_ID_GOD_CONTRACT
		inst.scale = Vector3.ONE
		GodContractHelper.set_item_colliders_enabled(inst, true)
		properties.item_manager.speaker_fp_place_item_on_table.stream = res.sound_place_down_fp
		properties.item_manager.speaker_fp_place_item_on_table.pitch_scale = randf_range(0.95, 1)
		properties.item_manager.speaker_fp_place_item_on_table.play()
		properties.user_inventory[slot] = {"item_id": cid, "item_local_grid_index": slot}
		properties.user_inventory_instance_array[slot] = inst
		_register_contract_counts()
		gs.Global_AddItemToInventory(properties.socket_number, inst, cid, slot)
		var branch = inst.get_child(1)
		branch.local_grid_index = slot
		branch.socket_number = properties.socket_number
		var indicator = inst.get_child(0)
		indicator.lerpEnabled = true
		indicator.fs = false
		indicator.fs2 = true
		indicator.SnapToMin()
		var lerp_node = inst.get_child(2)
		lerp_node.StartLerp(inst.transform.origin, res.pos_grid_offset_array_local[slot], inst.rotation_degrees, _nearest_rot(inst.rotation_degrees, res.rot_grid_offset_array_local[slot]))
	await get_tree().create_timer(0.4, false).timeout
	properties.cam.BeginLerp("home")
	await get_tree().create_timer(0.35, false).timeout

func PlaceStolenContract_ThirdPerson(slot : int):
	var waited := 0.0
	while hands.active_lerp != null && hands.active_lerp.moving && waited < 0.65:
		await get_tree().create_timer(0.05, false).timeout
		waited += 0.05
	if hands.active_id != GlobalVariables.ITEM_ID_GOD_CONTRACT or hands.active_hand == null or properties.user_inventory[slot] != {}:
		hands.ResetItemHands()
		var fallback_slot : int = slot if properties.user_inventory[slot] == {} else _find_first_empty_slot()
		if fallback_slot != -1:
			GodContractHelper.spawn_contract_into_player_slot(properties, fallback_slot)
		await get_tree().create_timer(0.2, false).timeout
		return
	await hands.Hand_PlaceItem(slot, false)
	_register_contract_counts()
	await get_tree().create_timer(0.15, false).timeout

func PanCameraBack():
	await get_tree().create_timer(.2, false).timeout
	properties.cam.BeginLerp("home")
