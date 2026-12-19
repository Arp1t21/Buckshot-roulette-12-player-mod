class_name MP_GameStateManager extends Node

const GodContractHelper = preload("res://multiplayer/scripts/MP_GodContractHelper.gd")

@export var packets : PacketManager
@export var instance_handler : MP_UserInstanceHandler
@export var round_manager : MP_RoundManager
@export var turn_order : MP_TurnOrder
@export var skipping_intro : bool
@export var MAIN_timeout_duration_item_distribution : float
@export var MAIN_timeout_duration_turn : float
@export var MAIN_timeout_duration_adrenaline : float
@export var MAIN_timeout_duration_jammer : float
@export var MAIN_timeout_duration_shotgun_target_selection : float
@export var MAIN_sequence_visible_duration : float
@export var MAIN_item_resource_array : Array[MP_ItemResource]
@export var MAIN_sequence_batch_array_for_2 : Array[MP_SequenceBatchResource]
@export var MAIN_sequence_batch_array_for_3 : Array[MP_SequenceBatchResource]
@export var MAIN_sequence_batch_array_for_4 : Array[MP_SequenceBatchResource]
var MAIN_active_sequence_batch_array_copy_in_use_for_2 : Array[MP_SequenceBatchResource]
var MAIN_active_sequence_batch_array_copy_in_use_for_3 : Array[MP_SequenceBatchResource]
var MAIN_active_sequence_batch_array_copy_in_use_for_4 : Array[MP_SequenceBatchResource]

var MAIN_active_round_dict : Dictionary
var MAIN_active_sequence_dict : Dictionary
var MAIN_active_sequence_dict_send : Dictionary
var MAIN_shooter_shell : String
var MAIN_shell_to_eject : String
var MAIN_sequence_length_on_outcome : int
var MAIN_phone_verbal_shell : String
var MAIN_phone_verbal_index : int
var MAIN_active_first_turn_socket : int
var MAIN_active_turn_order : String = "CW"
var MAIN_active_round_index : int = -1
var MAIN_active_current_main_round_index : int
var MAIN_active_current_sub_round_index : int
var MAIN_active_current_turn_socket : int = -1
var MAIN_active_num_of_items_to_grab : int = 0
var MAIN_active_num_of_users_grabbing_items : int = 0
var MAIN_active_num_of_users_finished_item_grabbing : int = 0
var MAIN_active_socket_inventories_to_clear = []
var MAIN_active_first_socket_to_die : int = -1
var MAIN_active_checking_for_first_death : bool
var MAIN_active_running_intro : bool = true
var MAIN_active_match_result_statistics : Dictionary = {}
var MAIN_active_user_id_to_ignore_timeout_packets_array : Array[int]
var MAIN_active_user_id_exceeded_adrenaline_timeout_array : Array[int]
var MAIN_active_user_id_exceeded_secondary_timeout_array : Array[int]
var MAIN_active_user_id_exceeded_turn_timeout_array : Array[int]
var MAIN_active_timeout_packet_id_array : Array[int] = [10, 12, 15, 17, 19, 22, 24]
var MAIN_active_environmental_event : String = ""
var MAIN_item_grabbing_in_progress : bool
var MAIN_active_sequence_index_to_pull = 0
var MAIN_is_start_of_new_round : bool
var MAIN_shotgun_loading_in_progress : bool
var MAIN_running_win_routine : bool

var MAIN_inventory_by_socket = []
var global_item_count_on_table_by_id = []

var MAIN_shell_visible_to_eject : String
var MAIN_barrel_sawed_off = false

var MAIN_target_streak_socket : int = -1
var MAIN_target_streak_count : int = 0
var MAIN_god_immunity_turns_by_socket : Dictionary = {}
var MAIN_god_immunity_skip_decrement_once : Dictionary = {}

func _ready():
	MAIN_active_running_intro = !skipping_intro
	GodContractHelper.register_in_game_state(self)
	ResetCombatProtectionsForNewRound()
	SetupInventory()
	MakeSequenceCopies()
	SetupEmptyGlobalItemCount()
	if GlobalVariables.exiting_to_lobby_after_inactivity:
		pinging_mouse_pos = true
		PingMousePosition()
	await get_tree().create_timer(5, false).timeout

func _process(delta):
	if GlobalVariables.exiting_to_lobby_after_inactivity:
		CountInactivity()

func SetupEmptyGlobalItemCount():
	global_item_count_on_table_by_id = []
	for item_id in 16:
		global_item_count_on_table_by_id.append(0)

var mouse_pos
func _input(event):
	if event is InputEventMouse:
		mouse_pos = event.position

var pinging_mouse_pos = false
func PingMousePosition():
	while (pinging_mouse_pos):
		var old = mouse_pos
		await get_tree().create_timer(.5, false).timeout
		var new = mouse_pos
		if new != old: 
			counting = false
			count = 0
		else:
			counting = true

var counting = false
var count = 0
var max_inactivity_sec = 300
var fs = false
var reached_end = false
func CountInactivity():
	if counting && !reached_end:
		count += get_process_delta_time()
	else:
		count = 0
	if count > max_inactivity_sec && !fs:
		reached_end = true
		instance_handler.Setup_ExitGameWithLobbyMembers()
		fs = true

func EnsureSocketInventoryExists(socket_number : int):
	while MAIN_inventory_by_socket.size() <= socket_number:
		var slots = []
		for _item_slot in 8:
			slots.append({})
		MAIN_inventory_by_socket.append(slots)

func SetupInventory():
	MAIN_inventory_by_socket = []
	for socket_number in GlobalVariables.MAX_PLAYERS:
		MAIN_inventory_by_socket.append([])
		for item_slot in 8:
			MAIN_inventory_by_socket[socket_number].append({})

func _make_seq_batch(live_cnt : int, blank_cnt : int) -> MP_SequenceBatchResource:
	var sb := MP_SequenceBatchResource.new()
	sb.amount_shell_live = live_cnt
	sb.amount_shell_blank = blank_cnt
	return sb

func MakeSequenceCopies():
	MAIN_active_sequence_batch_array_copy_in_use_for_2 = MAIN_sequence_batch_array_for_2.duplicate()
	MAIN_active_sequence_batch_array_copy_in_use_for_3 = MAIN_sequence_batch_array_for_3.duplicate()
	MAIN_active_sequence_batch_array_copy_in_use_for_4 = MAIN_sequence_batch_array_for_4.duplicate()
	# Add extended 9..12-shell batches up to MAX_SHELLS = 12
	for pair in [[5, 4], [4, 5], [5, 5], [6, 6]]:
		MAIN_active_sequence_batch_array_copy_in_use_for_3.append(_make_seq_batch(pair[0], pair[1]))
	for pair in [[5, 4], [4, 5], [5, 5], [6, 4], [4, 6], [6, 5], [5, 6], [6, 6], [7, 5], [5, 7]]:
		MAIN_active_sequence_batch_array_copy_in_use_for_4.append(_make_seq_batch(pair[0], pair[1]))

func IncrementActiveSequenceIndex(overriding_with_value : int = -1):
	if overriding_with_value == -1:
		MAIN_active_sequence_index_to_pull += 1
		if MAIN_active_sequence_index_to_pull == 4:
			MAIN_active_sequence_index_to_pull = 0
	else:
		MAIN_active_sequence_index_to_pull = overriding_with_value

func SetItemDistributionVariablesFromCustomization(for_round_index : int):
	GodContractHelper.register_in_game_state(self)
	var active = GlobalVariables.active_match_customization_dictionary.duplicate(true)
	var player_count = instance_handler.instance_property_array.size()
	for round in active.round_property_array:
		if round.round_index == for_round_index:
			for item_property in round.item_properties:
				for item_resource in MAIN_item_resource_array:
					if item_property.item_id == item_resource.id:
						item_resource.max_amount_on_table = item_property.max_per_player
						var max_global = item_property.max_on_table
						# Scale default 4-player global table caps (32) up when >4 players are seated
						if player_count > 4 && max_global == 32:
							max_global = player_count * 8
						item_resource.max_amount_on_table_global = max_global
						item_resource.distribution_enabled = item_property.is_ingame
	for item_resource in MAIN_item_resource_array:
		if item_resource.id == GlobalVariables.ITEM_ID_GOD_CONTRACT:
			item_resource.distribution_enabled = GlobalVariables.active_god_contract_enabled
			item_resource.max_amount_on_table = 1
			item_resource.max_amount_on_table_global = clampi(int(ceil(float(maxi(2, player_count)) / 2.5)), 2, 6)

func Global_AddItemToInventory(socket_number : int, instance : Node3D, item_id : int, local_grid_index : int):
	EnsureSocketInventoryExists(socket_number)
	var item_name = instance.get_child(1).itemName
	var dict = {
		"item_name" = item_name,
		"item_instance" = instance,
		"item_id" = item_id,
	}
	MAIN_inventory_by_socket[socket_number][local_grid_index] = dict

func Global_RemoveItemFromInventory(socket_number : int, local_grid_index):
	EnsureSocketInventoryExists(socket_number)
	if MAIN_inventory_by_socket[socket_number][local_grid_index] == {}:
		return
	var removed_item_id = MAIN_inventory_by_socket[socket_number][local_grid_index].item_id
	for property in instance_handler.instance_property_array:
		if property.socket_number == socket_number:
			property.user_inventory_count_by_item_id[removed_item_id] = maxi(0, property.user_inventory_count_by_item_id[removed_item_id] - 1)
	global_item_count_on_table_by_id[removed_item_id] = maxi(0, global_item_count_on_table_by_id[removed_item_id] - 1)
	MAIN_inventory_by_socket[socket_number][local_grid_index] = {}

func Global_ClearInventoryDictionaries(socket_number : int):
	EnsureSocketInventoryExists(socket_number)
	for i in range(MAIN_inventory_by_socket[socket_number].size()):
		MAIN_inventory_by_socket[socket_number][i] = {}

func GetItemToGrab(for_user : MP_UserInstanceProperties, incrementing_inventory : bool = false):
	var resource_pool_main : Array[MP_ItemResource]
	var id_pool_available_to_grab : Array[int]
	var id_pool_globally_eligible : Array[int]
	for res in MAIN_item_resource_array:
		if res.distribution_enabled:
			resource_pool_main.append(res)
		if res.id == 10 && instance_handler.instance_property_array.size() == 2:
			resource_pool_main.erase(res)
	for res in resource_pool_main:
		var total_res_count = global_item_count_on_table_by_id[res.id]
		if total_res_count < res.max_amount_on_table_global:
			id_pool_globally_eligible.append(res.id)
	for res in resource_pool_main:
		if for_user.user_inventory_count_by_item_id[res.id] < res.max_amount_on_table:
			if res.id in id_pool_globally_eligible:
				id_pool_available_to_grab.append(res.id)
	var item_id_to_grab
	if id_pool_available_to_grab != []:
		if id_pool_available_to_grab.size() == 1:
			item_id_to_grab = id_pool_available_to_grab[0]
		else:
			item_id_to_grab = id_pool_available_to_grab[randi_range(0, id_pool_available_to_grab.size() - 1)]
	if item_id_to_grab != null && incrementing_inventory:
		for_user.user_inventory_count_by_item_id[item_id_to_grab] += 1
		global_item_count_on_table_by_id[item_id_to_grab] += 1
	return item_id_to_grab

func CheckIfEndingTurnAfterItemUse(item_id : int, for_socket_number : int):
	var property = GetSocketProperties(for_socket_number)
	if property != null && property.user_id in MAIN_active_user_id_exceeded_secondary_timeout_array:
		return true
	if GlobalVariables.timeouts_enabled && property != null:
		for timeout in property.timeout.timeout_branch_array:
			if timeout.branch_alias == "turn":
				if (timeout.current_timeout_length - timeout.current_timeout_count) < 3.85:
					return true
	match item_id:
		5: #beer
			return MAIN_active_sequence_dict.sequence_in_shotgun.size() - 1 == 0
	return false

func IsPlacingLastItem(user_properties : MP_UserInstanceProperties):
	var count = 0
	if GetItemToGrab(user_properties, false) == null:
		user_properties.is_grabbing_items = false
		return true
	for dict in user_properties.user_inventory:
		if dict != {}:
			count += 1
	count += 1
	if count == 8: 
		user_properties.is_grabbing_items = false
		return true
	if user_properties.num_of_items_currently_grabbed >= MAIN_active_num_of_items_to_grab:
		user_properties.is_grabbing_items = false
		return true
	return false

var item_grabbing_finished_for_all_users_checked = false
func CheckIfItemGrabbingFinishedForAllUsers():
	if item_grabbing_finished_for_all_users_checked: return
	var finished = false
	var count_finished_grabbing = 0
	var count_instances = instance_handler.instance_property_array.size()
	for property in instance_handler.instance_property_array:
		if !property.is_grabbing_items:
			count_finished_grabbing += 1
	finished = count_finished_grabbing == count_instances
	var properties_that_have_no_more_items_to_grab = 0
	for property in instance_handler.instance_property_array:
		if GetItemToGrab(property, false) == null:
			properties_that_have_no_more_items_to_grab += 1
	if properties_that_have_no_more_items_to_grab == count_instances:
		finished = true
	if finished:
		MAIN_item_grabbing_in_progress = false
		item_grabbing_finished_for_all_users_checked = true
		await get_tree().create_timer(2, false).timeout
		round_manager.MainRoutine_LoadShotgun()

func GetSocketsToBeginItemGrabbingOn(inventories_cleared : bool = false):
	var socket_array_to_return = []
	for property in instance_handler.instance_property_array:
		if property.health_current != 0 or MAIN_is_start_of_new_round or inventories_cleared:
			var num_of_items_in_inventory = 0
			for dict in property.user_inventory:
				if dict != {}:
					num_of_items_in_inventory += 1
			if num_of_items_in_inventory != 8 or inventories_cleared:
				if GetItemToGrab(property, false) != null:
					socket_array_to_return.append(property.socket_number)
	if MAIN_active_num_of_items_to_grab == 0:
		socket_array_to_return = []
	return socket_array_to_return

func GetSocketArrayToEndItemGrabbingOn(excluding_socket_number : int = -1):
	var array_to_return = []
	for property in instance_handler.instance_property_array:
		if property.is_grabbing_items && !property.is_holding_item_to_place:
			if property.socket_number != excluding_socket_number:
				if GetItemToGrab(property, false) == null:
					array_to_return.append(property.socket_number)
	return array_to_return

func CheckIfAllInventoriesAreFull():
	var full_inventory_count = 0
	var alive_user_property_array = []
	for property in instance_handler.instance_property_array:
		if property.health_current != 0:
			alive_user_property_array.append(property)
	for instance_properties in alive_user_property_array:
		var instance_item_count = 0
		for dictionary in instance_properties.user_inventory:
			if dictionary != {}:
				instance_item_count += 1
		if instance_item_count == 8:
			full_inventory_count += 1
	return full_inventory_count == alive_user_property_array.size()

func GetBurnerPhone_VerbalIndex():
	var current_sequence = MAIN_active_sequence_dict.sequence_in_shotgun
	var verbal_index = 0
	if current_sequence.size() <= 2:
		verbal_index = -1
	else:
		var randindex = randi_range(2, current_sequence.size() - 1)
		verbal_index = randindex + 1
	if verbal_index > GlobalVariables.MAX_SHELLS: verbal_index = GlobalVariables.MAX_SHELLS
	return verbal_index

func _GetBurnerPhone_Shell(with_verbal_index : int):
	var current_sequence = MAIN_active_sequence_dict.sequence_in_shotgun
	var verbal_shell = ""
	var check_index = with_verbal_index - 1
	if current_sequence.size() <= 2 or check_index < 0 or check_index >= current_sequence.size():
		verbal_shell = ""
	else:
		verbal_shell = current_sequence[check_index]
	return verbal_shell

func FreeLookCameraForAllUsers_Enable():
	for property in instance_handler.instance_property_array:
		property.is_allowed_to_free_look = true

func FreeLookCameraForAllUsers_Disable():
	for property in instance_handler.instance_property_array:
		property.is_allowed_to_free_look = false
		if property.camera_look.looking_active:
			property.camera_look.EndCameraLook()

func GetPropertyInvalidItems(user_properties : MP_UserInstanceProperties):
	var array_to_return = []
	for _idx in 16:
		array_to_return.append(false)
	if MAIN_barrel_sawed_off: array_to_return[1] = true
	array_to_return[3] = !CheckIfJammerHasEligibleTargets(user_properties)
	var total_item_count = 0
	var total_adrenaline_count = 0
	if !user_properties.is_stealing_item:
		var invalid_item_count = 0
		for property in instance_handler.instance_property_array:
			if property.socket_number != user_properties.socket_number:
				EnsureSocketInventoryExists(property.socket_number)
				for dict in MAIN_inventory_by_socket[property.socket_number]:
					if dict != {}:
						total_item_count += 1
						if array_to_return[dict.item_id]:
							invalid_item_count += 1
						if dict.item_id == 8:
							total_adrenaline_count += 1
		if total_item_count == 0 or invalid_item_count == total_item_count: array_to_return[8] = true
		if total_item_count == total_adrenaline_count: array_to_return[8] = true
	else:
		array_to_return[8] = true
	
	return array_to_return

func GetSocketID(socket_number : int):
	var id = 0
	for property in instance_handler.instance_property_array:
		if property.socket_number == socket_number:
			id = property.user_id
			break
	return id

func CheckIfShooterEndingTurnAfterShot(active_shooter_socket_target : int, active_shooter_socket_self : int, active_shooter_shell : String, barrel_sawed_off : bool, active_shooter_sequence_length_after_eject : int):
	var self_prop = GetSocketProperties(active_shooter_socket_self)
	if self_prop != null && self_prop.user_id in MAIN_active_user_id_exceeded_secondary_timeout_array:
		return true
	var ending_turn = true
	var future_health_for_shot_socket = 0
	var shotgun_damage = 2 if barrel_sawed_off else 1
	var num_of_users_alive = 0
	var user_alive_socket = -1
	
	for property in instance_handler.instance_property_array:
		if property.socket_number == active_shooter_socket_target:
			future_health_for_shot_socket = maxi(0, property.health_current - shotgun_damage)
			if future_health_for_shot_socket == 0 && CheckIfPropertyHasItem(property.socket_number, GlobalVariables.ITEM_ID_GOD_CONTRACT):
				future_health_for_shot_socket = 1
	for property in instance_handler.instance_property_array:
		if property.socket_number != active_shooter_socket_target:
			if property.health_current != 0:
				num_of_users_alive += 1
				user_alive_socket = property.socket_number
		else:
			if active_shooter_shell == "live":
				if future_health_for_shot_socket > 0:
					num_of_users_alive += 1
					user_alive_socket = active_shooter_socket_target
			else:
				if property.health_current > 0:
					num_of_users_alive += 1
					user_alive_socket = active_shooter_socket_target
	
	if active_shooter_socket_target == active_shooter_socket_self && active_shooter_shell == "blank":
		ending_turn = false
	if active_shooter_sequence_length_after_eject == 0:
		ending_turn = true
	if num_of_users_alive == 1:
		ending_turn = true
	
	return ending_turn

func CheckIfJammerHasEligibleTargets(user_properties : MP_UserInstanceProperties):
	var num_of_players_eligible_to_jam = 0
	for property in instance_handler.instance_property_array:
		if property.socket_number != user_properties.socket_number:
			if property.health_current > 0 && !property.is_jammed:
				num_of_players_eligible_to_jam += 1
	return num_of_players_eligible_to_jam > 0

func ResetCombatProtectionsForNewRound():
	MAIN_target_streak_socket = -1
	MAIN_target_streak_count = 0
	MAIN_god_immunity_turns_by_socket.clear()
	MAIN_god_immunity_skip_decrement_once.clear()

func RecordShotForTargetStreak(shooter_socket : int, target_socket : int, shell : String):
	if target_socket == shooter_socket:
		# Self-blank does NOT count and does NOT reset the opponent streak
		if shell == "blank":
			return
		MAIN_target_streak_socket = -1
		MAIN_target_streak_count = 0
		return
	if target_socket == MAIN_target_streak_socket:
		MAIN_target_streak_count += 1
	else:
		MAIN_target_streak_socket = target_socket
		MAIN_target_streak_count = 1

func GrantGodContractImmunity(socket_number : int, turns : int):
	if turns <= 0:
		MAIN_god_immunity_turns_by_socket.erase(socket_number)
		MAIN_god_immunity_skip_decrement_once.erase(socket_number)
		return
	MAIN_god_immunity_turns_by_socket[socket_number] = turns
	MAIN_god_immunity_skip_decrement_once[socket_number] = true

func GetGodImmunityTurnsRemaining(socket_number : int) -> int:
	return int(MAIN_god_immunity_turns_by_socket.get(socket_number, 0))

func OnTurnCompleted_DecrementGodImmunity():
	var keys = MAIN_god_immunity_turns_by_socket.keys()
	for k in keys:
		if bool(MAIN_god_immunity_skip_decrement_once.get(k, false)):
			MAIN_god_immunity_skip_decrement_once.erase(k)
			continue
		var nxt : int = int(MAIN_god_immunity_turns_by_socket[k]) - 1
		if nxt <= 0:
			MAIN_god_immunity_turns_by_socket.erase(k)
		else:
			MAIN_god_immunity_turns_by_socket[k] = nxt

func IsTargetImmuneByGodContract(shooter_socket : int, target_socket : int) -> bool:
	if target_socket == shooter_socket:
		return false
	return GetGodImmunityTurnsRemaining(target_socket) > 0

func IsTargetProtectedFromConsecutiveShots(shooter_socket : int, target_socket : int) -> bool:
	if target_socket == shooter_socket:
		return false
	var lim := GlobalVariables.active_max_consecutive_shots
	if lim <= 0:
		return false
	if MAIN_target_streak_socket != target_socket or MAIN_target_streak_count < lim:
		return false
	var other_targetable_opponents := 0
	for p in instance_handler.instance_property_array:
		if p.socket_number != shooter_socket && p.socket_number != target_socket && p.health_current > 0:
			if !IsTargetImmuneByGodContract(shooter_socket, p.socket_number):
				other_targetable_opponents += 1
	if other_targetable_opponents == 0:
		return false
	return true

func IsTargetProtectedFromShotgun(shooter_socket : int, target_socket : int) -> bool:
	if target_socket == shooter_socket:
		return false
	if IsTargetImmuneByGodContract(shooter_socket, target_socket):
		return true
	return IsTargetProtectedFromConsecutiveShots(shooter_socket, target_socket)

func GetSocketInventoriesToClear():
	var final_array = []
	for i in range(MAIN_inventory_by_socket.size()):
		var item_count = 0
		for c in range(MAIN_inventory_by_socket[i].size()):
			if MAIN_inventory_by_socket[i][c] != {}:
				item_count += 1
		if item_count != 0:
			final_array.append(i)
	final_array.sort()
	return final_array

func ResetTimeoutBarsForAllUsers():
	if !GlobalVariables.timeouts_enabled: return
	for property in instance_handler.instance_property_array:
		property.timeout.ResetAllTimeouts()

func BeginTimeoutForSocket(timeout_type : String, timeout_duration : float, for_socket_number : int):
	if !GlobalVariables.timeouts_enabled: return
	for property in instance_handler.instance_property_array:
		if property.socket_number == for_socket_number:
			property.timeout.StartCountingTimeout(timeout_type, timeout_duration)
			break

func StopTimeoutForSocket(timeout_type : String, for_socket_number : int):
	if !GlobalVariables.timeouts_enabled: return
	for property in instance_handler.instance_property_array:
		if property.socket_number == for_socket_number:
			property.timeout.StopCountingTimeout(timeout_type)
			break

func StopAllTimeouts():
	for property in instance_handler.instance_property_array:
		property.timeout.StopCountingAllTimeouts()

func OnTimeoutReached(timeout_type : String, for_socket_number : float):
	if !GlobalVariables.timeouts_enabled: return
	if GlobalSteam.STEAM_ID != GlobalSteam.HOST_ID: return
	var property : MP_UserInstanceProperties = GetSocketProperties(int(for_socket_number))
	if property == null: return
	var ending_turn_after_timeout = false
	if (timeout_type == "turn" && !property.is_on_secondary_interaction) && property.is_interacting_with_item:
		MAIN_active_user_id_exceeded_turn_timeout_array.append(property.user_id)
		return
	if timeout_type == "turn" && property.is_on_secondary_interaction:
		MAIN_active_user_id_exceeded_secondary_timeout_array.append(property.user_id)
		return
	if timeout_type == "adrenaline" or timeout_type == "jammer" or timeout_type == "shotgun target selection":
		ending_turn_after_timeout = property.user_id in MAIN_active_user_id_exceeded_secondary_timeout_array
	if timeout_type == "turn" or timeout_type == "item distribution":
		MAIN_active_user_id_to_ignore_timeout_packets_array.append(property.user_id)
		
	var packet = {
		"packet category": "MP_UserInstanceProperties",
		"packet alias": "timeout exceeded",
		"sent_from": "host",
		"packet id": 30,
		"timeout_type": timeout_type,
		"ending_turn_after_timeout": ending_turn_after_timeout,
		"socket_number": property.socket_number,
		"next_turn_socket": round_manager.GetNextTurn_Socket(MAIN_active_current_turn_socket)
	}
	packets.send_p2p_packet(0, packet)
	packets.PipeData(packet)

func ClearTimeouts():
	MAIN_active_user_id_exceeded_secondary_timeout_array.clear()
	MAIN_active_user_id_to_ignore_timeout_packets_array.clear()
	MAIN_active_user_id_exceeded_turn_timeout_array.clear()

func GetSocketProperties(socket_number : int):
	for instance_property in instance_handler.instance_property_array:
		if instance_property.socket_number == socket_number:
			return instance_property
	return null

func CheckIfPropertyHasItem(socket_number : int, item_id_to_check : int):
	EnsureSocketInventoryExists(socket_number)
	for i in range(MAIN_inventory_by_socket[socket_number].size()):
		if MAIN_inventory_by_socket[socket_number][i] != {}:
			if MAIN_inventory_by_socket[socket_number][i].item_id == item_id_to_check:
				return true
	return false

func PrintInventory():
	print("\nINVENTORY:\n")
	for i in range(MAIN_inventory_by_socket.size()):
		print("SOCKET ", i, ": ")
		for c in range(MAIN_inventory_by_socket[i].size()):
			print("local grid ", c, ": ", MAIN_inventory_by_socket[i][c])

func GetMatchResultStatistics():
	var dict_array_most_damage = []
	var dict_array_most_deaths = []
	var dict_array_the_chimney = []
	var dict_array_least_careful = []
	var dict_array_most_resourceful = []
	var dict_array_the_wealthiest = []
	
	for property in instance_handler.instance_property_array:
		dict_array_most_damage.append({ "stat": property.stat_damage_dealt, "user_id": property.user_id})
		dict_array_most_deaths.append({ "stat": property.stat_number_of_deaths, "user_id": property.user_id})
		dict_array_the_chimney.append({ "stat": property.stat_number_of_cigarettes_smoked, "user_id": property.user_id})
		dict_array_least_careful.append({ "stat": property.stat_number_of_times_shot_self_with_live, "user_id": property.user_id})
		dict_array_most_resourceful.append({ "stat": property.stat_number_of_items_used, "user_id": property.user_id})
		dict_array_the_wealthiest.append({ "stat": property.stat_amount_of_cash_earned, "user_id": property.user_id})
	
	return {
		"id_most_damage": GetMaxDictionary_Name(dict_array_most_damage),
		"id_most_deaths": GetMaxDictionary_Name(dict_array_most_deaths),
		"id_the_chimney": GetMaxDictionary_Name(dict_array_the_chimney),
		"id_least_careful": GetMaxDictionary_Name(dict_array_least_careful),
		"id_most_resourceful": GetMinDictionary_Name(dict_array_most_resourceful),
		"id_the_wealthiest": GetMaxDictionary_Name(dict_array_the_wealthiest),
	}
	
func GetMaxDictionary_Name(dict_array):
	var highest_value = 0
	var dict_to_return = {}
	for dict in dict_array:
		var stat_value = dict.values()[0]
		if stat_value >= highest_value:
			highest_value = stat_value
			dict_to_return = dict
	if highest_value != 0:
		return dict_to_return.user_id
	else:
		return -1

func GetMinDictionary_Name(dict_array):
	var lowest_value = 1000000
	var dict_to_return = {}
	for dict in dict_array:
		var stat_value = dict.values()[0]
		if stat_value <= lowest_value:
			lowest_value = stat_value
			dict_to_return = dict
	if lowest_value != 1000000:
		return dict_to_return.user_id
	else:
		return -1
