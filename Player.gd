extends CharacterBody3D
@onready var animation_player: AnimationPlayer = $PlayerModel/AnimationPlayer
@onready var camera_pivot: Node3D = $CameraPivot
@onready var player_model: Node3D = $PlayerModel
@onready var ray_cast: RayCast3D = $RayCast3D
@onready var shadow: Sprite3D = $PlayerModel/Shadow


const MAXSPEED = 300
const ACCELERATION = 30.0
const DEACCELERATION = 100.0
const JUMP_VELOCITY = 4.5
const TURNSPEED = 15.0
const movementTiltDeg = 5.0
enum MovementState{IDLE, ENTERMOVE, WALKING, EXITMOVE, JUMPING}
var CURRENTSPEED = 00
var movementState: MovementState
var vertical_camera_clamps: Vector2 = Vector2(-80, 40)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var delta: Vector2 = event.screen_relative
		#camera_pivot.global_rotation_degrees.y -= delta.x
		#camera_pivot.global_rotation_degrees.x -= delta.y
		#camera_pivot.global_rotation_degrees.x = clamp(camera_pivot.global_rotation_degrees.x, vertical_camera_clamps.x, vertical_camera_clamps.y)
		camera_pivot.rotation_degrees.y -= delta.x
		camera_pivot.rotation_degrees.x -= delta.y
		camera_pivot.rotation_degrees.x = clamp(camera_pivot.rotation_degrees.x, vertical_camera_clamps.x, vertical_camera_clamps.y)
		
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var cam_basis = camera_pivot.global_basis
	var forward: Vector3 = Vector3(-cam_basis.z.x, 0, -cam_basis.z.z).normalized()
	var right: Vector3 = Vector3(cam_basis.x.x, 0, cam_basis.x.z).normalized()
	var input_dir := Input.get_vector("A", "D", "W", "S")
	#var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var target_dir = right * input_dir.x + forward * -input_dir.y
	
	var horizontal: Vector3 = Vector3(velocity.x, 0, velocity.z)
	
	if target_dir.length() > 0.01:
		target_dir = target_dir.normalized()
		
		var target_angle = atan2(target_dir.x, target_dir.z)
		player_model.rotation.y = rotate_toward(player_model.rotation.y, target_angle, TURNSPEED * delta)
		#player_model.rotation_degrees.z = rotate_toward(player_model.rotation_degrees.z, rad_to_deg(target_angle), TURNSPEED)
		#player_model.rotation_degrees.z = clamp(player_model.rotation_degrees.z, movementTiltDeg, -movementTiltDeg)
		print(target_angle)
		var facing = player_model.global_basis.z.normalized()
		#var alignment = clampf(facing.dot(target_dir), 0.0, 1.0)
		var target_velocity = facing * input_dir.length() * delta * MAXSPEED
		horizontal = horizontal.move_toward(target_velocity, ACCELERATION * delta)
	else:
		horizontal = horizontal.move_toward(Vector3.ZERO, DEACCELERATION * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	var averageVelocity = (velocity.x + velocity.z) / 2
	CURRENTSPEED = clamp(CURRENTSPEED, 0, MAXSPEED)
	print("Velocity: ", velocity, " AverageVel: ", averageVelocity, " CurrentSpeed: ", CURRENTSPEED, " State: ", MovementState.find_key(movementState))
	#raycastManager()
	move_and_slide()
	update_state(input_dir != Vector2.ZERO)

func update_state(has_input: bool):
	var next := movementState
	
	if not is_on_floor():
		next = MovementState.JUMPING
	else:
		match movementState:
			MovementState.IDLE:
				if has_input:
					next = MovementState.ENTERMOVE
			MovementState.ENTERMOVE:
				if not has_input:
					next = MovementState.EXITMOVE
				elif not animation_player.is_playing():
					next = MovementState.WALKING
			MovementState.WALKING:
				if not has_input:
					next = MovementState.EXITMOVE
			MovementState.EXITMOVE:
				if has_input:
					next = MovementState.ENTERMOVE
				elif not animation_player.is_playing():
					next = MovementState.IDLE
			MovementState.JUMPING:
				if has_input:
					next = MovementState.ENTERMOVE
				else:
					next = MovementState.IDLE
	
	if next != movementState:
		changeState(next)
	
	if movementState == MovementState.WALKING:
		var speed = Vector2(velocity.x, velocity.z).length()
		animation_player.speed_scale = max(speed / 13.0,  0.5)
	else:
		animation_player.speed_scale = 1.0

func changeState(state: MovementState):
	movementState = state
	match state:
		MovementState.IDLE:	animation_player.play("IDLE")
		MovementState.JUMPING:	animation_player.play("JUMP")
		MovementState.ENTERMOVE:	animation_player.play("ENTERMOVE")
		MovementState.EXITMOVE:	animation_player.play("EXITMOVE")
		MovementState.WALKING:	animation_player.play("WALK")
		
func raycastManager():
	if ray_cast.is_colliding():
		shadow.show()
		var collision_point = ray_cast.get_collision_point()
		shadow.global_position = collision_point
		shadow.global_position.y += 0.01
	else:
		shadow.hide()
		
