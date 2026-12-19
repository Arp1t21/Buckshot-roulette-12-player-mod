class_name MP_IngameLobbyUI extends Node

@export var intermediary : MP_InteractionIntermed
@export var ui_parent : Control
@export var lobby : LobbyManager
@export var instance_array : Array[Control]
@export var button_continue : Control
@export var button_disconnect : Control
@export var button_confirm_yes : Control
@export var button_confirm_no : Control
@export var confirmation_text : Label

@export var btn_continue : Button
@export var btn_no : Button
var previous_focus_before_entering_ui : Control

var segment_array = []
var orig_positions : Array[Vector2] = []

func _ready():
	Steam.avatar_loaded.connect(_on_loaded_avatar)
	ui_parent.visible = false
	for inst in instance_array:
		orig_positions.append(inst.position)
	# Expand up to MAX_PLAYERS (12) player segments
	while instance_array.size() < GlobalVariables.MAX_PLAYERS:
		var idx = instance_array.size()
		var seg_clone : Control = instance_array[1].duplicate()
		seg_clone.name = "user info segment" + str(idx)
		var seg_mgr : MP_UserInfoSegment = seg_clone.get_child(0)
		var kick_lbl = seg_clone.get_child(4)
		if kick_lbl != null && kick_lbl.get_child_count() > 0:
			var kick_btn = kick_lbl.get_child(0)
			if kick_btn.get_child_count() > 0:
				var btn_cls = kick_btn.get_child(0)
				if btn_cls is MP_ButtonClassMain:
					btn_cls.segment = seg_mgr
					btn_cls.ui_element_to_affect = kick_lbl
		ui_parent.add_child(seg_clone)
		instance_array.append(seg_clone)
	for instance in instance_array:
		segment_array.append(instance.get_child(0))
	for segment in segment_array:
		segment.get_parent().visible = false
	await get_tree().create_timer(1, false).timeout
	UpdateUserList()

var viewing_ui = false
var toggle_allowed = true
var ignoring_viewing = false
func ToggleUI():
	if !toggle_allowed: return
	viewing_ui = !viewing_ui
	intermediary.intermed_properties.cursor.checking_options = viewing_ui
	if viewing_ui:
		ignoring_viewing = true
		if !intermediary.intermed_properties.cursor.cursor_visible:
			intermediary.intermed_properties.cursor.SetCursor(true, false)
		ui_parent.visible = true
		SetInitialFocus()
	else:
		HideConfirmation()
		ui_parent.visible = false
		intermediary.intermed_properties.cursor.SetCursor(GlobalVariables.cursor_state_after_toggle, false)
		RevertInitialFocus()
	ignoring_viewing = false

func SetInitialFocus():
	if intermediary.intermed_properties.controller.previousFocus != null:
		previous_focus_before_entering_ui = intermediary.intermed_properties.controller.previousFocus
	if intermediary.intermed_properties.cursor.controller_active: btn_continue.grab_focus()
	intermediary.intermed_properties.controller.previousFocus = btn_continue

func RevertInitialFocus():
	if previous_focus_before_entering_ui != null:
		if intermediary.intermed_properties.cursor.controller_active: previous_focus_before_entering_ui.grab_focus()
		intermediary.intermed_properties.controller.previousFocus = previous_focus_before_entering_ui

func ShowConfirmation():
	button_continue.visible = false
	button_disconnect.visible = false
	button_confirm_yes.visible = true
	button_confirm_no.visible = true
	confirmation_text.visible = true
	for segment in segment_array:
		segment.ui_kick.get_child(0).focus_mode = Control.FOCUS_NONE
	if intermediary.intermed_properties.cursor.controller_active: btn_no.grab_focus()
	intermediary.intermed_properties.controller.previousFocus = btn_no

func HideConfirmation():
	button_continue.visible = true
	button_disconnect.visible = true
	button_confirm_yes.visible = false
	button_confirm_no.visible = false
	confirmation_text.visible = false
	for segment in segment_array:
		segment.ui_kick.get_child(0).focus_mode = Control.FOCUS_ALL
	if intermediary.intermed_properties.cursor.controller_active: btn_continue.grab_focus()
	intermediary.intermed_properties.controller.previousFocus = btn_continue

func UpdateUserList():
	if segment_array.is_empty():
		return
	var total_members = mini(GlobalSteam.LOBBY_MEMBERS.size(), segment_array.size())
	var multi_col = total_members > 4
	for i in range(segment_array.size()):
		var ctrl : Control = segment_array[i].get_parent()
		ctrl.visible = false
		segment_array[i].ui_kick.visible = false
		if multi_col:
			var col = int(i / 6)
			var row = i % 6
			ctrl.position = Vector2(65.0 + float(col) * 430.0, 72.0 + float(row) * 56.0)
			ctrl.scale = Vector2(0.76, 0.76)
		elif i < orig_positions.size():
			ctrl.position = orig_positions[i]
			ctrl.scale = Vector2.ONE

	var active_index = 0
	for member in GlobalSteam.LOBBY_MEMBERS:
		if member.steam_id == GlobalSteam.HOST_ID:
			segment_array[0].AssignMember(member.steam_id, member.steam_name)
		else:
			active_index += 1
			if active_index < segment_array.size():
				segment_array[active_index].AssignMember(member.steam_id, member.steam_name)
		if !GlobalVariables.mp_debugging && int(member.steam_id) > 0: 
			Steam.getPlayerAvatar(3, member.steam_id)
	for i in range(total_members):
		segment_array[i].get_parent().visible = true
	if GlobalSteam.STEAM_ID == GlobalSteam.HOST_ID:
		for i in range(total_members):
			var segment = segment_array[i]
			segment.ui_kick.visible = (segment.user_id != GlobalSteam.STEAM_ID)

func ApplyProfilePicture(for_user_id : int, texture : ImageTexture):
	for segment in segment_array:
		if segment.user_id == for_user_id:
			segment.ui_profile_picture.texture = texture
			break

func _on_loaded_avatar(user_id: int, avatar_size: int, avatar_buffer: PackedByteArray) -> void:
	var avatar_image: Image = Image.create_from_data(avatar_size, avatar_size, false, Image.FORMAT_RGBA8, avatar_buffer)
	if avatar_size > 128:
		avatar_image.resize(128, 128, Image.INTERPOLATE_LANCZOS)
	var avatar_texture: ImageTexture = ImageTexture.create_from_image(avatar_image)
	ApplyProfilePicture(user_id, avatar_texture)
