class_name MP_MatchCustomization extends Node

@export var packets : PacketManager
@export var lobby_ui : MP_LobbyUI
@export var item_property_branch_array : Array[MP_MatchCustomization_ItemProperties]
@export var sequence_property_branch_array : Array[MP_MatchCustomization_ItemProperties]
@export var charge_array : Array[TextureRect]
@export var label_number_of_rounds : Label
@export var label_editing_current_round : Label
@export var label_starting_health : Label
@export var checkmark_skipping_intro : TextureRect
@export var label_changed_customizations : Label
@export var speaker_press : AudioStreamPlayer2D

var editing_current_round = 0
var right_click_down = false

var label_max_consecutive_shots : Label = null
var label_god_contract_setting : Label = null
var checkmark_god_contract : TextureRect = null
var extra_controls_built : bool = false

var default_customization_dictionary : Dictionary = {
	"number_of_rounds": 3,
	"skipping_intro": false,
	"max_consecutive_shots": 0,
	"god_contract_enabled": true,
	"god_contract_immunity_turns": 5,
	"round_property_array": [
		{
			"round_index": 0,
			"starting_health": -1,
			"item_properties": [
				{"item_id": 1, "max_per_player": 2, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 2, "max_per_player": 2, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 3, "max_per_player": 1, "max_on_table": 2, "is_ingame": true}, 
				{"item_id": 4, "max_per_player": 1, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 5, "max_per_player": 8, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 6, "max_per_player": 8, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 8, "max_per_player": 4, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 9, "max_per_player": 4, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 10, "max_per_player": 1, "max_on_table": 2, "is_ingame": true}],
			"shell_load_properties": [
				{"sequence_index": 0, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 1, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 2, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 3, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1}]},
		{
			"round_index": 1,
			"starting_health": -1,
			"item_properties": [
				{"item_id": 1, "max_per_player": 2, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 2, "max_per_player": 2, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 3, "max_per_player": 1, "max_on_table": 2, "is_ingame": true}, 
				{"item_id": 4, "max_per_player": 1, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 5, "max_per_player": 8, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 6, "max_per_player": 8, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 8, "max_per_player": 4, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 9, "max_per_player": 4, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 10, "max_per_player": 1, "max_on_table": 2, "is_ingame": true}],
			"shell_load_properties": [
				{"sequence_index": 0, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 1, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 2, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 3, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1}]},
		{
			"round_index": 2,
			"starting_health": -1,
			"item_properties": [
				{"item_id": 1, "max_per_player": 2, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 2, "max_per_player": 2, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 3, "max_per_player": 1, "max_on_table": 2, "is_ingame": true}, 
				{"item_id": 4, "max_per_player": 1, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 5, "max_per_player": 8, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 6, "max_per_player": 8, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 8, "max_per_player": 4, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 9, "max_per_player": 4, "max_on_table": 32, "is_ingame": true}, 
				{"item_id": 10, "max_per_player": 1, "max_on_table": 2, "is_ingame": true}],
			"shell_load_properties": [
				{"sequence_index": 0, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 1, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 2, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1},
				{"sequence_index": 3, "number_of_blanks": -1, "number_of_lives": -1, "number_of_items": -1}]}
	]
}

var active_customization_dictionary : Dictionary = {}

func EnsureNewFields(dict : Dictionary):
	if !dict.has("max_consecutive_shots"):
		dict["max_consecutive_shots"] = 0
	if !dict.has("god_contract_enabled"):
		dict["god_contract_enabled"] = true
	if !dict.has("god_contract_immunity_turns"):
		dict["god_contract_immunity_turns"] = 5

func _ready():
	if GlobalVariables.active_match_customization_dictionary == {}:
		GlobalVariables.active_match_customization_dictionary = default_customization_dictionary.duplicate(true)
	else:
		EnsureNewFields(GlobalVariables.active_match_customization_dictionary)
	SyncActiveGlobalsFromDict(GlobalVariables.active_match_customization_dictionary)
	SetupExtraCustomizationControls()

func SyncActiveGlobalsFromDict(dict : Dictionary):
	GlobalVariables.active_max_consecutive_shots = int(dict.get("max_consecutive_shots", 0))
	GlobalVariables.active_god_contract_enabled = bool(dict.get("god_contract_enabled", true))
	GlobalVariables.active_god_contract_immunity_turns = int(dict.get("god_contract_immunity_turns", 5))

func _clone_custom_box(template_box : Control, parent_ctrl : Control, pos : Vector2, pipe_alias : String, scroll_up_alias : String = "", scroll_down_alias : String = "") -> Control:
	var box : Control = template_box.duplicate()
	box.position = pos
	if box.get_child_count() > 0 && box.get_child(0) is Button:
		var btn : Button = box.get_child(0)
		if btn.get_child_count() > 0 && btn.get_child(0) is MP_ButtonClassMain:
			var bcls : MP_ButtonClassMain = btn.get_child(0)
			bcls.ui_element_to_affect = box
			bcls.match_customization = self
			bcls.is_related_to_customization = true
			if scroll_up_alias != "" && scroll_down_alias != "":
				bcls.mouse_wheel_enabled = true
			if bcls.get_child_count() > 0 && bcls.get_child(0) is MP_MatchCustomization_Branch:
				var br : MP_MatchCustomization_Branch = bcls.get_child(0)
				br.alias = pipe_alias
				br.alias_scroll_up = scroll_up_alias
				br.alias_scroll_down = scroll_down_alias
	parent_ctrl.add_child(box)
	return box

func SetupExtraCustomizationControls():
	if extra_controls_built or label_number_of_rounds == null or checkmark_skipping_intro == null:
		return
	var round_props = label_number_of_rounds.get_parent()
	if round_props == null:
		return
	var custom_root = round_props.get_parent() as Control
	if custom_root == null:
		return
	var box_minus_tpl = round_props.get_node_or_null("box_number of rounds minus c") as Control
	var box_plus_tpl = round_props.get_node_or_null("box_number of rounds plus c") as Control
	var box_chk_tpl = checkmark_skipping_intro.get_parent() as Control
	if box_minus_tpl == null or box_plus_tpl == null or box_chk_tpl == null:
		return

	extra_controls_built = true
	var holder := Control.new()
	holder.name = "mp12_extra_match_rules"
	holder.position = Vector2(352.0, 412.0)
	custom_root.add_child(holder)

	# Row 1: Max consecutive shots into the same target (OFF / 1..10)
	_clone_custom_box(box_minus_tpl, holder, Vector2(0.0, 4.0), "max consecutive shots minus", "max consecutive shots plus", "max consecutive shots minus")
	_clone_custom_box(box_plus_tpl, holder, Vector2(24.0, 4.0), "max consecutive shots plus", "max consecutive shots plus", "max consecutive shots minus")
	label_max_consecutive_shots = label_number_of_rounds.duplicate()
	label_max_consecutive_shots.position = Vector2(48.0, 0.0)
	label_max_consecutive_shots.scale = Vector2(0.32, 0.54)
	holder.add_child(label_max_consecutive_shots)

	# Row 2: God's Contract toggle + Immunity duration in turns (0..15, default 5)
	var chk_box = _clone_custom_box(box_chk_tpl, holder, Vector2(0.0, 32.0), "toggle god contract")
	for ch in chk_box.get_children():
		if ch is TextureRect:
			checkmark_god_contract = ch
			break
	_clone_custom_box(box_minus_tpl, holder, Vector2(24.0, 32.0), "god immunity minus", "god immunity plus", "god immunity minus")
	_clone_custom_box(box_plus_tpl, holder, Vector2(48.0, 32.0), "god immunity plus", "god immunity plus", "god immunity minus")
	label_god_contract_setting = label_number_of_rounds.duplicate()
	label_god_contract_setting.position = Vector2(72.0, 28.0)
	label_god_contract_setting.scale = Vector2(0.32, 0.54)
	holder.add_child(label_god_contract_setting)

func _input(event):
	if event.is_action_pressed("right_click2"):
		if GlobalVariables.current_button_hovered_over != null:
			right_click_down = true
			GlobalVariables.current_button_hovered_over.get_child(0).OnRightClick()
	if event.is_action_released("right_click2"):
		right_click_down = false
		fs2 = false
	if event.is_action_pressed("scroll_up"):
		if GlobalVariables.current_button_hovered_over != null:
			GlobalVariables.current_button_hovered_over.get_child(0).OnMouseWheelUp()
	if event.is_action_pressed("scroll_down"):
		if GlobalVariables.current_button_hovered_over != null:
			GlobalVariables.current_button_hovered_over.get_child(0).OnMouseWheelDown()

func _process(_delta):
	if GlobalVariables.current_button_hovered_over == null:
		right_click_down = false
	checking = right_click_down
	if !right_click_down && !fs2:
		StopHold()
		fs2 = true
	CheckHold()

var t = 0.0
var threshold = 0.3
var checking = false
var fs1 = false
var fs2 = false
func CheckHold():
	if checking:
		t += get_process_delta_time()
	if t > threshold && !fs1:
		if !GlobalVariables.looping_input_main:
			StartHold()
			fs1 = true

func StartHold():
	GlobalVariables.looping_input_secondary = true
	fs2 = false
	looping = true
	LoopInput()

func StopHold():
	GlobalVariables.looping_input_secondary = false
	looping = false
	t = 0
	fs1 = false

var looping = false
var input_loop_delay = .06
func LoopInput():
	while looping:
		if GlobalVariables.current_button_hovered_over != null:
			GlobalVariables.current_button_hovered_over.get_child(0).OnRightClick()
		await get_tree().create_timer(input_loop_delay, false).timeout

func OnMatchCustomizationEnter():
	SetupExtraCustomizationControls()
	editing_current_round = 0
	GetInitialCustomization()
	UpdateDisplay_EditingRound()
	CustomizationDictionary_SetUI(active_customization_dictionary)

func GetInitialCustomization():
	if GlobalVariables.stashed_match_customization_dictionary == {}:
		active_customization_dictionary = default_customization_dictionary.duplicate(true)
	else:
		active_customization_dictionary = GlobalVariables.stashed_match_customization_dictionary.duplicate(true)
	EnsureNewFields(active_customization_dictionary)

func Pipe(alias : String, match_customization_branch : MP_MatchCustomization_Branch):
	EnsureNewFields(active_customization_dictionary)
	match alias:
		"editing round plus":
			if editing_current_round != 2:
				editing_current_round += 1
			UpdateDisplay_EditingRound()
		"editing round minus":
			if editing_current_round != 0:
				editing_current_round -= 1
			UpdateDisplay_EditingRound()
		"number of rounds plus":
			if active_customization_dictionary.number_of_rounds != 3:
				active_customization_dictionary.number_of_rounds += 1
				speaker_press.play()
		"number of rounds minus":
			if active_customization_dictionary.number_of_rounds != 1:
				active_customization_dictionary.number_of_rounds -= 1
				speaker_press.play()
		"max consecutive shots plus":
			if int(active_customization_dictionary.max_consecutive_shots) < 10:
				active_customization_dictionary.max_consecutive_shots = int(active_customization_dictionary.max_consecutive_shots) + 1
				speaker_press.play()
		"max consecutive shots minus":
			if int(active_customization_dictionary.max_consecutive_shots) > 0:
				active_customization_dictionary.max_consecutive_shots = int(active_customization_dictionary.max_consecutive_shots) - 1
				speaker_press.play()
		"toggle god contract":
			active_customization_dictionary.god_contract_enabled = !bool(active_customization_dictionary.god_contract_enabled)
			speaker_press.play()
		"god immunity plus":
			if int(active_customization_dictionary.god_contract_immunity_turns) < 15:
				active_customization_dictionary.god_contract_immunity_turns = int(active_customization_dictionary.god_contract_immunity_turns) + 1
				speaker_press.play()
		"god immunity minus":
			if int(active_customization_dictionary.god_contract_immunity_turns) > 0:
				active_customization_dictionary.god_contract_immunity_turns = int(active_customization_dictionary.god_contract_immunity_turns) - 1
				speaker_press.play()
		"starting health plus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					if round.starting_health != 6:
						if round.starting_health == -1: 
							round.starting_health = 0
						round.starting_health += 1
						speaker_press.play()
		"starting health minus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					if round.starting_health != 1 && round.starting_health != 0 && round.starting_health != -1:
						round.starting_health -= 1
						speaker_press.play()
		"starting health random":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					round.starting_health = -1
					speaker_press.play()
		"skip intro":
			active_customization_dictionary.skipping_intro = !active_customization_dictionary.skipping_intro
		"item per player plus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for item_property in round.item_properties:
						if item_property.item_id == match_customization_branch.assigned_item_id:
							if item_property.max_per_player != 8:
								item_property.max_per_player += 1
								speaker_press.play()
		"item per player minus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for item_property in round.item_properties:
						if item_property.item_id == match_customization_branch.assigned_item_id:
							if item_property.max_per_player != 1:
								item_property.max_per_player -= 1
								speaker_press.play()
		"item max on table plus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for item_property in round.item_properties:
						if item_property.item_id == match_customization_branch.assigned_item_id:
							if item_property.max_on_table < 96:
								item_property.max_on_table += 1
								speaker_press.play()
		"item max on table minus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for item_property in round.item_properties:
						if item_property.item_id == match_customization_branch.assigned_item_id:
							if item_property.max_on_table != 1:
								item_property.max_on_table -= 1
								speaker_press.play()
		"is ingame":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for item_property in round.item_properties:
						if item_property.item_id == match_customization_branch.assigned_item_id:
							item_property.is_ingame = !item_property.is_ingame
		"shell sequence random":
			for round in active_customization_dictionary.round_property_array:
				for shell_load in round.shell_load_properties:
					if shell_load.sequence_index == match_customization_branch.assigned_sequence_index:
						shell_load.number_of_blanks = -1
						shell_load.number_of_lives = -1
		"number of blanks plus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for shell_load in round.shell_load_properties:
						if shell_load.sequence_index == match_customization_branch.assigned_sequence_index:
							if shell_load.number_of_blanks == -1:
								shell_load.number_of_blanks = 1
								shell_load.number_of_lives = 0
								speaker_press.play()
							elif (shell_load.number_of_blanks + shell_load.number_of_lives) < GlobalVariables.MAX_SHELLS:
								shell_load.number_of_blanks += 1
								speaker_press.play()
		"number of blanks minus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for shell_load in round.shell_load_properties:
						if shell_load.sequence_index == match_customization_branch.assigned_sequence_index:
							if (shell_load.number_of_lives + shell_load.number_of_blanks) != 1:
								if shell_load.number_of_blanks != -1 && shell_load.number_of_blanks != 0:
									shell_load.number_of_blanks -= 1
									speaker_press.play()
		"number of lives plus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for shell_load in round.shell_load_properties:
						if shell_load.sequence_index == match_customization_branch.assigned_sequence_index:
							if shell_load.number_of_lives == -1:
								shell_load.number_of_lives = 1
								shell_load.number_of_blanks = 0
								speaker_press.play()
							elif (shell_load.number_of_blanks + shell_load.number_of_lives) < GlobalVariables.MAX_SHELLS:
								shell_load.number_of_lives += 1
								speaker_press.play()
		"number of lives minus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for shell_load in round.shell_load_properties:
						if shell_load.sequence_index == match_customization_branch.assigned_sequence_index:
							if (shell_load.number_of_lives + shell_load.number_of_blanks) != 1:
								if shell_load.number_of_lives != -1 && shell_load.number_of_lives != 0:
									shell_load.number_of_lives -= 1
									speaker_press.play()
		"number of items plus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for shell_load in round.shell_load_properties:
						if shell_load.sequence_index == match_customization_branch.assigned_sequence_index:
							if shell_load.number_of_items != 8:
								shell_load.number_of_items += 1
								speaker_press.play()
		"number of items minus":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for shell_load in round.shell_load_properties:
						if shell_load.sequence_index == match_customization_branch.assigned_sequence_index:
							if shell_load.number_of_items != 0 && shell_load.number_of_items != -1:
								shell_load.number_of_items -= 1
								speaker_press.play()
		"number of items random":
			for round in active_customization_dictionary.round_property_array:
				if round.round_index == editing_current_round:
					for shell_load in round.shell_load_properties:
						if shell_load.sequence_index == match_customization_branch.assigned_sequence_index:
							shell_load.number_of_items = -1
		"revert to default":
			active_customization_dictionary = default_customization_dictionary.duplicate(true)
		"cancel changes":
			lobby_ui.ExitMatchCustomization()
		"save changes and return":
			GlobalVariables.stashed_match_customization_dictionary = active_customization_dictionary.duplicate(true)
			CheckMatchCustomizationDifferences()
			lobby_ui.ExitMatchCustomization()
	CustomizationDictionary_SetUI(active_customization_dictionary)

func CheckMatchCustomizationDifferences():
	if GlobalVariables.stashed_match_customization_dictionary == {}:
		GlobalVariables.stashed_match_customization_dictionary = default_customization_dictionary.duplicate(true)
	EnsureNewFields(GlobalVariables.stashed_match_customization_dictionary)
	if (GlobalSteam.HOST_ID != GlobalSteam.STEAM_ID) && !GlobalVariables.mp_debugging: return
	GlobalVariables.active_match_customization_dictionary = GlobalVariables.stashed_match_customization_dictionary.duplicate(true)
	SyncActiveGlobalsFromDict(GlobalVariables.active_match_customization_dictionary)
	var skipping_intro : bool = GlobalVariables.active_match_customization_dictionary.skipping_intro
	var number_of_rounds : int = GlobalVariables.active_match_customization_dictionary.number_of_rounds
	var item_distribution_changed : bool = ItemDistributionChanged(default_customization_dictionary, GlobalVariables.active_match_customization_dictionary)
	var starting_health_changed : bool = StartingHealthChanged(default_customization_dictionary, GlobalVariables.active_match_customization_dictionary)
	var shell_sequence_changed : bool = ShellSequenceChanged(default_customization_dictionary, GlobalVariables.active_match_customization_dictionary)
	var packet = {
		"packet category": "MP_LobbyManager",
		"packet alias": "update match customization",
		"sent_from": "host",
		"packet_id": 34,
		"skipping_intro": skipping_intro,
		"number_of_rounds": number_of_rounds,
		"item_distribution_changed": item_distribution_changed,
		"starting_health_changed": starting_health_changed,
		"shell_sequence_changed": shell_sequence_changed,
		"max_consecutive_shots": GlobalVariables.active_max_consecutive_shots,
		"god_contract_enabled": GlobalVariables.active_god_contract_enabled,
		"god_contract_immunity_turns": GlobalVariables.active_god_contract_immunity_turns,
	}
	packets.send_p2p_packet(0, packet)
	packets.PipeData(packet)

func ReceivePacket_MatchCustomization(packet : Dictionary):
	UpdateMatchCustomizationUI(packet)

func UpdateMatchCustomizationUI(dict : Dictionary):
	if dict == {}: 
		GlobalVariables.skipping_intro = false
		GlobalVariables.debug_round_index_to_end_game_at = 2
		GlobalVariables.active_max_consecutive_shots = 0
		GlobalVariables.active_god_contract_enabled = true
		GlobalVariables.active_god_contract_immunity_turns = 5
		return
	GlobalVariables.skipping_intro = dict.skipping_intro
	GlobalVariables.debug_round_index_to_end_game_at = dict.number_of_rounds - 1
	if dict.has("max_consecutive_shots"):
		GlobalVariables.active_max_consecutive_shots = int(dict.max_consecutive_shots)
	if dict.has("god_contract_enabled"):
		GlobalVariables.active_god_contract_enabled = bool(dict.god_contract_enabled)
	if dict.has("god_contract_immunity_turns"):
		GlobalVariables.active_god_contract_immunity_turns = int(dict.god_contract_immunity_turns)
	GlobalVariables.previous_match_customization_differences = dict.duplicate()

	var max_shots := int(dict.get("max_consecutive_shots", 0))
	var god_on := bool(dict.get("god_contract_enabled", true))
	var god_turns := int(dict.get("god_contract_immunity_turns", 5))
	var extra_changed := (max_shots != 0) or (!god_on) or (god_turns != 5)

	if dict.skipping_intro == false && dict.number_of_rounds == 3 && !dict.item_distribution_changed && !dict.starting_health_changed && !dict.shell_sequence_changed && !extra_changed:
		label_changed_customizations.text = ""
		return
	var is_ru := TranslationServer.get_locale() in ["RU", "UA"]
	var fullstring = tr("MP_CUSTOMIZED") + "\n"
	if dict.skipping_intro: fullstring = fullstring + "\n" + tr("MP_UI SKIP INTRO")
	fullstring = fullstring + "\n" + tr("MP_UI NUMBER OF ROUNDS") + " " + str(dict.number_of_rounds)
	if dict.item_distribution_changed: fullstring = fullstring + "\n" + tr("MP_UI ITEM DISTRIBUTION").replace(":", "")
	if dict.starting_health_changed: fullstring = fullstring + "\n" + tr("MP_UI STARTING HEALTH").replace(":", "")
	if dict.shell_sequence_changed: fullstring = fullstring + "\n" + tr("MP_UI SHELL SEQUENCE").replace(":", "")
	if max_shots > 0:
		fullstring += "\n" + (("ЛИМИТ ВЫСТРЕЛОВ В ЦЕЛЬ: " + str(max_shots)) if is_ru else ("MAX SHOTS ON TARGET: " + str(max_shots)))
	if !god_on:
		fullstring += "\n" + ("КОНТРАКТ БОГА: ВЫКЛ" if is_ru else "GOD'S CONTRACT: OFF")
	elif god_turns != 5:
		fullstring += "\n" + (("КОНТРАКТ БОГА (ИММУН.): " + str(god_turns)) if is_ru else ("GOD'S CONTRACT IMMUNE: " + str(god_turns)))
	label_changed_customizations.text = fullstring

func ClearMatchCustomizationUI():
	GlobalVariables.previous_match_customization_differences = {}
	label_changed_customizations.text = ""

func ItemDistributionChanged(default, active):
	var changed = false
	for round_active in active.round_property_array:
		for item_property_active in round_active.item_properties:
			for round_default in default.round_property_array:
				for item_property_default in round_default.item_properties:
					if item_property_active.item_id == item_property_default.item_id:
						if item_property_active != item_property_default:
							changed = true
	return changed

func StartingHealthChanged(default, active):
	var changed = false
	for round_active in active.round_property_array:
		for round_default in default.round_property_array:
			if round_default.round_index == round_active.round_index:
				if round_default.starting_health != round_active.starting_health:
					changed = true
	return changed

func ShellSequenceChanged(default, active):
	var changed = false
	for round_active in active.round_property_array:
		for seq_active in round_active.shell_load_properties:
			for round_default in default.round_property_array:
				for seq_default in round_default.shell_load_properties:
					if seq_active.sequence_index == seq_default.sequence_index:
						if seq_active != seq_default:
							changed = true
	return changed

func UpdateDisplay_EditingRound():
	var verbal_round_number = editing_current_round + 1
	label_editing_current_round.text = tr("MP_UI EDITING ROUND") + " " + str(verbal_round_number)

func CustomizationDictionary_SetUI(dict : Dictionary):
	EnsureNewFields(dict)
	var is_ru := TranslationServer.get_locale() in ["RU", "UA"]
	label_number_of_rounds.text = tr("MP_UI NUMBER OF ROUNDS") + " " + str(dict.number_of_rounds)
	checkmark_skipping_intro.visible = dict.skipping_intro

	if label_max_consecutive_shots != null:
		var mshots := int(dict.max_consecutive_shots)
		if mshots <= 0:
			label_max_consecutive_shots.text = "ЛИМИТ ВЫСТРЕЛОВ В ЦЕЛЬ: ВЫКЛ" if is_ru else "TARGET SHOT LIMIT: OFF"
		else:
			label_max_consecutive_shots.text = ("ЛИМИТ ВЫСТРЕЛОВ В ЦЕЛЬ: " + str(mshots)) if is_ru else ("TARGET SHOT LIMIT: " + str(mshots))

	if checkmark_god_contract != null:
		checkmark_god_contract.visible = bool(dict.god_contract_enabled)
	if label_god_contract_setting != null:
		var g_on := bool(dict.god_contract_enabled)
		var g_turns := int(dict.god_contract_immunity_turns)
		if !g_on:
			label_god_contract_setting.text = "КОНТРАКТ БОГА: ВЫКЛ" if is_ru else "GOD'S CONTRACT: OFF"
		else:
			label_god_contract_setting.text = ("КОНТРАКТ БОГА (ИММУН.): " + str(g_turns)) if is_ru else ("GOD'S CONTRACT (IMMUNE): " + str(g_turns))

	for charge in charge_array:
		charge.visible = false
	for round in dict.round_property_array:
		if round.round_index == editing_current_round:
			if round.starting_health != -1:
				label_starting_health.text = tr("MP_UI STARTING HEALTH")
				for i in range(round.starting_health):
					charge_array[i].visible = true
			else:
				label_starting_health.text = tr("MP_UI STARTING HEALTH") + " ?"
	for round in dict.round_property_array:
		if round.round_index == editing_current_round:
			for item_property in round.item_properties:
				for branch in item_property_branch_array:
					if branch.item_id == item_property.item_id:
						branch.UpdateItemProperties(item_property.max_per_player, item_property.max_on_table, item_property.is_ingame)
	for round in dict.round_property_array:
		if round.round_index == editing_current_round:
			for shell_load in round.shell_load_properties:
				for branch in sequence_property_branch_array:
					if branch.sequence_index == shell_load.sequence_index:
						branch.UpdateSequenceProperties(shell_load.number_of_blanks, shell_load.number_of_lives, shell_load.number_of_items)
