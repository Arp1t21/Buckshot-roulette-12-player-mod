class_name MP_HoverPan extends Node

@export var properties : MP_UserInstanceProperties
@export var death : MP_DeathManager
@export var intbranch : MP_InteractionBranch
@export var mesh_instance : MeshInstance3D
@export var mesh_instance_self : MeshInstance3D
@export var collision_shape : CollisionShape3D
@export var collision_shape_self : CollisionShape3D
@export var ui_self : Control

var intermediary : MP_InteractionIntermed
var is_hovering = false

func _ready():
	intermediary = get_node_or_null("/root/mp_main/standalone managers/interactions/interaction intermediary")

func _process(_delta):
	if properties.is_active && intermediary != null:
		CheckHover()

func SetInteractionState(): #check if user has returned from revival
	intbranch.interactionAllowed = death.user_returned_from_death

func SetState():
	if intermediary == null:
		intermediary = properties.intermediary
	var blocked_target = false
	if !properties.is_active && intermediary != null && intermediary.game_state != null && intermediary.intermed_properties != null:
		blocked_target = intermediary.game_state.IsTargetProtectedFromShotgun(intermediary.intermed_properties.socket_number, properties.socket_number)
	collision_shape.disabled = !(!properties.is_active && properties.health_current != 0 && !blocked_target)
	collision_shape_self.disabled = !properties.is_active

func Disable():
	collision_shape.disabled = true
	collision_shape_self.disabled = true

func CheckHover():
	if intermediary.intermed_activeParent == mesh_instance_self:
		ui_self.self_modulate.a = .5
	else:
		ui_self.self_modulate.a = 1
	if (intermediary.intermed_activeParent == mesh_instance or intermediary.intermed_activeParent == mesh_instance_self):
		is_hovering = true
	else:
		is_hovering = false
