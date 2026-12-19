class_name MP_UserCustomization extends Node

@export var properties : MP_UserInstanceProperties
@export var customization_mesh_by_id_head : Array[Node3D]
@export var main_hand_instance_array : Array[MP_MainHandInstance]

func _ready():
	await get_tree().create_timer(1, false).timeout
	var head_cycle = [4, 2, 4, 3, 2, 3] # 2=respirator, 3=welding mask, 4=gas mask
	var hand_r_cycle = [1, 1, 1, 2, 2, 1]
	var hand_l_cycle = [1, 1, 2, 2, 1, 2]
	var idx = posmod(properties.socket_number, head_cycle.size())
	var dict = {
		"user_customization_id_head": head_cycle[idx],
		"user_customization_id_hand_R": hand_r_cycle[idx],
		"user_customization_id_hand_L": hand_l_cycle[idx],
	}
	ApplyMainCustomization(dict)

func ApplyMainCustomization(with_dictionary : Dictionary):
	var user_customization_id_head = with_dictionary.values()[0]
	var user_customization_id_hand_R = with_dictionary.values()[1]
	var user_customization_id_hand_L = with_dictionary.values()[2]
	ApplyHeadCustomization(user_customization_id_head)
	for hand_instance in main_hand_instance_array:
		hand_instance.ApplyHandCustomization("R", user_customization_id_hand_R)
	for hand_instance in main_hand_instance_array:
		hand_instance.ApplyHandCustomization("L", user_customization_id_hand_L)

func ApplyHeadCustomization(with_id : int):
	for head_mesh in customization_mesh_by_id_head:
		head_mesh.visible = false
	customization_mesh_by_id_head[with_id].visible = true
