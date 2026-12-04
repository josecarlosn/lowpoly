
extends Node
class_name LightsInteraction


@export_category("Settings")
@export var can_interact: bool = true
@export var is_functional: bool = true


@export_category("Light Settings")
@export var target_light: Light3D
@export var emission_mesh: MeshInstance3D

@export var emission_on: float = 1.0
@export var emission_off: float = 0.0


@export_category("Label Settings")
@export var hover_label: String = "Ligar"
@export var click_label: String = "Desligar"
@export var broken_label: String = "Quebrado"


var interact_label: String = ""
var is_on: bool = false

var shader_material: ShaderMaterial


func _ready() -> void:

	if is_instance_valid(target_light):
		is_on = target_light.visible

	if is_instance_valid(emission_mesh):
		shader_material = emission_mesh.get_active_material(0) as ShaderMaterial

		if shader_material == null:
			push_warning("LightsInteraction: ShaderMaterial não encontrado.")

	_update_emission()
	_update_label()


# ==========================================
# INTERAÇÃO
# ==========================================

func pre_interact() -> void:
	pass


func interact() -> void:

	if not can_interact:
		return

	if not is_functional:
		interact_label = ""
		return

	is_on = not is_on

	_update_light()
	_update_emission()
	_update_label()

	# Impede o bloqueio temporário do InteractionController.
	interact_label = ""


func post_interact() -> void:
	pass


# ==========================================
# LUZ
# ==========================================

func _update_light() -> void:

	if not is_instance_valid(target_light):
		return

	target_light.visible = is_on


# ==========================================
# EMISSÃO
# ==========================================

func _update_emission() -> void:

	if not is_instance_valid(shader_material):
		return

	var energy: float = emission_on if is_on else emission_off

	shader_material.set_shader_parameter(
		"emission_energy",
		energy
	)


# ==========================================
# LABEL
# ==========================================

func _update_label() -> void:

	if not is_functional:
		hover_label = broken_label
	elif is_on:
		hover_label = click_label
	else:
		hover_label = "Ligar"
