class_name MP_ItemRemover_Main extends Node

@export var root : Node3D
@export var game_state : MP_GameStateManager
@export var socket_rotation_array : Array[Vector3]
@export var socket_cover_lerp_array : Array[MP_SeparateLerp]
@export var machine_instance : PackedScene
@export var blinker_lower : MP_Blinker

@export var speaker_item_remover : AudioStreamPlayer2D

var instance_handler_array : Array[MP_ItemRemover_Handler]
var socket_cover_lerp_duration = .6
var socket_cover_lerp_curve = 1
var socket_cover_position_y_up = 0.412
var socket_cover_position_y_down = -2.9
var carriage_magnet_lerp_duration = .3
var carriage_magnet_lerp_curve = 4.8

func _ready():
	InitialSetup()

func InitialSetup():
	for socket_number in GlobalVariables.MAX_PLAYERS:
		var instance = machine_instance.instantiate()
		var handler : MP_ItemRemover_Handler = instance.get_child(0)
		handler.assigned_socket_number = socket_number
		root.add_child.call_deferred(instance)
		if socket_number < socket_rotation_array.size():
			instance.rotation_degrees = socket_rotation_array[socket_number]
		else:
			instance.rotation_degrees = Vector3(0.0, 90.0 + GlobalVariables.GetSocketAngleY(socket_number), 0.0)
		instance_handler_array.append(handler)

func UpdateRemoverTransforms():
	var slots = GlobalVariables.active_table_slot_count
	for s in range(instance_handler_array.size()):
		var inst_node : Node3D = instance_handler_array[s].get_parent()
		if slots <= 4 && s < socket_rotation_array.size():
			inst_node.position = Vector3.ZERO
			inst_node.rotation_degrees = socket_rotation_array[s]
		else:
			inst_node.position = GlobalVariables.GetSocketOriginOffset(s, slots)
			inst_node.rotation_degrees = Vector3(0.0, 90.0 + GlobalVariables.GetSocketAngleY(s, slots), 0.0)

func RemoveItemsFromSockets(sockets_to_remove_items_at):
	UpdateRemoverTransforms()
	var use_port_covers = GlobalVariables.active_table_slot_count <= 4
	var items_to_delete_array = []
	for i in range(sockets_to_remove_items_at.size()):
		var sock = sockets_to_remove_items_at[i]
		for user in game_state.instance_handler.instance_property_array:
			if user.socket_number == sock:
				user.item_manager.ClearInventory_Dictionaries()
		for c in range(game_state.MAIN_inventory_by_socket[sock].size()):
			if game_state.MAIN_inventory_by_socket[sock][c] != {}:
				items_to_delete_array.append(game_state.MAIN_inventory_by_socket[sock][c].item_instance)
	game_state.SetupEmptyGlobalItemCount()
	for property in game_state.instance_handler.instance_property_array:
		property.cam.BeginLerp("home")
	await get_tree().create_timer(.4, false).timeout
	blinker_lower.StartBlinking()
	sockets_to_remove_items_at.sort()
	speaker_item_remover.play()
	for remover_socket_index in range(sockets_to_remove_items_at.size()):
		var sock = sockets_to_remove_items_at[remover_socket_index]
		for item_remover in instance_handler_array:
			item_remover.ResetLights()
			if item_remover.assigned_socket_number == sock:
				if use_port_covers && sock < socket_cover_lerp_array.size():
					var cover = socket_cover_lerp_array[sock]
					var pos_start = cover.obj.transform.origin
					var pos_end = Vector3(pos_start.x, socket_cover_position_y_down, pos_start.z)
					var rot = cover.obj.rotation_degrees
					cover.StartLerp(pos_start, pos_end, rot, rot, socket_cover_lerp_curve, socket_cover_lerp_duration)
				break
	for remover_socket_index in range(sockets_to_remove_items_at.size()):
		for handler in instance_handler_array:
			if handler.assigned_socket_number == sockets_to_remove_items_at[remover_socket_index]:
				handler.LightShow()
	await get_tree().create_timer(socket_cover_lerp_duration, false).timeout
	for remover_socket_index in range(sockets_to_remove_items_at.size()):
		var sock = sockets_to_remove_items_at[remover_socket_index]
		if sock < instance_handler_array.size():
			instance_handler_array[sock].MoveDown()
	await get_tree().create_timer(.23, false).timeout
	for property in game_state.instance_handler.instance_property_array:
		property.cam_shaker.Shake()
	await get_tree().create_timer(1.2, false).timeout
	for remover_socket_index in range(sockets_to_remove_items_at.size()):
		var sock = sockets_to_remove_items_at[remover_socket_index]
		var instance_array_to_reparent = []
		for slot_dict in game_state.MAIN_inventory_by_socket[sock]:
			if slot_dict != {}:
				instance_array_to_reparent.append(slot_dict.item_instance)
		for item_instance in instance_array_to_reparent:
			var item_id : int = item_instance.get_child(1).item_id
			var item_lerp : MP_SeparateLerp = item_instance.get_child(2)
			var item_y_offset_from_carriage : float = 0.0
			for res in game_state.MAIN_item_resource_array:
				if res.id == item_id:
					item_y_offset_from_carriage = res.pos_Y_offset_from_carriage
					break
			var pos_start = item_instance.transform.origin
			var pos_end = Vector3(pos_start.x, item_y_offset_from_carriage, pos_start.z)
			var rot = item_instance.rotation_degrees
			item_lerp.StartLerp(pos_start, pos_end, rot, rot, carriage_magnet_lerp_curve, carriage_magnet_lerp_duration)
	await get_tree().create_timer(carriage_magnet_lerp_duration, false).timeout
	for remover_socket_index in range(sockets_to_remove_items_at.size()):
		var sock = sockets_to_remove_items_at[remover_socket_index]
		var instance_array_to_reparent = []
		for slot_dict in game_state.MAIN_inventory_by_socket[sock]:
			if slot_dict != {}:
				instance_array_to_reparent.append(slot_dict.item_instance)
		var remover_item_parent = instance_handler_array[sock].get_parent().get_child(2).get_child(0).get_child(0)
		for item_instance in instance_array_to_reparent:
			var original_transform = item_instance.global_transform
			item_instance.get_parent().remove_child(item_instance)
			remover_item_parent.add_child(item_instance)
			item_instance.global_transform = original_transform
	for remover_socket_index in range(sockets_to_remove_items_at.size()):
		var sock = sockets_to_remove_items_at[remover_socket_index]
		if sock < instance_handler_array.size():
			instance_handler_array[sock].MoveUp()
	await get_tree().create_timer(.6, false).timeout
	if use_port_covers:
		for remover_socket_index in range(sockets_to_remove_items_at.size()):
			var sock = sockets_to_remove_items_at[remover_socket_index]
			if sock < socket_cover_lerp_array.size():
				var cover = socket_cover_lerp_array[sock]
				var pos_start = cover.obj.transform.origin
				var pos_end = Vector3(pos_start.x, socket_cover_position_y_up, pos_start.z)
				var rot = cover.obj.rotation_degrees
				cover.StartLerp(pos_start, pos_end, rot, rot, socket_cover_lerp_curve, socket_cover_lerp_duration)
	await get_tree().create_timer(.4, false).timeout
	game_state.SetupInventory()
	for item_instance in items_to_delete_array:
		if is_instance_valid(item_instance):
			item_instance.queue_free()
