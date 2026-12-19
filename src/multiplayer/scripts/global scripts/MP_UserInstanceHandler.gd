class_name MP_UserInstanceHandler extends Node

const BotHelper = preload("res://multiplayer/scripts/MP_BotHelper.gd")
const DeskVisualsHelper = preload("res://multiplayer/scripts/MP_DeskVisualsHelper.gd")

@export var packets : PacketManager
@export var round : MP_RoundManager
@export var intro : MP_Intro
@export var active_user : MP_ActiveUserProperties
@export var user_instance : PackedScene
@export var socketArray_rotation : Array[Vector3]
@export var debug : MP_EditorDebug

@export var intermediary : MP_InteractionIntermed

var instance_dictionary = []
var instance_dictionary_test = [] 
var original_host_id = 0

@export var instance_property_array : Array[Node]

var scene_root
var spawned_health_bases : Array[Node3D] = []

func _ready():
	GetRoot()
	if (GlobalVariables.mp_debugging):
		StartMainGame()
	original_host_id = GlobalSteam.HOST_ID

func Setup_ExitGameWithLobbyMembers():
	if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
		Packet_ExitGameWithLobby()
	else:
		Packet_ExitGameWithLobby_Request()

func ExitGameWithLobby():
	intermediary.ExitGame()

func Packet_ExitGameWithLobby():
	if GlobalSteam.STEAM_ID != GlobalSteam.HOST_ID: return
	var packet = {
		"packet category": "MP_UserInstanceHandler",
		"packet alias": "exit to lobby",
		"sent_from": "host",
		"packet_id": 29,
	}
	packets.send_p2p_packet(0, packet)
	packets.PipeData(packet)

func Packet_ExitGameWithLobby_Request():
	var packet = {
		"packet category": "MP_PacketVerification",
		"packet alias": "exit to lobby request",
		"sent_from": "client",
		"packet_id": 28,
	}
	packets.send_p2p_packet_directly_to_host(GlobalSteam.STEAM_ID, packet)

var removing_instances = true
var previous_member_steamid_array = []
var current_member_steamid_array = []
var instances_to_delete = []
func CheckLobbyMemberArray():
	if GlobalVariables.mp_debugging: current_member_steamid_array = GlobalSteam.LOBBY_MEMBERS.duplicate()
	if previous_member_steamid_array.size() != current_member_steamid_array.size():
		var steamid_array_previous = []
		var steamid_array_current = []
		var steamid_array_deleting = []
		for i in range(previous_member_steamid_array.size()):
			steamid_array_previous.append(previous_member_steamid_array[i].steam_id)
		for i in range(current_member_steamid_array.size()):
			steamid_array_current.append(current_member_steamid_array[i].steam_id)
		for id in steamid_array_previous:
			if !steamid_array_current.has(id): 
				steamid_array_deleting.append(id)
		for id in steamid_array_deleting:
			var property_to_delete = null
			for i in instance_property_array:
				if i.user_id == id: property_to_delete = i
			if property_to_delete != null: 
				instances_to_delete.append(property_to_delete.user_id)
		RemoveInstancesFromGame(instances_to_delete)
	if intermediary != null && intermediary.ingame_lobby_ui != null:
		intermediary.ingame_lobby_ui.UpdateUserList()

func RemoveInstancesFromGame(instances_to_delete_array : Array):
	if !removing_instances: return
	var socket_turn_to_check = -1
	if instances_to_delete.size() == 0: return
	var to_remove_nodes = []
	for instance in instance_property_array:
		for id in instances_to_delete_array:
			if instance.user_id == id:
				if instance.user_id == original_host_id:
					GlobalVariables.disband_lobby_after_exiting_main_scene = true
					intermediary.ExitGame(tr("MP_CONSOLE EXIT HOST DISCONNECTED"))
					return
				instance.TransferInventoryToGlobalParent()
				debug.SendConsoleMessage(tr("MP_UI PLAYER DISCONNECTED") % instance.user_name)
				socket_turn_to_check = instance.socket_number
				to_remove_nodes.append(instance)
	for inst in to_remove_nodes:
		instance_property_array.erase(inst)
		inst.instance_root.queue_free()
	instances_to_delete.clear()
	
	var num_of_alive_users = 0
	var alive_socket = -1
	for property in instance_property_array:
		if property.health_current != 0:
			num_of_alive_users += 1
			alive_socket = property.socket_number
	
	if intermediary.game_state.MAIN_running_win_routine:
		return
	if num_of_alive_users != 1 && socket_turn_to_check != -1:
		CheckToPassTurnAfterUserDisconnect(socket_turn_to_check)
	
	if num_of_alive_users != 1:
		for property in instance_property_array:
			if property.is_viewing_jammer:
				property.jammer_manager.SetValidTargets()
				property.jammer_manager.Reset()
				if !intermediary.game_state.CheckIfJammerHasEligibleTargets(property):
					property.item_interaction.RevertJammer()
	if instance_property_array.size() <= 1:
		intermediary.ExitGame(tr("MP_CONSOLE EXIT NOT ENOUGH PLAYERS"))
		return
	
	if !intermediary.globalparent_shotgun_main.visible:
		intermediary.SetShotgunVisible_Global(true)
	
	if (GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID) && num_of_alive_users != 1:
		if intermediary.game_state.MAIN_item_grabbing_in_progress:
			intermediary.game_state.CheckIfItemGrabbingFinishedForAllUsers()
		
	if num_of_alive_users == 1:
		var winning_socket = -1
		intermediary.intermed_properties.shotgun.CheckIfFinalShot_OnLastDisconnect()
		for property in instance_property_array:
			if property.socket_number == alive_socket:
				property.ResetLastAliveProperty()
				winning_socket = property.socket_number
				break
		await get_tree().create_timer(3.8, false).timeout
		if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
			if !intermediary.game_state.MAIN_running_win_routine:
				intermediary.game_state.round_manager.UserEndTurn_Packet(0, true, true, winning_socket)
		intermediary.intermed_properties.permissions.SetMajorPermission(true)

func CheckToPassTurnAfterUserDisconnect(socket_number_that_disconnected : int):
	if GlobalSteam.STEAM_ID != GlobalSteam.HOST_ID: return
	if (socket_number_that_disconnected == intermediary.game_state.MAIN_active_current_turn_socket) && !intermediary.game_state.MAIN_shotgun_loading_in_progress && !intermediary.game_state.MAIN_running_win_routine:
		await get_tree().create_timer(1, false).timeout
		round.MainRoutine_PassTurn(round.GetNextTurn_Socket(round.game_state.MAIN_active_current_turn_socket))

func PacketSort(dict : Dictionary):
	var value_alias = dict.values()[1]
	match value_alias:
		"initial instance setup": 
			InitialInstanceSetup_Peer(dict)
		"exit to lobby":
			ExitGameWithLobby()

func GetRoot():
	for i in get_tree().root.get_children():
		if i.name == "mp_main":
			scene_root = i

func StartMainGame():
	if (GlobalSteam.HOST_ID == GlobalSteam.STEAM_ID) or (GlobalVariables.mp_debugging): 
		if GlobalVariables.mp_debugging:
			GetEnvironmentalEvent()
			SetupDictionary_test()
			SetupInstances_test(instance_dictionary_test)
		else:
			InitialInstanceSetup_Host()
		await get_tree().create_timer(2, false).timeout
		if intermediary.game_state.MAIN_active_environmental_event == "ice machine":
			intermediary.environmental_event.ShowIceMachine()
		round.MainRoutine_StartRound()

func InitialInstanceSetup_Host():
	SetupDictionary()
	SetupInstances(instance_dictionary)
	var packet = {
		"packet category": "MP_UserInstanceHandler",
		"packet alias": "initial instance setup",
		"sent_from": "host",
		"packet_id": 6,
		"instance_dict": instance_dictionary,
		"environmental_event": GetEnvironmentalEvent(),
		"max_consecutive_shots": GlobalVariables.active_max_consecutive_shots,
		"god_contract_enabled": GlobalVariables.active_god_contract_enabled,
		"god_contract_immunity_turns": GlobalVariables.active_god_contract_immunity_turns,
	}
	for member in GlobalSteam.LOBBY_MEMBERS:
		if member.steam_id != GlobalSteam.HOST_ID:
			packets.send_p2p_packet(member.steam_id, packet)

func InitialInstanceSetup_Peer(packet : Dictionary):
	if packet.has("max_consecutive_shots"):
		GlobalVariables.active_max_consecutive_shots = int(packet.max_consecutive_shots)
	if packet.has("god_contract_enabled"):
		GlobalVariables.active_god_contract_enabled = bool(packet.god_contract_enabled)
	if packet.has("god_contract_immunity_turns"):
		GlobalVariables.active_god_contract_immunity_turns = int(packet.god_contract_immunity_turns)
	intermediary.game_state.MAIN_active_environmental_event = packet.environmental_event
	SetupInstances(packet.instance_dict)

func SetupDictionary():
	instance_dictionary.clear()
	var lobby_dict_array = GlobalSteam.LOBBY_MEMBERS.duplicate()
	lobby_dict_array.shuffle()
	var total_slots = GlobalVariables.GetTotalTableSlots(lobby_dict_array.size())
	var socket_index = 0
	var setting_opposite = lobby_dict_array.size() == 2
	for i in range(lobby_dict_array.size()):
		var uid = int(lobby_dict_array[i].steam_id)
		var is_host = uid == GlobalSteam.HOST_ID
		if setting_opposite:
			socket_index = 1 if i == 0 else 3
		else:
			socket_index = i
		var dict = {
			"socket_number": socket_index,
			"total_slots": total_slots,
			"user_id": uid,
			"is_host": is_host,
			"user_name": BotHelper.resolve_name(uid, str(lobby_dict_array[i].get("steam_name", "GAMBLER"))),
			"cpu_enabled": BotHelper.is_bot_id(uid),
		}
		instance_dictionary.append(dict)

func ConfigureExpandedArena(total_slots : int, radial_offset : float):
	if scene_root == null:
		GetRoot()
	if scene_root == null:
		return
	for extra in spawned_health_bases:
		if is_instance_valid(extra):
			extra.queue_free()
	spawned_health_bases.clear()

	var tabletop = scene_root.get_node_or_null("tabletop blockout")
	if total_slots <= 4 or radial_offset <= 0.01:
		return

	# Expand tabletop X/Z surface while keeping Y=0 height exact and central rotator ring unscaled
	var table_scale = (8.95 + radial_offset) / 8.95
	if tabletop != null:
		var main_parent = tabletop.get_node_or_null("tabletop main parent_001")
		if main_parent != null:
			main_parent.scale = Vector3(table_scale, 1.0, table_scale)
			var rot_frame = main_parent.get_node_or_null("tabletop rotator frame_001")
			if rot_frame != null:
				rot_frame.scale = Vector3(1.0 / table_scale, 1.0, 1.0 / table_scale)
			var pad2 = main_parent.get_node_or_null("tabletop main padding2")
			if pad2 != null:
				var port_covers = pad2.get_node_or_null("tabletop item remover port covers parent")
				if port_covers != null:
					port_covers.visible = false
				for idx in range(1, 5):
					var side_metal = pad2.get_node_or_null("health counter side metal base" + str(idx))
					if side_metal != null:
						side_metal.visible = false
		var frame_new = tabletop.get_node_or_null("tabletop frame new")
		if frame_new != null:
			frame_new.scale = Vector3(table_scale, 1.0, table_scale)

		# Position physical 3D health counter bases for all seats around the polygon/circle (raised +0.43 above solid tabletop!)
		var hb_y_lift := Vector3(0.0, 0.43, 0.0)
		var hb0 = tabletop.get_node_or_null("health indicators parent")
		for extra_name in ["health indicators parent2", "health indicators parent3", "health indicators parent4"]:
			var hb_old = tabletop.get_node_or_null(extra_name)
			if hb_old != null:
				hb_old.visible = false
		if hb0 != null:
			hb0.position = GlobalVariables.GetSocketOriginOffset(0, total_slots) + hb_y_lift
			hb0.rotation_degrees = Vector3(0.0, GlobalVariables.GetSocketAngleY(0, total_slots), 0.0)
			for s in range(1, total_slots):
				var hb_clone : Node3D = hb0.duplicate()
				tabletop.add_child(hb_clone)
				hb_clone.position = GlobalVariables.GetSocketOriginOffset(s, total_slots) + hb_y_lift
				hb_clone.rotation_degrees = Vector3(0.0, GlobalVariables.GetSocketAngleY(s, total_slots), 0.0)
				spawned_health_bases.append(hb_clone)

	# Position physical 3D vertical CRT health counter monitors for all seats around the expanded table
	var vhc_root = scene_root.get_node_or_null("health counters main parent")
	if vhc_root != null:
		var vhc1 = vhc_root.get_node_or_null("health counter parent1")
		for old_vhc in ["health counter parent2", "health counter parent3", "health counter parent4"]:
			var old_node = vhc_root.get_node_or_null(old_vhc)
			if old_node != null:
				old_node.visible = false
		if vhc1 != null:
			vhc1.visible = true
			vhc1.position = GlobalVariables.GetSocketOriginOffset(0, total_slots)
			vhc1.rotation_degrees = Vector3(0.0, GlobalVariables.GetSocketAngleY(0, total_slots) - 90.0, 0.0)
			for s in range(1, total_slots):
				var vhc_clone : Node3D = vhc1.duplicate()
				vhc_root.add_child(vhc_clone)
				vhc_clone.position = GlobalVariables.GetSocketOriginOffset(s, total_slots)
				vhc_clone.rotation_degrees = Vector3(0.0, GlobalVariables.GetSocketAngleY(s, total_slots) - 90.0, 0.0)
				spawned_health_bases.append(vhc_clone)

	var lightshow = scene_root.get_node_or_null("winner light show parent")
	if lightshow != null:
		lightshow.scale = Vector3(table_scale, 1.0, table_scale)

	# Expand room walls generously so no alcove/wall ever clips outer player cameras, and remove decorative lamps & inner props
	var room_scale = (14.2 + radial_offset) / 10.2
	for env_name in ["interior environment main1", "interior upper main parent new1", "wall gasket", "dancers parent"]:
		var env_node = scene_root.get_node_or_null(env_name)
		if env_node != null:
			env_node.scale = Vector3(room_scale, 1.0, room_scale)

	var env_parent = scene_root.get_node_or_null("interior environment main1/interior environment parent")
	if env_parent != null:
		var obstructing_decor = [
			"theater light top parent",
			"theater light top parent_001",
			"beam wire holders",
			"device combinator",
			"device voltmeter",
			"power supply cart",
			"props power supply",
			"speaker tall",
			"stool",
			"chair",
			"pen",
			"food can_001",
			"food can_002",
			"plastic crate",
			"plastic crate_001",
			"plastic crate_002",
			"wire health counter plugs",
			"wire ties",
			"wires",
		]
		for prop_name in obstructing_decor:
			var prop_node = env_parent.get_node_or_null(prop_name)
			if prop_node != null:
				prop_node.visible = false
		var lower_frame = env_parent.get_node_or_null("tabletop lower wood frame")
		if lower_frame != null && room_scale > 0.01:
			var lf_ratio : float = table_scale / room_scale
			lower_frame.scale = Vector3(lf_ratio, 1.0, lf_ratio)

	# Scale overhead lighting range so outer seats remain well-lit
	var light_parent = scene_root.get_node_or_null("light parent")
	if light_parent != null:
		for child in light_parent.get_children():
			if child is OmniLight3D:
				child.omni_range *= room_scale
			elif child is SpotLight3D:
				child.spot_range *= room_scale

func SetupInstances(dictionary_array):
	var total_slots = GlobalVariables.GetTotalTableSlots(dictionary_array.size())
	if dictionary_array.size() > 0 && dictionary_array[0].has("total_slots"):
		total_slots = int(dictionary_array[0].total_slots)
	GlobalVariables.active_table_slot_count = total_slots
	GlobalVariables.active_radial_offset = GlobalVariables.GetRadialOffset(total_slots)
	ConfigureExpandedArena(total_slots, GlobalVariables.active_radial_offset)

	for user in dictionary_array:
		var setting_active = (user.user_id == GlobalSteam.STEAM_ID)
		if setting_active:
			user.active_user_id = user.user_id
		
		var instance = user_instance.instantiate()
		var properties = instance.get_child(0).get_child(0)
		
		properties.socket_number = user.socket_number
		properties.user_id = user.user_id
		properties.user_name = BotHelper.resolve_name(int(user.user_id), str(user.get("user_name", "GAMBLER")))
		properties.cpu_enabled = bool(user.cpu_enabled) or BotHelper.is_bot_id(int(user.user_id))
		properties.is_active = setting_active

		scene_root.add_child.call_deferred(instance)
		instance_property_array.append(properties)
		
		if properties.is_active:
			intermediary.intermed_description = properties.description
			intermediary.intermed_properties = properties
		
		if total_slots <= 4 && properties.socket_number < socketArray_rotation.size():
			instance.rotation_degrees = socketArray_rotation[properties.socket_number]
			instance.position = Vector3.ZERO
		else:
			instance.rotation_degrees = Vector3(0.0, GlobalVariables.GetSocketAngleY(properties.socket_number, total_slots), 0.0)
			instance.position = GlobalVariables.GetSocketOriginOffset(properties.socket_number, total_slots)
		DeskVisualsHelper.build_player_desk_zone(instance, properties, total_slots)

func GetEnvironmentalEvent():
	var event_array = ["ice machine"]
	var roll = randi_range(0, 2000)
	var event = event_array.pick_random()
	if roll == 90: 
		intermediary.game_state.MAIN_active_environmental_event = event
		return event
	return ""

func SetupDictionary_test():
	GlobalSteam.HOST_ID = 1234
	var bot_count = 8
	var total_slots = GlobalVariables.GetTotalTableSlots(bot_count)
	GlobalSteam.LOBBY_MEMBERS = []
	for i in range(bot_count):
		var uid = 1234 if i == 0 else (100 + i)
		var uname = "HOST" if i == 0 else ("PLAYER_" + str(i + 1))
		instance_dictionary_test.append({
			"socket_number": i,
			"total_slots": total_slots,
			"user_id": uid,
			"is_host": i == 0,
			"user_name": uname,
			"cpu_enabled": i != 0,
		})
		GlobalSteam.LOBBY_MEMBERS.append({"steam_id": uid, "steam_name": uname})
	previous_member_steamid_array = GlobalSteam.LOBBY_MEMBERS.duplicate()

func SetupInstances_test(dictionary_array):
	var total_slots = GlobalVariables.GetTotalTableSlots(dictionary_array.size())
	GlobalVariables.active_table_slot_count = total_slots
	GlobalVariables.active_radial_offset = GlobalVariables.GetRadialOffset(total_slots)
	ConfigureExpandedArena(total_slots, GlobalVariables.active_radial_offset)
	for user in dictionary_array:
		var setting_active = (user.user_id == GlobalSteam.STEAM_ID)
		var instance = user_instance.instantiate()
		var properties = instance.get_child(0).get_child(0)
		properties.socket_number = user.socket_number
		properties.user_id = user.user_id
		properties.user_name = user.user_name
		properties.cpu_enabled = user.cpu_enabled
		properties.is_active = setting_active
		scene_root.add_child.call_deferred(instance)
		instance_property_array.append(properties)
		if properties.is_active: 
			intermediary = get_node("/root/mp_main/standalone managers/interactions/interaction intermediary")
			intermediary.intermed_description = properties.description
			intermediary.intermed_properties = properties
		instance.rotation_degrees = Vector3(0.0, GlobalVariables.GetSocketAngleY(properties.socket_number, total_slots), 0.0)
		instance.position = GlobalVariables.GetSocketOriginOffset(properties.socket_number, total_slots)
