extends CharacterBody3D
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var navigation_agent_3d: NavigationAgent3D = $NavigationAgent3D

var dead: bool = false
var follow: bool = false
const SPEED: float = 5
const JUMPFORCE: float = 5.0
func _ready() -> void:
	pass

func _on_area_3d_body_entered(body: Node3D) -> void:
	if body.is_in_group("Player"):
		die()




func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	navigationHandler()
	move_and_slide()
	
func die():
	if dead:
		return
	if not dead:
		dead = true
		collision.set_deferred("disabled", true)

		var tween = create_tween().set_parallel(true)
		tween.tween_property(self, "scale", Vector3(1.8, 0.01, 1.8), 1)
		tween.chain().tween_callback(queue_free)
	else:
		return

func navigationHandler():
	if follow:
		navigation_agent_3d.target_position = Global.player.global_position
		if not navigation_agent_3d.is_navigation_finished():
			var nextPosition = navigation_agent_3d.get_next_path_position()
			var dir = nextPosition - global_position
			dir.y = 0
			dir = dir.normalized()
			velocity.x = dir.x * SPEED
			velocity.z = dir.z * SPEED
		else:
			velocity.x = 0
			velocity.z = 0
	else:
			velocity.x = 0
			velocity.z = 0


func _on_follow_trigger_body_entered(body: Node3D) -> void:
	if body.is_in_group("Player"):
		follow = true


func _on_follow_trigger_body_exited(body: Node3D) -> void:
	if body.is_in_group("Player"):
		follow = false


func _on_jump_trigger_body_entered(body: Node3D) -> void:
	velocity.y = JUMPFORCE
