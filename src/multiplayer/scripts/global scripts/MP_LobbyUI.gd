class_name MP_LobbyUI extends Node

const BotHelper = preload("res://multiplayer/scripts/MP_BotHelper.gd")

@export var packets : PacketManager
@export var cursor : MP_CursorManager
@export var lobby : LobbyManager
@export var match_customization : MP_MatchCustomization
@export var matchmaking : MP_Matchmaking
@export var ui_host : Array[Control]
@export var ui_member : Array[Control]
@export var cl_disable_on_steam_deck : Array[CanvasLayer]

@export_group("lobby scene intermediary")
@export var speaker_button_press : AudioStreamPlayer2D
@export var speaker_button_hover : AudioStreamPlayer2D
@export var lobby_manager : LobbyManager
@export_group("")

@export var ui_parent_lobby_home : Control
@export var ui_parent_match_customization : Control

@export var ui_button_host : Control
@export var ui_button_leave : Control
@export var ui_button_start_game : Control
@export var ui_copy_id : Control
@export var ui_join_with_id : Control
@export var ui_invite_friends : Control
@export var ui_skip_intro : Control
@export var ui_skip_intro_checkbox : Control
@export var ui_number_of_rounds : Label
@export var ui_checkbox_number_of_rounds_plus : Control
@export var ui_checkbox_number_of_rounds_minus : Control
@export var ui_checkbox_button_skip_intro : Button
@export var ui_check_skip_intro : Control
@export var ui_checking_animation : Control
@export var ui_parent_popup_window : Control
@export var ui_label_popup : Label
@export var ui_match_customization : Label
@export var ui_match_customization_first_focus : Control
@export var ui_search_for_lobbies : Control
@export var ui_friends_only_toggle : Control
@export var ui_friends_only_checkbox : Control
@export var ui_player_limit : Control
@export var ui_player_limit_label : Label
@export var parent_lobby_search : Control
@export var first_focus_lobby_search : Control

@export var button_class_popup_close : Control
@export var button_class_host : Control
@export var button_class_leave : Control
@export var button_class_start : Control

@export var pos_number_of_rounds_client : Vector2
@export var pos_number_of_rounds_host : Vector2
@export var pos_lobby_id_console_client : Vector2
@export var pos_lobby_id_console_host : Vector2
@export var ui_label_lobby_id_console : Control

@export var array_members : Array[Label]
@export var array_kick : Array[Control]
@export var array_circles : Array[Control]

@export var animator_popup : AnimationPlayer
@export var animator_intro : AnimationPlayer
@export var speaker_music : AudioStreamPlayer2D
@export var speaker_intro : AudioStreamPlayer2D
@export var speaker_info_change : AudioStreamPlayer2D
@export var speaker_enter_main : AudioStreamPlayer2D
@export var speaker_exit : AudioStreamPlayer2D
@export var viewblocker_main : Control
@export var animator_game_start : AnimationPlayer
@export var debug_timeouts_enabled : Control

var grid_boxes : Array[Control] = []
var circle_boxes : Array[Control] = []
var orig_member_pos : Array[Vector2] = []
var orig_member_scale : Array[Vector2] = []
var orig_kick_pos : Array[Vector2] = []
var orig_grid_pos : Array[Vector2] = []
var orig_grid_size : Array[Vector2] = []
var orig_circle_pos : Array[Vector2] = []
var custom_console_node : Control
var ui_btn_add_bot : Label
var ui_btn_fill_bots : Label
var ui_btn_clear_bots : Label
var expanded_slots_initialized = false

func _ready():
	if Steam.isSteamRunningOnSteamDeck():
		for cl in cl_disable_on_steam_deck:
			cl.visible = false
	
	SetupExpandedLobbySlots()
	GlobalVariables.cursor_state_after_toggle = false
	cursor.SetCursor(false, false)
	UpdatePlayerList()
	
	if GlobalVariables.running_short_intro_in_lobby_scene:
		ShortIntro()
		if GlobalSteam.LOBBY_ID > 0 && GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
			Steam.setLobbyJoinable(GlobalSteam.LOBBY_ID, true)
	else:
		LongIntro()
	GlobalVariables.running_short_intro_in_lobby_scene = false
	SetWidth()
	
	if GlobalSteam.LOBBY_ID == 0:
		match_customization.ClearMatchCustomizationUI()
	else:
		match_customization.UpdateMatchCustomizationUI(GlobalVariables.previous_match_customization_differences)

func SetupExpandedLobbySlots():
	if expanded_slots_initialized:
		return
	expanded_slots_initialized = true
	custom_console_node = ui_parent_lobby_home.get_node_or_null("customized match settings console")
	var grid_root = ui_parent_lobby_home.get_node_or_null("lobby member list grid")
	if grid_root != null:
		for idx in range(1, 5):
			var gb = grid_root.get_node_or_null("grid" + str(idx))
			if gb != null:
				grid_boxes.append(gb)
				orig_grid_pos.append(gb.position)
				orig_grid_size.append(gb.size)
		for idx in range(4):
			var cb = grid_root.get_node_or_null("grid_circle box" + str(idx))
			if cb != null:
				circle_boxes.append(cb)
				orig_circle_pos.append(cb.position)
	for i in range(4):
		orig_member_pos.append(array_members[i].position)
		orig_member_scale.append(array_members[i].scale)
		orig_kick_pos.append(array_kick[i].position)

	for i in range(4, GlobalVariables.MAX_PLAYERS):
		# Clone grid background box
		if grid_root != null && grid_boxes.size() > 0:
			var gb_clone : Control = grid_boxes[0].duplicate()
			gb_clone.name = "grid" + str(i + 1)
			grid_root.add_child(gb_clone)
			grid_boxes.append(gb_clone)
		# Clone circle indicator box
		if grid_root != null && circle_boxes.size() > 0:
			var cb_clone : Control = circle_boxes[1].duplicate()
			cb_clone.name = "grid_circle box" + str(i)
			grid_root.add_child(cb_clone)
			circle_boxes.append(cb_clone)
			array_circles.append(cb_clone.get_child(0))
		# Clone player name label
		var lbl_clone : Label = array_members[1].duplicate()
		lbl_clone.name = "player name here " + str(i)
		lbl_clone.text = ""
		ui_parent_lobby_home.add_child(lbl_clone)
		array_members.append(lbl_clone)
		# Clone kick button and bind dependencies BEFORE add_child triggers _ready()
		var kick_clone : Control = array_kick[1].duplicate()
		kick_clone.name = "kick button" + str(i)
		kick_clone.visible = false
		var btn_node = kick_clone.get_child(0)
		if btn_node != null && btn_node.get_child_count() > 0:
			var btn_class = btn_node.get_child(0)
			if btn_class is MP_ButtonClassMain:
				btn_class.ui_element_to_affect = kick_clone
				btn_class.lobby_manager = lobby_manager
				btn_class.cursor = cursor
				btn_class.speaker_button_press = speaker_button_press
				btn_class.speaker_button_hover = speaker_button_hover
				btn_class.active_cursor_manager = cursor
				btn_class.active_speaker_press = speaker_button_press
				btn_class.active_speaker_hover = speaker_button_hover
		ui_parent_lobby_home.add_child(kick_clone)
		array_kick.append(kick_clone)

	SetupBotButtons()

func MakeLobbyBotButton(btn_name : String, pipe_alias : String, pos : Vector2) -> Label:
	var lbl : Label = ui_player_limit_label.duplicate()
	lbl.name = btn_name
	lbl.position = pos
	lbl.visible = false
	for idx in range(lbl.get_child_count()):
		var ch = lbl.get_child(idx)
		if ch is TextureRect:
			ch.visible = false
		elif ch is Button && ch.get_child_count() > 0:
			var bcls = ch.get_child(0)
			if bcls is MP_ButtonClassMain:
				bcls.alias = pipe_alias
				bcls.sub_alias = ""
				bcls.ui_element_to_affect = lbl
				bcls.lobby_manager = lobby_manager
				bcls.cursor = cursor
				bcls.speaker_button_press = speaker_button_press
				bcls.speaker_button_hover = speaker_button_hover
				bcls.active_cursor_manager = cursor
				bcls.active_speaker_press = speaker_button_press
				bcls.active_speaker_hover = speaker_button_hover
	ui_parent_lobby_home.add_child(lbl)
	return lbl

func SetupBotButtons():
	if ui_player_limit_label == null:
		return
	ui_btn_add_bot = MakeLobbyBotButton("bot_add_button", "add bot", Vector2(396.0, 270.0))
	ui_btn_fill_bots = MakeLobbyBotButton("bot_fill_button", "fill bots", Vector2(396.0, 294.0))
	ui_btn_clear_bots = MakeLobbyBotButton("bot_clear_button", "clear bots", Vector2(396.0, 318.0))
	UpdateBotButtonsUI()

func UpdateBotButtonsUI():
	var show_bots = (GlobalSteam.LOBBY_ID != 0 && GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID)
	var is_ru = TranslationServer.get_locale() in ["RU", "UA"]
	var bot_count = BotHelper.get_bots().size()
	var cap = mini(GlobalSteam.lobby_player_limit, GlobalVariables.MAX_PLAYERS)
	var can_add = show_bots && (GlobalSteam.LOBBY_MEMBERS.size() < cap)
	if ui_btn_add_bot != null:
		ui_btn_add_bot.visible = can_add
		ui_btn_add_bot.text = "+ ДОБАВИТЬ БОТА" if is_ru else "+ ADD BOT"
	if ui_btn_fill_bots != null:
		ui_btn_fill_bots.visible = can_add
		ui_btn_fill_bots.text = ("ЗАПОЛНИТЬ БОТАМИ (%s)" % str(cap)) if is_ru else ("FILL BOTS (%s)" % str(cap))
	if ui_btn_clear_bots != null:
		ui_btn_clear_bots.visible = show_bots && (bot_count > 0)
		ui_btn_clear_bots.text = ("УБРАТЬ БОТОВ [%s]" % str(bot_count)) if is_ru else ("CLEAR BOTS [%s]" % str(bot_count))

func UpdateLobbySlotLayout():
	SetupExpandedLobbySlots()
	var slot_cap = GlobalVariables.MAX_PLAYERS
	if GlobalSteam.LOBBY_ID != 0:
		slot_cap = clampi(maxi(GlobalSteam.lobby_player_limit, GlobalSteam.LOBBY_MEMBERS.size()), 2, GlobalVariables.MAX_PLAYERS)
	else:
		slot_cap = 4
	var compact = (GlobalSteam.LOBBY_ID != 0 && slot_cap > 4)

	if custom_console_node != null:
		if compact:
			custom_console_node.position.x = 664.0
		elif GlobalSteam.LOBBY_ID != 0 && GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
			custom_console_node.position.x = 575.0
		else:
			custom_console_node.position.x = 369.0

	if !compact:
		for i in range(array_members.size()):
			var vis4 = (i < 4)
			array_members[i].visible = vis4
			if i < grid_boxes.size():
				grid_boxes[i].visible = vis4
			if i < circle_boxes.size():
				circle_boxes[i].visible = vis4
			if i < 4:
				array_members[i].position = orig_member_pos[i]
				array_members[i].scale = orig_member_scale[i]
				if i >= 1:
					array_kick[i].position = orig_kick_pos[i]
					array_kick[i].scale = Vector2.ONE
				if i < grid_boxes.size():
					grid_boxes[i].position = orig_grid_pos[i]
					grid_boxes[i].size = orig_grid_size[i]
				if i < circle_boxes.size():
					circle_boxes[i].position = orig_circle_pos[i]
		return

	# Compact 2-column x 6-row layout for 5..12 players inside y=[96..230]
	for i in range(array_members.size()):
		var in_limit = (i < slot_cap)
		var col = int(i / 6)
		var row = i % 6
		var col_x = 129.0 + float(col) * 268.0
		var row_y = 96.0 + float(row) * 22.0
		if i < grid_boxes.size():
			grid_boxes[i].visible = in_limit
			grid_boxes[i].position = Vector2(col_x - 124.0, row_y - 94.0)
			grid_boxes[i].size = Vector2(186.0, 22.0)
		array_members[i].visible = in_limit
		array_members[i].position = Vector2(col_x + 6.0, row_y + 1.0)
		array_members[i].scale = Vector2(0.30, 0.45)
		if i >= 1 && i < array_kick.size():
			array_kick[i].position = Vector2(col_x + 190.0, row_y - 1.0)
			array_kick[i].scale = Vector2(0.72, 0.68)
		if i < circle_boxes.size():
			circle_boxes[i].visible = in_limit
			circle_boxes[i].position = Vector2(5.0 + float(i) * 22.0, 141.0)

var prev_limit_drawn = -1
func _process(_delta):
	CheckHostLeave()
	CheckLobbyCopyPaste()
	CheckHostUI()
	CheckStartButton()
	FailsafeFocusUI()
	DebugLabel()
	CheckLowerConsolePosition()
	CheckSearchForLobbies()
	CheckFriendsOnlyToggle()
	UpdateBotButtonsUI()
	if GlobalSteam.LOBBY_ID > 0 && GlobalSteam.STEAM_ID != GlobalSteam.HOST_ID:
		var remote_lim = Steam.getLobbyData(GlobalSteam.LOBBY_ID, "player_limit")
		if remote_lim != "" && remote_lim.is_valid_int():
			GlobalSteam.lobby_player_limit = clampi(int(remote_lim), 2, GlobalVariables.MAX_PLAYERS)
	var cur_lim = GlobalSteam.lobby_player_limit if GlobalSteam.LOBBY_ID != 0 else 4
	if cur_lim != prev_limit_drawn:
		prev_limit_drawn = cur_lim
		UpdateLobbySlotLayout()

func DebugLabel():
	debug_timeouts_enabled.visible = GlobalVariables.timeouts_enabled

func CheckLowerConsolePosition():
	if GlobalSteam.LOBBY_ID != 0 && GlobalSteam.HOST_ID == GlobalSteam.STEAM_ID:
		ui_label_lobby_id_console.position = pos_lobby_id_console_host
	else:
		ui_label_lobby_id_console.position = pos_lobby_id_console_client

func CheckSearchForLobbies():
	ui_search_for_lobbies.visible = GlobalSteam.LOBBY_ID == 0

func CheckFriendsOnlyToggle():
	if GlobalSteam.LOBBY_ID != 0:
		ui_friends_only_toggle.visible = GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID
		ui_player_limit.visible = GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID
		if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
			ui_player_limit_label.text = "PLAYER LIMIT: %s" % str(GlobalSteam.lobby_player_limit)
		ui_friends_only_checkbox.visible = GlobalSteam.is_lobby_friends_only
	else:
		ui_friends_only_toggle.visible = false
		ui_player_limit.visible = false

func GetFirstUIFocus():
	if GlobalSteam.LOBBY_ID == 0:
		return button_class_host
	return button_class_leave

var fs_focus_ui = false
func FailsafeFocusUI():
	if !fs_focus_ui:
		if cursor.controller.previousFocus == button_class_start && button_class_start.get_parent().visible == false:
			if GlobalVariables.controllerEnabled or cursor.controller_active:
				GetFirstUIFocus().grab_focus()
			cursor.controller.previousFocus = GetFirstUIFocus()
			fs_focus_ui = true

func EnterMatchCustomization():
	ui_parent_lobby_home.visible = false
	ui_parent_match_customization.visible = true
	match_customization.OnMatchCustomizationEnter()
	if GlobalVariables.controllerEnabled or cursor.controller_active:
		ui_match_customization_first_focus.grab_focus()
	cursor.controller.previousFocus = ui_match_customization_first_focus

func EnterLobbySearch():
	ui_parent_lobby_home.visible = false
	parent_lobby_search.visible = true
	if GlobalVariables.controllerEnabled or cursor.controller_active:
		first_focus_lobby_search.grab_focus()
	cursor.controller.previousFocus = first_focus_lobby_search
	matchmaking.OnLobbySearchEnter()

func ExitLobbySearch():
	parent_lobby_search.visible = false
	ui_parent_lobby_home.visible = true
	if GlobalVariables.controllerEnabled or cursor.controller_active:
		GetFirstUIFocus().grab_focus()
	cursor.controller.previousFocus = GetFirstUIFocus()

func ExitMatchCustomization():
	ui_parent_match_customization.visible = false
	ui_parent_lobby_home.visible = true
	if GlobalVariables.controllerEnabled or cursor.controller_active:
		GetFirstUIFocus().grab_focus()
	cursor.controller.previousFocus = GetFirstUIFocus()

func ShortIntro():
	await get_tree().create_timer(.1, false).timeout
	animator_intro.play("short intro")
	speaker_music.play()
	await get_tree().create_timer(2.5, false).timeout
	GlobalVariables.cursor_state_after_toggle = true
	cursor.SetCursor(true, true)
	if !lobby.viewing_popup:
		if GlobalVariables.controllerEnabled:
			GetFirstUIFocus().grab_focus()
		cursor.controller.previousFocus = GetFirstUIFocus()
	await get_tree().create_timer(.3, false).timeout
	if GlobalVariables.lobby_id_found_in_command_line != 0:
		lobby.join_lobby(GlobalVariables.lobby_id_found_in_command_line)

func LongIntro():
	await get_tree().create_timer(.1, false).timeout
	animator_intro.play("intro1")
	speaker_music.play()
	speaker_intro.play()
	await get_tree().create_timer(7, false).timeout
	GlobalVariables.cursor_state_after_toggle = true
	cursor.SetCursor(true, true)
	if GlobalVariables.controllerEnabled:
		GetFirstUIFocus().grab_focus()
	cursor.controller.previousFocus = GetFirstUIFocus()

var prev_members = []
var fs = false
var playing_info_change_sound = true
func UpdatePlayerList():
	SetupExpandedLobbySlots()
	UpdateLobbySlotLayout()
	CheckAllVersions()
	var members = GlobalSteam.LOBBY_MEMBERS.duplicate()
	if members.size() != prev_members.size() && fs:
		speaker_info_change.pitch_scale = randf_range(0.2, .3)
		if playing_info_change_sound: speaker_info_change.play()
	prev_members = members
	for i in range(array_members.size()):
		array_members[i].text = ""
		if i < array_kick.size():
			array_kick[i].visible = false
		if i < array_circles.size():
			array_circles[i].visible = false
	for i in range(mini(members.size(), array_members.size())):
		array_members[i].text = GlobalSteam.LOBBY_MEMBERS[i]["steam_name"].left(16)
		if i < array_circles.size():
			array_circles[i].visible = true
		if i != 0 && GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID && i < array_kick.size(): 
			array_kick[i].visible = true
			array_kick[i].get_child(0).get_child(0).sub_alias = str(members[i].steam_id)
	fs = true

func ShowPopupWindow(with_message : String):
	await get_tree().create_timer(.1, false).timeout
	lobby.viewing_popup = true
	animator_popup.play("show")
	ui_label_popup.text = with_message
	ui_parent_popup_window.visible = true
	if GlobalVariables.controllerEnabled or cursor.controller_active:
		button_class_popup_close.grab_focus()
	cursor.controller.previousFocus = button_class_popup_close

func ClosePopupWindow():
	if GlobalVariables.returning_to_main_menu_on_popup_close:
		ExitAfterClosingPopupWindow()
		GlobalVariables.returning_to_main_menu_on_popup_close = false
	lobby.viewing_popup = false
	animator_popup.play("hide")
	await get_tree().create_timer(.26, false).timeout
	ui_parent_popup_window.visible = false
	if GlobalVariables.controllerEnabled or cursor.controller_active:
		GetFirstUIFocus().grab_focus()
	cursor.controller.previousFocus = GetFirstUIFocus()

func ExitAfterClosingPopupWindow():
	await get_tree().create_timer(.2, false).timeout
	ExitToMainMenu()

func OpenDiscordLink():
	OS.shell_open(GlobalVariables.discord_link)

func SetWidth():
	var x = 94
	match TranslationServer.get_locale():
		"TR": x = 111
		"EE": x = 126
		"EN": x = 94
		"RU": x = 104
	for k in array_kick:
		k.size = Vector2(x, k.size.y)

var all_versions_matching = false
func CheckAllVersions():
	var steam_ids_currently_connected = []
	for member in GlobalSteam.LOBBY_MEMBERS:
		steam_ids_currently_connected.append(member.steam_id)
	var c = 0
	for steam_id in steam_ids_currently_connected:
		if steam_id in GlobalVariables.steam_id_version_checked_array:
			c += 1
	all_versions_matching = (c == steam_ids_currently_connected.size())

func CheckStartButton():
	if GlobalSteam.LOBBY_ID != 0 && GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
		if all_versions_matching && GlobalSteam.LOBBY_MEMBERS.size() > 1:
			ui_button_start_game.visible = true
			ui_checking_animation.visible = false
		elif all_versions_matching && GlobalSteam.LOBBY_MEMBERS.size() <= 1:
			ui_button_start_game.visible = false
			ui_checking_animation.visible = false
			fs_focus_ui = false
		elif !all_versions_matching && GlobalSteam.LOBBY_MEMBERS.size() > 1:
			ui_button_start_game.visible = false
			ui_checking_animation.visible = true
			fs_focus_ui = false
	else:
		ui_button_start_game.visible = false
		ui_checking_animation.visible = false
		fs_focus_ui = false

func CheckHostLeave():
	ui_button_host.visible = GlobalSteam.LOBBY_ID == 0
	ui_button_leave.visible = GlobalSteam.LOBBY_ID != 0

func CheckHostUI():
	if GlobalVariables.mp_debugging:
		ui_match_customization.visible = true
		return
	ui_match_customization.visible = (GlobalSteam.LOBBY_ID != 0 && GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID)

func SetupMainSceneLoad():
	GlobalVariables.cursor_state_after_toggle = false
	cursor.SetCursor(false, false)
	speaker_music.stop()
	speaker_enter_main.play()
	animator_intro.play("outro fade in effect")
	animator_game_start.play("show")
	await get_tree().create_timer(3, false).timeout
	speaker_exit.play()
	animator_intro.play("outro cut out")
	await get_tree().create_timer(.60, false).timeout
	viewblocker_main.visible = true

func ExitToMainMenu():
	playing_info_change_sound = false
	lobby.leave_lobby()
	speaker_music.stop()
	GlobalVariables.cursor_state_after_toggle = false
	cursor.SetCursor(false, false)
	speaker_exit.play()
	animator_intro.play("outro cut out")
	await get_tree().create_timer(.60, false).timeout
	viewblocker_main.visible = true
	await get_tree().create_timer(.2, false).timeout
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func CheckLobbyCopyPaste():
	if GlobalSteam.LOBBY_ID == 0:
		ui_copy_id.visible = false
		ui_join_with_id.visible = true
		ui_invite_friends.visible = false
	else:
		ui_copy_id.visible = true
		ui_join_with_id.visible = false
		ui_invite_friends.visible = true
