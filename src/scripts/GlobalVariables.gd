extends Node

const MAX_PLAYERS : int = 12
const MAX_SHELLS : int = 12
const ITEM_ID_GOD_CONTRACT : int = 11

var currentVersion_nr = "v2.2.0"
var currentVersion_hotfix = 6
var using_steam = true

var currentVersion = ""
var versuffix_steam = " (STEAM 12P MOD)"
var versuffix_itch = " (ITCH.IO 12P MOD)"

var active_table_slot_count : int = 4
var active_radial_offset : float = 0.0
var active_max_consecutive_shots : int = 0
var active_god_contract_enabled : bool = true
var active_god_contract_immunity_turns : int = 5
var lobby_bots : Array[Dictionary] = []
var next_bot_seq : int = 1
const BOT_NAME_POOL = ["RAM", "CROM", "BIT", "VOLT", "HEX", "FLUX", "KILO", "VEX", "ZED", "AXON", "CORE"]

var discord_link = "https://discord.gg/UdjMNaKkQe"

var using_gl = false
var controllerEnabled = false
var music_enabled = true
var current_button_hovered_over : Control

var colorblind = false
var colorblind_color = Color(1, 1, 0)
var greyscale_death = false
var looping_input_main = false
var looping_input_secondary = false
var cursor_state_after_toggle = false

var default_color_live = Color(1, 0.28, 0.29)
var default_color_blank = Color(0.29, 0.5, 1)
var colorblind_color_live = Color(1, 1, 1)
var colorblind_color_blank = Color(0.34, 0.34, 0.34)

var mp_debugging = false #mp debugging with temporary bots
var mp_printing_to_console = true #whether or not disconnect messages, etc are printed to console
var mp_debug_keys_enabled = false #whether or not the debug keys are enabled
var printing_packets = true #whether or not packets get logged
var sending_lobby_change_alerts_to_console = false #whether or not lobby status changes are sent to the console in lobby
var forcing_lobby_enter_from_main_menu = false #whether or not the game immediately goes to lobby scene from main menu
var message_to_forward = "" #message to forward through scenes, for instance a disconnect message
var original_volume_linear_interaction #original volume for bus 3 (interactions)
var original_volume_linear_music #original volume for bus 1 (music)
var debug_round_index_to_end_game_at : int #the game ends when this round index is met
var disband_lobby_after_exiting_main_scene = false #whether or not the lobby is disbanded when exiting to lobby scene from main
var exiting_to_lobby_after_inactivity = false  #when a user is inactive for a set amount of time, all users exit to the lobby
var timeouts_enabled = false #whether or not timeouts are enabled for adrenaline, turn, shotgun target selection, item grabbing, etc
var skipping_intro = false #whether or not to skip the intro
var lobby_id_found_in_command_line = 0 #lobby ID for when a player joins through an invite with the game closed
var running_short_intro_in_lobby_scene : bool = false #if the user is entering the lobby scene from mp main, or has a command line lobby ID, skip the bootup animation
var command_line_checked = false #whether or not the command line has been checked on running the game
var version_to_check : String = "" #full version string that includes major, minor, patch, hotfix
var steam_id_version_checked_array : Array[int] #array of steam IDs that have the version checked. this must match the steam lobby member array IDs
var returning_to_main_menu_on_popup_close : bool #whether or not closing the popup window will return the user to the main menu
var active_match_customization_dictionary : Dictionary #match customization dictionary that will be used in the game. gets cleared on game end etc
var stashed_match_customization_dictionary : Dictionary #match customization dictionary that will be stored in the current game session
var previous_match_customization_differences : Dictionary #previously active match customization differences that were received by the host

var debug_match_customization = {
	"number_of_rounds": 3,
	"skipping_intro": false,
	"round_property_array": [
		{
			"round_index": 0,
			"starting_health": -1,
			"item_properties": [
				{"item_id": 1, "max_per_player": 2, "max_on_table": 96, "is_ingame": true},
				{"item_id": 2, "max_per_player": 2, "max_on_table": 96, "is_ingame": true},
				{"item_id": 3, "max_per_player": 1, "max_on_table": 3, "is_ingame": true},
				{"item_id": 4, "max_per_player": 1, "max_on_table": 96, "is_ingame": true},
				{"item_id": 5, "max_per_player": 8, "max_on_table": 96, "is_ingame": true},
				{"item_id": 6, "max_per_player": 8, "max_on_table": 96, "is_ingame": true},
				{"item_id": 8, "max_per_player": 4, "max_on_table": 96, "is_ingame": true},
				{"item_id": 9, "max_per_player": 4, "max_on_table": 96, "is_ingame": true},
				{"item_id": 10, "max_per_player": 1, "max_on_table": 4, "is_ingame": true}],
			"shell_load_properties": [
				{"sequence_index": 0, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 1, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 2, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 3, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1}]},
		{
			"round_index": 1,
			"starting_health": -1,
			"item_properties": [
				{"item_id": 1, "max_per_player": 2, "max_on_table": 96, "is_ingame": true},
				{"item_id": 2, "max_per_player": 2, "max_on_table": 96, "is_ingame": true},
				{"item_id": 3, "max_per_player": 1, "max_on_table": 3, "is_ingame": true},
				{"item_id": 4, "max_per_player": 1, "max_on_table": 96, "is_ingame": true},
				{"item_id": 5, "max_per_player": 8, "max_on_table": 96, "is_ingame": true},
				{"item_id": 6, "max_per_player": 8, "max_on_table": 96, "is_ingame": true},
				{"item_id": 8, "max_per_player": 4, "max_on_table": 96, "is_ingame": true},
				{"item_id": 9, "max_per_player": 4, "max_on_table": 96, "is_ingame": true},
				{"item_id": 10, "max_per_player": 1, "max_on_table": 4, "is_ingame": true}],
			"shell_load_properties": [
				{"sequence_index": 0, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 1, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 2, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 3, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1}]},
		{
			"round_index": 2,
			"starting_health": -1,
			"item_properties": [
				{"item_id": 1, "max_per_player": 2, "max_on_table": 96, "is_ingame": true},
				{"item_id": 2, "max_per_player": 2, "max_on_table": 96, "is_ingame": true},
				{"item_id": 3, "max_per_player": 1, "max_on_table": 3, "is_ingame": true},
				{"item_id": 4, "max_per_player": 1, "max_on_table": 96, "is_ingame": true},
				{"item_id": 5, "max_per_player": 8, "max_on_table": 96, "is_ingame": true},
				{"item_id": 6, "max_per_player": 8, "max_on_table": 96, "is_ingame": true},
				{"item_id": 8, "max_per_player": 4, "max_on_table": 96, "is_ingame": true},
				{"item_id": 9, "max_per_player": 4, "max_on_table": 96, "is_ingame": true},
				{"item_id": 10, "max_per_player": 1, "max_on_table": 4, "is_ingame": true}],
			"shell_load_properties": [
				{"sequence_index": 0, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 1, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 2, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 3, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1}]}
	]
}

func _init():
	if not Engine.has_meta("mp12_pack_loaded"):
		Engine.set_meta("mp12_pack_loaded", true)
		var ext_pack = OS.get_executable_path().get_base_dir().path_join("mods/more_players_12p.pck")
		if FileAccess.file_exists(ext_pack):
			var ok = ProjectSettings.load_resource_pack(ext_pack, true)
			print("[12P Mod] Loaded external pack ", ext_pack, ": ", ok)

func _ready():
	if using_steam: currentVersion = currentVersion_nr + versuffix_steam
	else: currentVersion = currentVersion_nr + versuffix_itch
	debug_round_index_to_end_game_at = 2
	original_volume_linear_interaction = db_to_linear(AudioServer.get_bus_volume_db(3))
	original_volume_linear_music = db_to_linear(AudioServer.get_bus_volume_db(1))
	version_to_check = currentVersion_nr + "." + str(currentVersion_hotfix) + "+12P-v0.1"
	print("running full version name: ", version_to_check)
	if GlobalVariables.mp_debugging:
		TranslationServer.set_locale("EN")
		active_match_customization_dictionary = debug_match_customization

func IsBotID(uid : int) -> bool:
	return uid < -1

func ResolvePlayerName(uid : int, fallback : String = "") -> String:
	if uid == -1 or uid == 0:
		return fallback if fallback != "" else "N/A"
	if IsBotID(uid):
		if Engine.has_meta("mp12_bot_state"):
			var st = Engine.get_meta("mp12_bot_state")
			for b in st.get("bots", []):
				if int(b.get("steam_id", 0)) == uid:
					return str(b.get("steam_name", "BOT"))
		for b in lobby_bots:
			if int(b.get("steam_id", 0)) == uid:
				return str(b.get("steam_name", "BOT"))
		for m in GlobalSteam.LOBBY_MEMBERS:
			if int(m.get("steam_id", 0)) == uid:
				return str(m.get("steam_name", "BOT"))
		return fallback if fallback != "" else ("BOT #" + str(absi(uid) - 1000))
	var persona = Steam.getFriendPersonaName(uid)
	if persona != "":
		return persona
	for m in GlobalSteam.LOBBY_MEMBERS:
		if int(m.get("steam_id", 0)) == uid && str(m.get("steam_name", "")) != "":
			return str(m.get("steam_name"))
	return fallback if fallback != "" else "GAMBLER"

func GetTotalTableSlots(player_count : int) -> int:
	if player_count <= 4:
		return 4
	return clampi(player_count, 5, MAX_PLAYERS)

func GetRadialOffset(total_slots : int = -1) -> float:
	var slots = active_table_slot_count if total_slots <= 0 else total_slots
	if slots <= 4:
		return 0.0
	return maxf(0.0, (6.85 / tan(PI / float(slots))) - 6.05)

func GetSocketAngleY(socket_number : int, total_slots : int = -1) -> float:
	var slots = active_table_slot_count if total_slots <= 0 else total_slots
	if slots <= 0:
		slots = 4
	return -360.0 * float(socket_number) / float(slots)

func GetSocketBasis(socket_number : int, total_slots : int = -1) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(GetSocketAngleY(socket_number, total_slots)))

func GetSocketOriginOffset(socket_number : int, total_slots : int = -1) -> Vector3:
	var slots = active_table_slot_count if total_slots <= 0 else total_slots
	var r_ofs = GetRadialOffset(slots)
	return GetSocketBasis(socket_number, slots) * Vector3(r_ofs, 0.0, 0.0)

func GetSocketPointWorld(socket_number : int, local_point : Vector3, total_slots : int = -1) -> Vector3:
	var slots = active_table_slot_count if total_slots <= 0 else total_slots
	return GetSocketOriginOffset(socket_number, slots) + (GetSocketBasis(socket_number, slots) * local_point)

func GetLookYawBetweenSockets(observer_socket : int, target_socket : int, target_local_x : float = 10.5, total_slots : int = -1) -> float:
	if observer_socket == target_socket:
		return 90.0
	var slots = active_table_slot_count if total_slots <= 0 else total_slots
	var world_target = GetSocketPointWorld(target_socket, Vector3(target_local_x, 5.0, 0.0), slots)
	var obs_basis = GetSocketBasis(observer_socket, slots)
	var obs_origin = GetSocketOriginOffset(observer_socket, slots)
	var local_in_obs = obs_basis.inverse() * (world_target - obs_origin)
	var d = local_in_obs - Vector3(14.19, 8.56, 0.0)
	var raw_yaw = rad_to_deg(atan2(-d.x, -d.z))
	return 90.0 + wrapf(raw_yaw - 90.0, -180.0, 180.0)

func GetRelativeDirection(self_socket : int, selected_socket : int, total_slots : int = -1) -> String:
	if self_socket == selected_socket:
		return "self"
	var slots = active_table_slot_count if total_slots <= 0 else total_slots
	if slots <= 4:
		var diff4 = posmod(selected_socket - self_socket, 4)
		match diff4:
			1: return "left"
			2: return "forward"
			3: return "right"
		return "forward"
	var diff = posmod(selected_socket - self_socket, slots)
	var frac = float(diff) / float(slots)
	if frac < 0.36:
		return "left"
	elif frac <= 0.64:
		return "forward"
	else:
		return "right"

func GetRepresentativeSocketFromDirection(self_socket : int, selected_direction : String, total_slots : int = -1) -> int:
	var slots = active_table_slot_count if total_slots <= 0 else total_slots
	match selected_direction:
		"self":
			return self_socket
		"left":
			return posmod(self_socket + 1, slots)
		"forward":
			return posmod(self_socket + int(slots / 2), slots)
		"right":
			return posmod(self_socket - 1, slots)
	return self_socket

func _unhandled_input(event):
	if mp_debugging or mp_debug_keys_enabled:
		if event.is_action_pressed("debug_q"):
			SwapLanguage(false)
		if event.is_action_pressed("debug_e"):
			SwapLanguage(true)
		if event.is_action_pressed("-"):
			Engine.time_scale = .05
		if event.is_action_pressed(","):
			Engine.time_scale = 1
		if event.is_action_pressed("."):
			Engine.time_scale = 10
		if event.is_action_pressed("end"):
			Engine.time_scale = 0

var language_array = ["EN", "EE", "RU", "ES LATAM", "ES", "FR", "IT", "JA", "KO", "PL", "PT", "DE", "TR", "UA", "ZHS", "ZHT"]
var index = 0
func SwapLanguage(dir : bool):
	if dir:
		if index == language_array.size() - 1:
			index = 0
		else:
			index += 1
	else:
		if index == 0:
			index = language_array.size() - 1
		else:
			index -= 1
	TranslationServer.set_locale(language_array[index])
	print("setting locale to: ", language_array[index])
