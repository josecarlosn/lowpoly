
extends Node
class_name DrawerInteraction


@export_category("Settings")
@export var drawer_ref: Node3D
@export var is_locked: bool = false
@export var required_item_id: StringName = &""


@export_category("Label Settings")
@export var hover_label: String = "Abrir"
@export var locked_label: String = "Trancada"
@export var open_label: String = "Abrir"
@export var close_label: String = "Fechar"

var interact_label: String = ""
var can_interact: bool = true


@export_category("Drawer Settings")
@export var open_distance: float = 0.3
@export var tween_duration: float = 0.5
@export var open_axis: Vector3 = Vector3(0.0, 0.0, 1.0)
@export var start_open: bool = false


@export_category("Snap Settings")
@export var snap_area: Area3D
@export var snap_point: Marker3D
@export var snap_duration: float = 0.25


var is_open: bool = false
var is_animating: bool = false

var closed_position: Vector3
var opened_position: Vector3

var drawer_tween: Tween


func _ready() -> void:
	if not is_instance_valid(drawer_ref):
		push_warning("DrawerInteraction: drawer_ref não foi definido.")
		return

	closed_position = drawer_ref.position
	opened_position = closed_position + open_axis.normalized() * open_distance

	is_open = start_open
	drawer_ref.position = opened_position if start_open else closed_position

	_update_label()

	if is_instance_valid(snap_area):
		if not snap_area.body_entered.is_connected(_on_snap_area_body_entered):
			snap_area.body_entered.connect(_on_snap_area_body_entered)
	else:
		push_warning("DrawerInteraction: snap_area não foi definido.")

	if not is_instance_valid(snap_point):
		push_warning("DrawerInteraction: snap_point não foi definido.")


# ==========================================
# INTERAÇÃO
# ==========================================

func pre_interact() -> void:
	pass


func interact() -> void:
	if not can_interact:
		return

	if is_locked:
		_update_label()
		return

	if is_open:
		_close_drawer()
	else:
		_open_drawer()


func post_interact() -> void:
	pass


# ==========================================
# ABRIR E FECHAR GAVETA
# ==========================================

func _open_drawer() -> void:
	if is_open:
		return

	is_open = true
	_update_label()
	_start_tween(opened_position)


func _close_drawer() -> void:
	if not is_open:
		return

	is_open = false
	_update_label()
	_start_tween(closed_position)


func _start_tween(target_position: Vector3) -> void:
	if drawer_tween and drawer_tween.is_running():
		drawer_tween.kill()

	is_animating = true

	drawer_tween = create_tween()
	drawer_tween.set_trans(Tween.TRANS_QUAD)
	drawer_tween.set_ease(Tween.EASE_OUT)

	drawer_tween.tween_property(
		drawer_ref,
		"position",
		target_position,
		tween_duration
	)

	drawer_tween.finished.connect(func():
		is_animating = false
	)


# ==========================================
# ATUALIZAR LABEL
# ==========================================

func _update_label() -> void:
	if is_locked:
		hover_label = locked_label
	elif is_open:
		hover_label = close_label
	else:
		hover_label = open_label

	interact_label = hover_label


# ==========================================
# SNAP DOS OBJETOS
# ==========================================

func _on_snap_area_body_entered(body: Node3D) -> void:
	if not body is RigidBody3D:
		return

	var item := body as RigidBody3D

	if item.get_meta("drawer_snap_pending", false):
		return

	if item.get_meta("drawer_snapped", false):
		return

	var interaction_component = item.find_child(
		"InteractionComponent",
		true,
		false
	)

	if interaction_component == null:
		return

	if not is_instance_valid(drawer_ref):
		return

	if not is_instance_valid(snap_point):
		return

	# Impede outras gavetas de capturarem o mesmo objeto.
	item.set_meta("drawer_snap_pending", true)

	_snap_item.call_deferred(item)


func _snap_item(item: RigidBody3D) -> void:
	if not is_instance_valid(item):
		return

	if not is_instance_valid(drawer_ref):
		return

	if not is_instance_valid(snap_point):
		item.set_meta("drawer_snap_pending", false)
		return

	item.set_meta("drawer_snapped", true)
	item.set_meta("drawer_snap_pending", false)

	# Interrompe a física.
	item.freeze = true
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO

	# Guarda a transformação global do SnapPoint.
	var target_position: Vector3 = snap_point.global_position
	var target_rotation: Quaternion = snap_point.global_transform.basis.get_rotation_quaternion()

	# Transfere o objeto para a gaveta preservando
	# sua transformação global.
	item.reparent(drawer_ref, true)

	# Calcula a posição e rotação locais.
	var local_position: Vector3 = drawer_ref.to_local(target_position)

	var local_rotation: Quaternion = (
		drawer_ref.global_transform.basis.get_rotation_quaternion().inverse()
		* target_rotation
	)

	# Anima o objeto até o SnapPoint.
	var snap_tween := create_tween()

	snap_tween.set_trans(Tween.TRANS_QUAD)
	snap_tween.set_ease(Tween.EASE_OUT)

	snap_tween.tween_property(
		item,
		"position",
		local_position,
		snap_duration
	)

	snap_tween.parallel().tween_property(
		item,
		"quaternion",
		local_rotation,
		snap_duration
	)


# ==========================================
# DESTRANCAR GAVETA
# ==========================================

func try_use_item(
	item_data: ItemData,
	_player: Player,
	_item_instance: Node3D
) -> ItemUseResult:

	if not is_locked:
		return ItemUseResult.not_handled()

	if item_data == null:
		return ItemUseResult.not_handled()

	if required_item_id.is_empty() or item_data.id != required_item_id:
		_update_label()
		return ItemUseResult.failed(locked_label)

	return ItemUseResult.completed(
		Callable(self, "_unlock_drawer")
	)


func _unlock_drawer() -> bool:
	if not is_locked:
		return false

	is_locked = false
	_update_label()

	return true
