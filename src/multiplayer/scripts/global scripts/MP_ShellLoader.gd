class_name MP_ShellLoader extends Node

@export var game_state : MP_GameStateManager
@export var shell_instance_array : Array[Node3D]

var spawned_instance_array = []
var extra_segments : Array[Node3D] = []
var extra_connectors : Array[Node3D] = []
var holder_parent : Node3D = null
var base_holder_x : float = 2.2528
var extended_ready : bool = false

func EnsureTwelveShellSlots():
	if extended_ready:
		return
	extended_ready = true
	if shell_instance_array.size() < 10:
		return
	var seg0 = shell_instance_array[9].get_parent() as Node3D
	var seg9 = shell_instance_array[0].get_parent() as Node3D
	if seg0 == null or seg9 == null:
		return
	holder_parent = seg0.get_parent() as Node3D
	if holder_parent != null:
		base_holder_x = holder_parent.position.x

	var seg8 = seg9.get_parent()
	var conn_template : Node3D = seg8.get_node_or_null("sequence connector8") if seg8 != null else null

	for extra_idx in range(2):
		var step := float(extra_idx + 1)
		var seg_clone : Node3D = seg9.duplicate()
		seg_clone.name = "sequence segment_ext_" + str(10 + extra_idx)
		seg0.add_child(seg_clone)
		seg_clone.position = Vector3(-0.4392 * step, 0.0, 0.0)
		seg_clone.rotation = Vector3.ZERO
		seg_clone.visible = false
		extra_segments.append(seg_clone)

		if conn_template != null:
			var conn_clone : Node3D = conn_template.duplicate()
			conn_clone.name = "sequence connector_ext_" + str(10 + extra_idx)
			seg0.add_child(conn_clone)
			conn_clone.position = Vector3(-0.4392 * step + 0.22, -0.3757, 0.0121)
			conn_clone.visible = false
			extra_connectors.append(conn_clone)

		var shell_holder : Node3D = null
		for ch in seg_clone.get_children():
			if ch is Node3D && ch.get_child_count() > 0 && ch.get_child(0) is MP_ShellBranch:
				shell_holder = ch
				break
		if shell_holder != null:
			shell_holder.visible = false
			shell_instance_array.append(shell_holder)

func SpawnShells():
	EnsureTwelveShellSlots()
	var sequence : Array = game_state.MAIN_active_sequence_dict.sequence_visible
	for shell in shell_instance_array:
		if shell != null:
			shell.visible = false
	for idx in range(extra_segments.size()):
		var need_this := sequence.size() > (10 + idx)
		if is_instance_valid(extra_segments[idx]):
			extra_segments[idx].visible = need_this
		if idx < extra_connectors.size() && is_instance_valid(extra_connectors[idx]):
			extra_connectors[idx].visible = need_this
	if holder_parent != null:
		var extra_cnt := maxi(0, sequence.size() - 10)
		holder_parent.position.x = base_holder_x + 0.22 * float(extra_cnt)
	var count := mini(sequence.size(), shell_instance_array.size())
	for i in range(count):
		shell_instance_array[i].visible = true
		var shell_branch : MP_ShellBranch = shell_instance_array[i].get_child(0)
		shell_branch.SetState(sequence[i])
