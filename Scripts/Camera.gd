extends Node3D

@onready var player: CharacterBody3D = $".."
var offset: Vector3
@export var margin: float = 1.1
var atHeight: bool
var cameraVertOffset: float = 1.0

func _ready() -> void:
	offset = global_position - player.global_position
	top_level = true

func _physics_process(delta: float) -> void:
	var target := player.global_position + offset
	global_position.x = target.x
	global_position.z = target.z
	if abs(global_position.y - target.y) >= margin or not atHeight:
		atHeight = false
		global_position.y = lerp(global_position.y, target.y + cameraVertOffset, 1.0 - exp(-6.0 * delta))
		if player.global_position.y == target.y + cameraVertOffset:
			atHeight = true
	#print(global_position.y - target.y)
