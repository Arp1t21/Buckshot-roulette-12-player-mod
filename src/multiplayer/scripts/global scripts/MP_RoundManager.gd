class_name MP_RoundManager extends Node

@export var game_state : MP_GameStateManager
@export var intro : MP_Intro
@export var outro : MP_OutroManager
@export var centerpiece : MP_CenterPiece
@export var intermed : MP_InteractionIntermed
@export var packets : PacketManager
@export var instance_handler : MP_UserInstanceHandler
@export var shell_loader : MP_ShellLoader
@export var win_manager : MP_WinManager
@export var item_remover : MP_ItemRemover_Main
@export var animator_shell_sequence_machine : AnimationPlayer
@export var editor_debug : MP_EditorDebug
@export var animator_win_lose : AnimationPlayer

@export var speaker_sequence_machine : AudioStreamPlayer2D
@export var sound_show : AudioStream
@export var sound_hide : AudioStream

var active_round_dict : Dictionary
var active_sequence_dict : Dictionary
var active_first_turn_socket : int
var active_round_index : int = -1
var active_current_main_round_index : int
var active_current_sub_round_index : int

var intro_finished = false
var is_first_sequence = false

var fs = false

@export_group("balance variables global")
@export var sequence_visible_duration : float
@export var adding_unknown_shells : bool

func PacketSort(dict : Dictionary):
	var value_category = dict.values()[0]
	var value_alias = dict.values()[1]
	match value_alias:
		"first round routine":
			if !intro_finished:
				if dict.running_intro:
					await(intro.MainIntroSetup())
					game_state.MAIN_active_running_intro = false
				else:
					await(intro.MainIntro_Skip())
			intro_finished = true
			
			game_state.MAIN_active_round_dict = dict.round_dictionary
			game_state.MAIN_active_first_turn_socket = dict.first_turn_socket
			game_state.MAIN_active_round_index = dict.active_round_index
			game_state.MAIN_active_socket_inventories_to_clear = dict.socket_inventories_to_remove
			game_state.MAIN_active_checking_for_first_death = true
			game_state.MAIN_active_turn_order = "CW"
			game_state.ResetCombatProtectionsForNewRound()
			game_state.FreeLookCameraForAllUsers_Disable()
			await(UnJamAllUsers())
			await(ReviveAllDeadUsers())
			await(SetupRoundIndicators())
			await(SetupHealthIndicators())
			await(ClearUserInventories())
			BeginItemGrabbingForSockets(dict.sockets_to_begin_item_grabbing_on)
		"load shotgun routine":
			game_state.FreeLookCameraForAllUsers_Disable()
			if GlobalSteam.STEAM_ID != GlobalSteam.HOST_ID:
				game_state.MAIN_active_sequence_dict = dict.sequence_dictionary
			game_state.MAIN_active_first_turn_socket = dict.first_turn_socket
			for property in instance_handler.instance_property_array: property.running_fast_revival = false
			LoadShotgun()
		"pass turn":
			game_state.MAIN_active_first_turn_socket = dict.socket_to_pass_turn_to
			PassTurn(game_state.MAIN_active_first_turn_socket)
		"end turn":
			MainRoutine_UserEndTurn(dict)
		"game conclusion":
			game_state.FreeLookCameraForAllUsers_Disable()
			GameConclusion(dict)

func _unhandled_input(event):
	if GlobalVariables.mp_debug_keys_enabled:
		if event.is_action_pressed("7"):
			game_state.StopTimeoutForSocket("item distribution", game_state.MAIN_active_current_turn_socket)
			game_state.StopTimeoutForSocket("turn", game_state.MAIN_active_current_turn_socket)
			MainRoutine_PassTurn(GetNextTurn_Socket(game_state.MAIN_active_current_turn_socket))
			for property in intermed.instance_handler.instance_property_array:
				property.permissions.SetMainPermission(false)

func MainRoutine_StartRound():
	game_state.MAIN_is_start_of_new_round = true
	game_state.MAIN_active_first_turn_socket = GetFirstTurn_Socket()
	game_state.MAIN_active_round_index += 1
	game_state.MAIN_active_socket_inventories_to_clear = game_state.GetSocketInventoriesToClear()
	game_state.SetItemDistributionVariablesFromCustomization(game_state.MAIN_active_round_index)
	is_first_sequence = true
	GenerateRandomRound()
	GetRandomItemGrabAmount()
	var packet = {
		"packet category": "MP_RoundManager",
		"packet alias": "first round routine",
		"sent_from": "host",
		"packet_id": 7,
		"round_dictionary": game_state.MAIN_active_round_dict,
		"first_turn_socket": game_state.MAIN_active_first_turn_socket,
		"active_round_index": game_state.MAIN_active_round_index,
		"socket_inventories_to_remove": game_state.MAIN_active_socket_inventories_to_clear,
		"running_intro": !GlobalVariables.skipping_intro,
		"sockets_to_begin_item_grabbing_on": game_state.GetSocketsToBeginItemGrabbingOn(true)
	}
	game_state.MAIN_is_start_of_new_round = false
	packets.send_p2p_packet(0, packet)
	packets.PipeData(packet)

func LoopBackAfterWinRoutine():
	if (GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID) or GlobalVariables.mp_debugging:
		if game_state.MAIN_active_round_index == GlobalVariables.debug_round_index_to_end_game_at:
			GameConclusion_Packet()
		else:
			MainRoutine_StartRound()

func GameConclusion_Packet():
	var conclusion_message = "The game has concluded. Exiting ..."
	game_state.MAIN_active_match_result_statistics = game_state.GetMatchResultStatistics()
	var packet = {
		"packet category": "MP_RoundManager",
		"packet alias": "game conclusion",
		"sent_from": "host",
		"packet_id": 27,
		"message": conclusion_message,
		"match_result_statistics": game_state.MAIN_active_match_result_statistics,
	}
	packets.send_p2p_packet(0, packet)
	packets.PipeData(packet)

func GameConclusion(packet : Dictionary):
	game_state.MAIN_active_match_result_statistics = packet.match_result_statistics
	await get_tree().create_timer(1.5, false).timeout
	intermed.intermed_properties.viewblocker.FadeIn(6, -1.8)
	await get_tree().create_timer(7, false).timeout
	outro.Outro()

func MainRoutine_BeginItemGrab():
	UnJamAllUsers()
	BeginItemGrabbingForAllUsers()

func MainRoutine_LoadShotgun():
	game_state.MAIN_shotgun_loading_in_progress = true
	if is_first_sequence:
		game_state.IncrementActiveSequenceIndex(0)
	else:
		game_state.IncrementActiveSequenceIndex()
	is_first_sequence = false
	GenerateRandomSequence()
	var packet = {
		"packet category": "MP_RoundManager",
		"packet alias": "load shotgun routine",
		"sent_from": "host",
		"packet_id": 8,
		"sequence_dictionary": game_state.MAIN_active_sequence_dict_send,
		"first_turn_socket": game_state.MAIN_active_first_turn_socket,
	}
	packets.send_p2p_packet(0, packet)
	packets.PipeData(packet)

func MainRoutine_PassTurn(socket_to_pass_turn_to : int):
	var packet = {
		"packet category": "MP_RoundManager",
		"packet alias": "pass turn",
		"sent_from": "host",
		"packet_id": 9,
		"socket_to_pass_turn_to": socket_to_pass_turn_to,
	}
	packets.send_p2p_packet(0, packet)
	packets.PipeData(packet)

func UserEndTurn_Packet(from_socket : int = 0, passing_next_turn : bool = false, shotgun_empty : bool = false, user_has_won_game_at_socket : int = -1):
	GetRandomItemGrabAmount()
	if (GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID) or GlobalVariables.mp_debugging:
		var packet = {
			"packet category": "MP_RoundManager",
			"packet alias": "end turn",
			"sent_from": "host",
			"packet_id": 14,
			"from_socket": from_socket,
			"passing_next_turn": passing_next_turn,
			"next_turn_socket": GetNextTurn_Socket(from_socket),
			"shotgun_empty": shotgun_empty,
			"user_won_game_at_socket": user_has_won_game_at_socket,
			"sockets_to_begin_item_grabbing_on": game_state.GetSocketsToBeginItemGrabbingOn(),
		}
		packets.send_p2p_packet(0, packet)
		packets.PipeData(packet)

func MainRoutine_UserEndTurn(packet_dictionary : Dictionary = {}):
	game_state.ClearTimeouts()
	game_state.StopTimeoutForSocket("turn", packet_dictionary.from_socket)
	game_state.StopTimeoutForSocket("item distribution", packet_dictionary.from_socket)
	
	if packet_dictionary.user_won_game_at_socket != -1:
		game_state.MAIN_running_win_routine = true
		win_manager.WinRoutine(packet_dictionary.user_won_game_at_socket)
		return
	if packet_dictionary.passing_next_turn or packet_dictionary.shotgun_empty:
		game_state.OnTurnCompleted_DecrementGodImmunity()
	if packet_dictionary.passing_next_turn: game_state.MAIN_active_first_turn_socket = packet_dictionary.next_turn_socket
	else: game_state.MAIN_active_first_turn_socket = packet_dictionary.from_socket
	
	if packet_dictionary.shotgun_empty:
		BeginItemGrabbingForSockets(packet_dictionary.sockets_to_begin_item_grabbing_on)
	else:
		PassTurn(game_state.MAIN_active_first_turn_socket)

func UnJamAllUsers():
	for instance_property in instance_handler.instance_property_array:
		instance_property.jammer_manager.Jammer_Disable()

func ReviveAllDeadUsers():
	var reviving = false
	for instance_property in instance_handler.instance_property_array:
		if instance_property.health_current == 0:
			instance_property.death.UserDeath_Revive(true)
			reviving = true
	if reviving: await get_tree().create_timer(2, false).timeout

func SetupRoundIndicators():
	for instance_property in instance_handler.instance_property_array: instance_property.health_counter.BootupDisplay_ShowCurrentRound()
	await get_tree().create_timer(2.9, false).timeout

func SetupHealthIndicators():
	for instance_property in instance_handler.instance_property_array: instance_property.health_counter.BootupDisplay_Health()
	await get_tree().create_timer(1.9, false).timeout

func LoadShotgun():
	game_state.FreeLookCameraForAllUsers_Disable()
	animator_shell_sequence_machine.play("RESET")
	centerpiece.MoveToLoadingDock()
	intermed.intermed_properties.cam.BeginLerp("sequence socket_" + str(intermed.intermed_properties.socket_number % 4), true)
	await get_tree().create_timer(.7, false).timeout
	shell_loader.SpawnShells()
	animator_shell_sequence_machine.play("move up")
	speaker_sequence_machine.stream = sound_show
	speaker_sequence_machine.play()
	await get_tree().create_timer(game_state.MAIN_sequence_visible_duration, false).timeout
	speaker_sequence_machine.stream = sound_hide
	speaker_sequence_machine.play()
	animator_shell_sequence_machine.play_backwards("move up")
	await get_tree().create_timer(1.7, false).timeout
	passing_turn_from_dock = true
	PassTurn(game_state.MAIN_active_first_turn_socket)
	game_state.MAIN_shotgun_loading_in_progress = false
	if !fs:
		if game_state.MAIN_active_environmental_event == "ice machine":
			intermed.environmental_event.StartIceMachine()

func ClearUserInventories():
	if game_state.MAIN_active_socket_inventories_to_clear == []: return
	item_remover.RemoveItemsFromSockets(game_state.MAIN_active_socket_inventories_to_clear)
	await get_tree().create_timer(3.5, false).timeout

func BeginItemGrabbingForAllUsers():
	game_state.FreeLookCameraForAllUsers_Enable()
	game_state.item_grabbing_finished_for_all_users_checked = false
	game_state.MAIN_item_grabbing_in_progress = true
	game_state.MAIN_active_num_of_users_finished_item_grabbing = 0
	game_state.MAIN_active_num_of_users_grabbing_items = 0
	for i in range(intermed.instance_handler.instance_property_array.size()):
		if intermed.instance_handler.instance_property_array[i].health_current != 0:
			var number_of_items_in_inventory = 0
			for dict in intermed.instance_handler.instance_property_array[i].user_inventory:
				if dict != {}:
					number_of_items_in_inventory += 1
			if number_of_items_in_inventory != 8:
				intermed.instance_handler.instance_property_array[i].item_manager.BeginItemGrabbing()
				game_state.BeginTimeoutForSocket("item distribution", game_state.MAIN_timeout_duration_item_distribution, intermed.instance_handler.instance_property_array[i].socket_number)
				game_state.MAIN_active_num_of_users_grabbing_items += 1
			else:
				intermed.instance_handler.instance_property_array[i].cam.BeginLerp("home")

func BeginItemGrabbingForSockets(socket_number_array):
	if socket_number_array == []:
		if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
			MainRoutine_LoadShotgun()
		return
	game_state.FreeLookCameraForAllUsers_Enable()
	game_state.item_grabbing_finished_for_all_users_checked = false
	game_state.MAIN_item_grabbing_in_progress = true
	game_state.MAIN_active_num_of_users_finished_item_grabbing = 0
	game_state.MAIN_active_num_of_users_grabbing_items = 0
	for property in instance_handler.instance_property_array:
		if property.socket_number in socket_number_array:
			property.item_manager.BeginItemGrabbing()
			game_state.BeginTimeoutForSocket("item distribution", game_state.MAIN_timeout_duration_item_distribution, property.socket_number)
			game_state.MAIN_active_num_of_users_grabbing_items += 1
		else:
			property.cam.BeginLerp("home")

var passing_turn_from_dock = false
var bot_turn_token : int = 0
func PassTurn(to_socket : int):
	game_state.ClearTimeouts()
	game_state.FreeLookCameraForAllUsers_Enable()
	var previous_socket = game_state.MAIN_active_current_turn_socket
	game_state.MAIN_active_current_turn_socket = to_socket
	var active_properties : MP_UserInstanceProperties
	for i in intermed.instance_handler.instance_property_array:
		if i.socket_number == to_socket:
			active_properties = i
			break
	if active_properties == null:
		if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
			MainRoutine_PassTurn(GetNextTurn_Socket(game_state.MAIN_active_current_turn_socket))
		return
	if previous_socket != to_socket or passing_turn_from_dock: centerpiece.MoveToSocket(to_socket)
	passing_turn_from_dock = false
	await get_tree().create_timer(.2, false).timeout
	if intermed.intermed_properties.socket_number == to_socket:
		intermed.intermed_properties.cam.BeginLerp("home", true)
	else:
		intermed.intermed_properties.LookAtSocket(to_socket, true)
	await get_tree().create_timer(.7, false).timeout
	if active_properties.is_jammed:
		if !active_properties.jammer_checked:
			var next_turn_socket = GetNextTurn_Socket(game_state.MAIN_active_current_turn_socket)
			active_properties.jammer_manager.Jammer_Check()
			game_state.OnTurnCompleted_DecrementGodImmunity()
			await get_tree().create_timer(.7, false).timeout
			PassTurn(next_turn_socket)
		else:
			active_properties.jammer_manager.Jammer_Disable()
			GiveTurnPermissions(active_properties)
			active_properties.has_turn = true
			game_state.BeginTimeoutForSocket("turn", game_state.MAIN_timeout_duration_turn, to_socket)
			if active_properties.cpu_enabled:
				ScheduleBotTurn(active_properties)
	else:
		GiveTurnPermissions(active_properties)
		active_properties.has_turn = true
		game_state.BeginTimeoutForSocket("turn", game_state.MAIN_timeout_duration_turn, to_socket)
		if active_properties.cpu_enabled:
			ScheduleBotTurn(active_properties)

func ScheduleBotTurn(bot : MP_UserInstanceProperties):
	if !bot.cpu_enabled:
		return
	if GlobalSteam.STEAM_ID != GlobalSteam.HOST_ID && !GlobalVariables.mp_debugging:
		return
	bot_turn_token += 1
	var my_token = bot_turn_token
	RunBotTurnRoutine(bot, my_token)

func Bot_IsStillActiveTurn(bot : MP_UserInstanceProperties, token : int) -> bool:
	if !is_inside_tree() or token != bot_turn_token:
		return false
	if bot == null or !is_instance_valid(bot) or bot.health_current <= 0:
		return false
	if game_state.MAIN_running_win_routine or game_state.MAIN_shotgun_loading_in_progress:
		return false
	if game_state.MAIN_active_current_turn_socket != bot.socket_number or !bot.has_turn:
		return false
	if !game_state.MAIN_active_sequence_dict.has("sequence_in_shotgun"):
		return false
	return !game_state.MAIN_active_sequence_dict.sequence_in_shotgun.is_empty()

func Bot_DeduceKnownShell() -> String:
	var seq : Array = game_state.MAIN_active_sequence_dict.get("sequence_in_shotgun", [])
	if seq.is_empty():
		return ""
	var has_live = false
	var has_blank = false
	for s in seq:
		if s == "live": has_live = true
		elif s == "blank": has_blank = true
	if has_live && !has_blank: return "live"
	if has_blank && !has_live: return "blank"
	return ""

func Bot_PickItemToUse(bot : MP_UserInstanceProperties, known_shell : String) -> Dictionary:
	game_state.EnsureSocketInventoryExists(bot.socket_number)
	var inv = game_state.MAIN_inventory_by_socket[bot.socket_number]
	var invalid = game_state.GetPropertyInvalidItems(bot)
	var seq : Array = game_state.MAIN_active_sequence_dict.get("sequence_in_shotgun", [])
	var live_count = 0
	for s in seq:
		if s == "live": live_count += 1
	var live_ratio = float(live_count) / float(maxi(1, seq.size()))

	# Scan available valid slots on bot's desk
	var by_id = {}
	for slot_idx in range(inv.size()):
		if inv[slot_idx] != {}:
			var iid = int(inv[slot_idx].item_id)
			if iid >= 0 && iid < invalid.size() && !invalid[iid]:
				if not by_id.has(iid):
					by_id[iid] = slot_idx

	# Check if any opponent can currently be targeted with the shotgun
	var any_targetable_opponent := false
	for p in instance_handler.instance_property_array:
		if p.socket_number != bot.socket_number && p.health_current > 0 && !game_state.IsTargetProtectedFromShotgun(bot.socket_number, p.socket_number):
			any_targetable_opponent = true
			break

	# 1. Cigarettes when injured
	if by_id.has(4) && bot.health_current < bot.health_on_round_start:
		return {"slot": by_id[4], "item_id": 4}
	# 2. Magnifying glass when shell is unknown
	if by_id.has(2) && known_shell == "":
		return {"slot": by_id[2], "item_id": 2}
	# If all alive opponents have God's Contract immunity, turn live shell into blank or eject it!
	if !any_targetable_opponent:
		if by_id.has(9) && (known_shell == "live" or (known_shell == "" && live_ratio >= 0.6)):
			return {"slot": by_id[9], "item_id": 9}
		if by_id.has(5) && seq.size() > 1 && known_shell != "blank":
			return {"slot": by_id[5], "item_id": 5}
	# 3. Jammer when eligible opponents exist
	if by_id.has(3) && randf() < 0.75:
		return {"slot": by_id[3], "item_id": 3}
	# 4. Inverter when shell is known blank and we have a targetable opponent
	if by_id.has(9) && known_shell == "blank" && any_targetable_opponent:
		return {"slot": by_id[9], "item_id": 9}
	# 5. Handsaw when barrel intact and live shell is known or likely (and an opponent is targetable)
	if by_id.has(1) && any_targetable_opponent && !game_state.MAIN_barrel_sawed_off && (known_shell == "live" or (known_shell == "" && live_ratio >= 0.5)):
		return {"slot": by_id[1], "item_id": 1}
	# 6. Adrenaline to steal a useful item from any opponent
	if by_id.has(8) && randf() < 0.65:
		return {"slot": by_id[8], "item_id": 8}
	# 7. Burner phone when >2 shells left
	if by_id.has(6) && seq.size() > 2 && randf() < 0.55:
		return {"slot": by_id[6], "item_id": 6}
	# 8. Beer when shell is unknown and >1 shell left
	if by_id.has(5) && known_shell == "" && seq.size() > 1 && randf() < 0.45:
		return {"slot": by_id[5], "item_id": 5}
	# 9. Remote to flip turn order occasionally
	if by_id.has(10) && randf() < 0.4:
		return {"slot": by_id[10], "item_id": 10}
	return {}

func Bot_WaitUntilItemAnimationDone(bot : MP_UserInstanceProperties, token : int, max_wait : float = 7.5):
	var waited = 0.0
	while is_inside_tree() && token == bot_turn_token && is_instance_valid(bot) && waited < max_wait:
		if !bot.is_interacting_with_item && !bot.is_viewing_jammer:
			break
		await get_tree().create_timer(0.2, false).timeout
		waited += 0.2

func Bot_CompleteJammerSelection(bot : MP_UserInstanceProperties, token : int):
	await get_tree().create_timer(2.25, false).timeout
	if !is_inside_tree() or token != bot_turn_token or !is_instance_valid(bot) or !bot.is_viewing_jammer:
		return
	var candidates = []
	for p in instance_handler.instance_property_array:
		if p.socket_number != bot.socket_number && p.health_current > 0 && !p.is_jammed:
			candidates.append(p.socket_number)
	if candidates.is_empty():
		return
	var target_sock = candidates[randi_range(0, candidates.size() - 1)]
	var jam_pkt = {
		"packet category": "MP_PacketVerification",
		"packet alias": "secondary item interaction request",
		"sent_from": "client",
		"packet_id": 24,
		"sent_from_socket": bot.socket_number,
		"item_id": 3,
		"has_exit_animation": true,
		"item_selected_socket_number": target_sock,
		"item_selected_local_grid_index": 0,
	}
	packets.send_p2p_packet_directly_to_host(GlobalSteam.HOST_ID, jam_pkt)
	if GlobalVariables.mp_debugging:
		packets.PipeData(jam_pkt)

func RunBotTurnRoutine(bot : MP_UserInstanceProperties, token : int):
	await get_tree().create_timer(randf_range(1.2, 1.7), false).timeout
	if !Bot_IsStillActiveTurn(bot, token):
		return

	var known_shell = Bot_DeduceKnownShell()
	var max_items_this_turn = randi_range(1, 2)
	for _item_step in range(max_items_this_turn):
		if !Bot_IsStillActiveTurn(bot, token):
			return
		if known_shell == "":
			known_shell = Bot_DeduceKnownShell()
		var choice = Bot_PickItemToUse(bot, known_shell)
		if choice.is_empty():
			break
		var chosen_id = int(choice.item_id)
		var chosen_slot = int(choice.slot)
		var use_pkt = {
			"packet category": "MP_PacketVerification",
			"packet alias": "interact with item request",
			"sent_from": "client",
			"packet_id": 22,
			"item_socket_number": bot.socket_number,
			"local_grid_index": chosen_slot,
			"item_id": chosen_id,
			"stealing_item": false,
			"sent_from_socket": bot.socket_number,
		}
		packets.send_p2p_packet_directly_to_host(GlobalSteam.HOST_ID, use_pkt)
		if GlobalVariables.mp_debugging:
			packets.PipeData(use_pkt)

		if chosen_id == 2:
			known_shell = game_state.MAIN_active_sequence_dict.sequence_in_shotgun[0]
		elif chosen_id == 9:
			if known_shell == "live": known_shell = "blank"
			elif known_shell == "blank": known_shell = "live"
		elif chosen_id == 5:
			known_shell = ""
		elif chosen_id == 3:
			await Bot_CompleteJammerSelection(bot, token)
		elif chosen_id == 8:
			# Wait for Adrenaline injection to finish and enter stealing state
			await Bot_WaitUntilItemAnimationDone(bot, token, 5.0)
			await get_tree().create_timer(0.35, false).timeout
			if !is_inside_tree() or token != bot_turn_token or !is_instance_valid(bot) or !bot.is_stealing_item:
				break
			var invalid_steal = game_state.GetPropertyInvalidItems(bot)
			var steal_pool = []
			var contract_steal_pool = []
			for p in instance_handler.instance_property_array:
				if p.socket_number != bot.socket_number:
					game_state.EnsureSocketInventoryExists(p.socket_number)
					var opp_inv = game_state.MAIN_inventory_by_socket[p.socket_number]
					for s_idx in range(opp_inv.size()):
						if opp_inv[s_idx] != {}:
							var sid = int(opp_inv[s_idx].item_id)
							if sid != 8 && sid < invalid_steal.size() && !invalid_steal[sid]:
								var entry = {"socket": p.socket_number, "slot": s_idx, "item_id": sid}
								steal_pool.append(entry)
								if sid == GlobalVariables.ITEM_ID_GOD_CONTRACT:
									contract_steal_pool.append(entry)
			if !steal_pool.is_empty():
				var picked_steal = contract_steal_pool[randi_range(0, contract_steal_pool.size() - 1)] if !contract_steal_pool.is_empty() else steal_pool[randi_range(0, steal_pool.size() - 1)]
				var steal_pkt = {
					"packet category": "MP_PacketVerification",
					"packet alias": "interact with item request",
					"sent_from": "client",
					"packet_id": 22,
					"item_socket_number": picked_steal.socket,
					"local_grid_index": picked_steal.slot,
					"item_id": picked_steal.item_id,
					"stealing_item": true,
					"sent_from_socket": bot.socket_number,
				}
				packets.send_p2p_packet_directly_to_host(GlobalSteam.HOST_ID, steal_pkt)
				if GlobalVariables.mp_debugging:
					packets.PipeData(steal_pkt)
				if picked_steal.item_id == 2:
					known_shell = game_state.MAIN_active_sequence_dict.sequence_in_shotgun[0]
				elif picked_steal.item_id == 9:
					if known_shell == "live": known_shell = "blank"
					elif known_shell == "blank": known_shell = "live"
				elif picked_steal.item_id == 5:
					known_shell = ""
				elif picked_steal.item_id == 3:
					await Bot_CompleteJammerSelection(bot, token)

		await Bot_WaitUntilItemAnimationDone(bot, token, 7.5)
		await get_tree().create_timer(0.55, false).timeout

	if !Bot_IsStillActiveTurn(bot, token):
		return
	if known_shell == "":
		known_shell = Bot_DeduceKnownShell()

	# Pick up shotgun
	var pickup_pkt = {
		"packet category": "MP_PacketVerification",
		"packet alias": "pickup shotgun request",
		"sent_from": "client",
		"packet_id": 10,
		"sent_from_socket": bot.socket_number,
	}
	packets.send_p2p_packet_directly_to_host(GlobalSteam.HOST_ID, pickup_pkt)
	if GlobalVariables.mp_debugging:
		packets.PipeData(pickup_pkt)

	await get_tree().create_timer(1.65, false).timeout
	if !is_inside_tree() or token != bot_turn_token or !is_instance_valid(bot) or !bot.is_holding_shotgun or game_state.MAIN_running_win_routine:
		return

	# Choose target (self if blank is known or strongly favored and barrel isn't sawed off; otherwise an alive opponent)
	var alive_opponents = []
	var targetable_opponents = []
	for p in instance_handler.instance_property_array:
		if p.socket_number != bot.socket_number && p.health_current > 0:
			alive_opponents.append(p)
			if !game_state.IsTargetProtectedFromShotgun(bot.socket_number, p.socket_number):
				targetable_opponents.append(p)
	if alive_opponents.is_empty():
		return

	var seq_now : Array = game_state.MAIN_active_sequence_dict.get("sequence_in_shotgun", [])
	var blanks_now = 0
	for s in seq_now:
		if s == "blank": blanks_now += 1
	var blank_ratio = float(blanks_now) / float(maxi(1, seq_now.size()))

	var target_socket = -1
	if targetable_opponents.is_empty():
		target_socket = bot.socket_number
	elif !game_state.MAIN_barrel_sawed_off && (known_shell == "blank" or (known_shell == "" && blank_ratio >= 0.65)):
		target_socket = bot.socket_number
	else:
		# Slight preference for higher-HP opponents to keep 12-player games exciting
		targetable_opponents.sort_custom(func(a, b): return a.health_current > b.health_current)
		var top_pool_size = mini(targetable_opponents.size(), 3)
		target_socket = targetable_opponents[randi_range(0, top_pool_size - 1)].socket_number

	var aim_dir = GetDirection(bot.socket_number, target_socket)
	if aim_dir != "self":
		var look_pkt = {
			"packet category": "MP_PacketVerification",
			"packet alias": "look at user request",
			"sent_from": "client",
			"packet_id": 15,
			"sent_from_socket": bot.socket_number,
			"direction_to_look": aim_dir,
		}
		packets.send_p2p_packet_directly_to_host(GlobalSteam.HOST_ID, look_pkt)
		if GlobalVariables.mp_debugging:
			packets.PipeData(look_pkt)
		await get_tree().create_timer(0.55, false).timeout

	if !is_inside_tree() or token != bot_turn_token or !is_instance_valid(bot) or !bot.is_holding_shotgun:
		return

	var shoot_pkt = {
		"packet category": "MP_PacketVerification",
		"packet alias": "shoot user request",
		"sent_from": "client",
		"packet_id": 12,
		"sent_from_socket": bot.socket_number,
		"socket_to_shoot": target_socket,
	}
	packets.send_p2p_packet_directly_to_host(GlobalSteam.HOST_ID, shoot_pkt)
	if GlobalVariables.mp_debugging:
		packets.PipeData(shoot_pkt)

func GiveTurnPermissions(properties : MP_UserInstanceProperties):
	await get_tree().create_timer(.3, false).timeout
	if properties.is_active:
		properties.SetTurnControllerPrompts(true)
		properties.permissions.SetMainPermission(true)

func GetFirstTurn_Socket():
	var socket_to_return
	if game_state.MAIN_active_first_socket_to_die != -1:
		var first_socket_to_die_is_ingame = false
		for property in instance_handler.instance_property_array:
			if property.socket_number == game_state.MAIN_active_first_socket_to_die:
				first_socket_to_die_is_ingame = true
				break
		if first_socket_to_die_is_ingame:
			return game_state.MAIN_active_first_socket_to_die
	var randindex = randi_range(0, intermed.instance_handler.instance_property_array.size() - 1)
	socket_to_return = intermed.instance_handler.instance_property_array[randindex].socket_number
	return socket_to_return
	
func GetNextTurn_Socket(current_turn_socket : int, _direction_string : String = "CW"):
	var socket_array = []
	for i in intermed.instance_handler.instance_property_array:
		var appended = false
		if i.health_current != 0: 
			socket_array.append(i.socket_number)
			appended = true
		if i.socket_number == current_turn_socket && !appended:
			socket_array.append(i.socket_number)
	socket_array.sort()
	if socket_array.is_empty():
		return 0
	var index = 0
	if game_state.MAIN_active_turn_order == "CW":
		for i in range(socket_array.size()):
			if socket_array[i] == current_turn_socket:
				index = (i + 1) % socket_array.size()
				break
	else:
		for i in range(socket_array.size()):
			if socket_array[i] == current_turn_socket:
				index = posmod(i - 1, socket_array.size())
				break
	return socket_array[index]

func GenerateRandomRound():
	var num_of_users = instance_handler.instance_property_array.size()
	var health_r1 = 3
	var health_r2 = 5
	match num_of_users:
		2: 
			health_r1 = 3
			health_r2 = 4
		3:
			health_r1 = 4
			health_r2 = 5
		4:
			health_r1 = 3
			health_r2 = 5
		_:
			# 5..12 players: 3..5 starting charges keeps matches tense and balanced
			health_r1 = 3
			health_r2 = 5

	var starting_health = 0
	var setting_random = false
	var set = 0
	for round in GlobalVariables.active_match_customization_dictionary.round_property_array:
		if round.round_index == game_state.MAIN_active_round_index:
			if round.starting_health == -1:
				setting_random = true
			else:
				set = round.starting_health
	
	if setting_random:
		starting_health = randi_range(health_r1, health_r2)
	else:
		starting_health = set
	
	game_state.MAIN_active_round_dict = {
		"starting_health": starting_health,
	}

func GenerateRandomSequence():
	var num_of_users = instance_handler.instance_property_array.size()
	var selected_sequence_batch_array_copy_in_use = GetSelectedSequenceCopy(num_of_users)

	if selected_sequence_batch_array_copy_in_use.is_empty():
		game_state.MakeSequenceCopies()
		selected_sequence_batch_array_copy_in_use = GetSelectedSequenceCopy(num_of_users)
	
	var randomly_selected_sequence = selected_sequence_batch_array_copy_in_use[randi_range(0, selected_sequence_batch_array_copy_in_use.size() - 1)]
	selected_sequence_batch_array_copy_in_use.erase(randomly_selected_sequence)
	
	var sequence = []
	var setting_random = false
	var blanks = 0
	var lives = 0
	for round in GlobalVariables.active_match_customization_dictionary.round_property_array:
		if round.round_index == game_state.MAIN_active_round_index:
			for shell_load in round.shell_load_properties:
				if shell_load.sequence_index == game_state.MAIN_active_sequence_index_to_pull:
					if shell_load.number_of_blanks == -1 or shell_load.number_of_lives == -1:
						setting_random = true
					else:
						blanks = shell_load.number_of_blanks
						lives = shell_load.number_of_lives
	
	if setting_random:
		for i in randomly_selected_sequence.amount_shell_live:
			sequence.append("live")
		for i in randomly_selected_sequence.amount_shell_blank:
			sequence.append("blank")
	else:
		for i in lives:
			sequence.append("live")
		for i in blanks:
			sequence.append("blank")
		
	var shuffling_sequence = false
	var sequence_visible_shuffled = sequence.duplicate()
	var sequence_in_shotgun = sequence.duplicate()
	sequence_in_shotgun.shuffle()
	var dict = {
		"sequence": sequence,
		"sequence_visible": sequence_visible_shuffled,
		"sequence_in_shotgun": sequence_in_shotgun,
		"shuffling_visible_sequence": shuffling_sequence,
	}
	var dict_send = dict.duplicate(true)
	dict_send.erase("sequence_in_shotgun")
	game_state.MAIN_active_sequence_dict = dict
	game_state.MAIN_active_sequence_dict_send = dict_send

func GetSelectedSequenceCopy(for_user_amount : int):
	match for_user_amount:
		2:
			return game_state.MAIN_active_sequence_batch_array_copy_in_use_for_2
		3:
			return game_state.MAIN_active_sequence_batch_array_copy_in_use_for_3
		_:
			return game_state.MAIN_active_sequence_batch_array_copy_in_use_for_4

func GetRandomItemGrabAmount():
	var num_of_users = instance_handler.instance_property_array.size()
	var item_r1 = 2
	var item_r2 = 4
	match num_of_users:
		2: 
			item_r1 = 2
			item_r2 = 4
		3:
			item_r1 = 3
			item_r2 = 5
		4:
			item_r1 = 3
			item_r2 = 4
		_:
			item_r1 = 2
			item_r2 = 4
	
	var num_of_items_to_grab = 0
	var setting_random = false
	var set = 0
	
	for round in GlobalVariables.active_match_customization_dictionary.round_property_array:
		if round.round_index == game_state.MAIN_active_round_index:
			for shell_load in round.shell_load_properties:
				if shell_load.sequence_index == game_state.MAIN_active_sequence_index_to_pull:
					if shell_load.number_of_items == -1:
						setting_random = true
					else:
						set = shell_load.number_of_items
	
	if setting_random:
		num_of_items_to_grab = randi_range(item_r1, item_r2)
	else:
		num_of_items_to_grab = set
	game_state.MAIN_active_num_of_items_to_grab = num_of_items_to_grab

func GetDirection(self_socket, selected_socket):
	return GlobalVariables.GetRelativeDirection(int(self_socket), int(selected_socket))
