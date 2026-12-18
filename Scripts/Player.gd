extends CharacterBody3D
@onready var animation_player: AnimationPlayer = $PlayerModel/AnimationPlayer
@onready var camera_pivot: Node3D = $CameraPivot
@onready var player_model: Node3D = $PlayerModel
@onready var raycast: RayCast3D = $RayCast3D
@onready var shadow: Decal = $PlayerModel/Shadow
@onready var jumpRay: RayCast3D = $PlayerModel/JumpRay
@onready var landingDust: GPUParticles3D = $PlayerModel/JumpRay/GPUParticles3D
@onready var collision: CollisionShape3D = $CollisionShape3D
@onready var camera: Camera3D = $CameraPivot/Camera3D

const NORMALMAXSPEED = 500
var MAXSPEED = 500
const NORMALACCEL = 30.0
var ACCELERATION = 30.0
const AIRSTRAFESPEED = 5.0
const DEACCELERATION = 100.0
const JUMP_VELOCITY = 10.0
const TURNSPEED = 10.0
const LONGJUMPFORCE = 10.0
const BACKWARDANGLE = deg_to_rad(160.0)
const movementTiltDeg = 5.0
const SKIDDOT = -0.5
const MIN_SKID_SPEED = 1.5
const SKID_DECEL = 20.0
const CAMMINDIST = 2.0
const CAMMAXDIST = 4.0
const CAMHEIGHT = 3.0
const CAMLOOKHEIGHT = 1.0
const CAMFOLLOW = 4.0
const CAMSWING = 1.5
const crouchingCollision = preload("res://Player/Crouching.tres")
const normalCollision = preload("res://Player/Normal.tres")
enum MovementState{IDLE, ENTERMOVE, WALKING, EXITMOVE, JUMPING, LONGJUMP, CROUCHIDLE, CROUCHWALK, ENTERCROUCH}
var reverseSide: float = 0.0
var CURRENTSPEED = 00
var movementState: MovementState
var vertical_camera_clamps: Vector2 = Vector2(-80, 40)
var timesJumped: int = 0
var canJump: bool = true
var landed: bool = false
var wasOnFloor: bool = false
var normalScale: Vector3 = scale
var fallStretch: float = 0.18
var lastInputTime: float = 0.0
var anyKeyReleased: bool = false
var turnAround: bool = false
var crouching: bool = false
var collisionCrouchOffset = -0.434
var standingColY: float
var standingHeight: float
var facing
var has_input: bool = false
var longJumping: bool = false
var modelYaw = 0.0
var floorNormal: Vector3 = Vector3.UP

func _ready() -> void:
	Global.player = self
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.top_level = true
	standingColY = collision.position.y
	collision.shape = normalCollision
	modelYaw = player_model.rotation.y

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and not event.pressed and not event.is_echo():
		anyKeyReleased = true
		lastInputTime = 0.0
	

func _unhandled_input(event: InputEvent) -> void:
	#====MOUSECONTROLS====
	#if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
	#	var delta: Vector2 = event.screen_relative
	#	#camera_pivot.global_rotation_degrees.y -= delta.x
	#	#camera_pivot.global_rotation_degrees.x -= delta.y
	#	#camera_pivot.global_rotation_degrees.x = clamp(camera_pivot.global_rotation_degrees.x, vertical_camera_clamps.x, vertical_camera_clamps.y)
	#	camera_pivot.rotation_degrees.y -= delta.x
	#	camera_pivot.rotation_degrees.x -= delta.y
	#	camera_pivot.rotation_degrees.x = clamp(camera_pivot.rotation_degrees.x, vertical_camera_clamps.x, vertical_camera_clamps.y)
	pass

func _process(delta: float) -> void:
	if Input.is_action_pressed("Shift"):
		crouching = true
	else:
		crouching = false

func _physics_process(delta: float) -> void:
	if anyKeyReleased:
			if lastInputTime <= 0.2:
				lastInputTime += delta
			else:
				lastInputTime = 0
				anyKeyReleased = false
	if not is_on_floor():
		velocity += get_gravity() * delta
		landed = false
	if not is_on_floor() and velocity.y < -9:
		squashAndStretch(Vector3(0.17, fallStretch, 0.17), 0.2)
		fallStretch += 0.005
	else:
		scale = normalScale
		landed = true

	# Handle jump.
	if Input.is_action_just_pressed("Space") and canJump:
		if crouching:
			var jumpDir = player_model.global_basis.z.normalized()
			velocity = jumpDir * LONGJUMPFORCE * 2.0
			velocity.y = max(velocity.y + LONGJUMPFORCE, LONGJUMPFORCE * 0.5)
			longJumping = true
		else:
			velocity.y = JUMP_VELOCITY
	if Input.is_action_just_released("Space") and velocity.y > 0 and not longJumping:
		velocity.y = 0
	
	

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var cam_basis = camera.global_basis
	var forward: Vector3 = Vector3(-cam_basis.z.x, 0, -cam_basis.z.z).normalized()
	var right: Vector3 = Vector3(cam_basis.x.x, 0, cam_basis.x.z).normalized()
	var input_dir := Input.get_vector("A", "D", "W", "S")
	#var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var target_dir = right * input_dir.x + forward * -input_dir.y
		
	var horizontal: Vector3 = Vector3(velocity.x, 0, velocity.z)
	facing = Vector3(sin(modelYaw), 0, cos(modelYaw))
	if target_dir.length() > 0.01:
		target_dir = target_dir.normalized()
			
		var target_angle = atan2(target_dir.x, target_dir.z)
		var diff = angle_difference(modelYaw, target_angle)
		if abs(diff) > BACKWARDANGLE:
			if reverseSide == 0.0:
				var fwdAngle = atan2(forward.x, forward.z)
				reverseSide = sign(angle_difference(modelYaw, fwdAngle))
				if reverseSide == 0.0:
					reverseSide = 1.0
			diff = reverseSide * abs(diff)
		#else:
		#	reverseSide = 0.0
		var step = TURNSPEED * delta
		modelYaw += clamp(diff, -step, step)

		#player_model.rotation_degrees.z = rotate_toward(player_model.rotation_degrees.z, rad_to_deg(target_angle), TURNSPEED)
		#player_model.rotation_degrees.z = clamp(player_model.rotation_degrees.z, movementTiltDeg, -movementTiltDeg)
		#print(target_angle)
		var alignment = clampf(facing.dot(target_dir), 0.0, 1.0)
		var target_velocity = facing * input_dir.length() * delta * MAXSPEED * alignment
		horizontal = horizontal.move_toward(target_velocity, ACCELERATION * delta)
	else:
		reverseSide = 0.0
		if is_on_floor():
			horizontal = horizontal.move_toward(Vector3.ZERO, DEACCELERATION * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	var averageVelocity = (velocity.x + velocity.z) / 2
	CURRENTSPEED = Vector2(velocity.x, velocity.z).length()
	CURRENTSPEED = clamp(CURRENTSPEED, 0, MAXSPEED)
	#print("Velocity: ", velocity, " AverageVel: ", averageVelocity, " CurrentSpeed: ", CURRENTSPEED, " State: ", MovementState.find_key(movementState))
	updateState(input_dir != Vector2.ZERO)
	updateCollision()
	#raycastManager()
	#print(crouching)#velocity)
	move_and_slide()
	updateTilt(delta)
	updateCamera(delta)
	if is_on_floor() and not wasOnFloor:
		squashAndStretch(Vector3(0.17, clamp(0.17-abs(fallStretch/10), 0, 0.15), 0.17), 0.2)
		fallStretch = 0.18
		if longJumping == true:
			longJumping = false
	wasOnFloor = is_on_floor()
	raycastHandler()

func updateState(has_input: bool):
	has_input = has_input
	var next := movementState
	
	if not is_on_floor():
		next = MovementState.JUMPING
	else:
		match movementState:
			MovementState.IDLE:
				if has_input and not crouching:
					next = MovementState.ENTERMOVE
				elif crouching:
					next = MovementState.ENTERCROUCH
			MovementState.ENTERMOVE:
				if not has_input:
					next = MovementState.EXITMOVE
				elif not animation_player.is_playing():
					next = MovementState.WALKING
			MovementState.WALKING:
				if has_input and crouching:
					next = MovementState.ENTERCROUCH
				elif not has_input:
					next = MovementState.EXITMOVE
			MovementState.EXITMOVE:
				if has_input:
					next = MovementState.ENTERMOVE
				if not animation_player.is_playing() and crouching:
					next = MovementState.CROUCHIDLE
				elif not animation_player.is_playing():
					next = MovementState.IDLE
			MovementState.JUMPING:
				if has_input:
					next = MovementState.ENTERMOVE
				else:
					next = MovementState.IDLE
			MovementState.CROUCHIDLE:
				if not has_input and not crouching:
					next = MovementState.IDLE
				elif has_input and crouching:
					next = MovementState.CROUCHWALK
				elif has_input and not crouching:
					next = MovementState.WALKING
			MovementState.CROUCHWALK:
				if has_input and not crouching:
					next = MovementState.WALKING 
				elif not has_input and crouching:
					next = MovementState.CROUCHIDLE
			MovementState.ENTERCROUCH:
				if not animation_player.is_playing():
					next = MovementState.CROUCHIDLE
			
	if next != movementState:
		changeState(next)
	
	if movementState == MovementState.WALKING:
		var speed = Vector2(velocity.x, velocity.z).length()
		animation_player.speed_scale = max(speed / 13.0,  0.5) * 6
		if MAXSPEED != NORMALMAXSPEED:
			MAXSPEED = NORMALMAXSPEED
	elif movementState == MovementState.JUMPING:
		animation_player.speed_scale = 1.0
		if ACCELERATION == NORMALACCEL:
			ACCELERATION /= 2
	elif movementState == MovementState.CROUCHWALK:
		if MAXSPEED == NORMALMAXSPEED:
			MAXSPEED /= 2
	elif movementState == MovementState.ENTERCROUCH:
		if MAXSPEED == NORMALMAXSPEED:
			MAXSPEED /= 2
	else:
		animation_player.speed_scale = 1.0
		ACCELERATION = NORMALACCEL

func changeState(state: MovementState):
	movementState = state
	match state:
		MovementState.IDLE:	animation_player.play("IDLE")
		MovementState.JUMPING:
			if longJumping:
				animation_player.play("LONGJUMP")
			else:
				animation_player.play("JUMP")
		MovementState.ENTERMOVE:	animation_player.play("ENTERMOVE")
		MovementState.EXITMOVE:	animation_player.play("EXITMOVE")
		MovementState.WALKING:	animation_player.play("WALK")
		MovementState.CROUCHIDLE:	animation_player.play("CROUCHED")
		MovementState.CROUCHWALK:	animation_player.play("CROUCHEDWALK")
		MovementState.ENTERCROUCH:	animation_player.play("ENTERCROUCH")

func squashAndStretch(strechedScale: Vector3, duration: float):
	var squashTween: Tween = create_tween()
	squashTween.set_ease(Tween.EASE_OUT)
	squashTween.tween_property(player_model, "scale", strechedScale, duration)
	squashTween.tween_property(player_model, "scale", Vector3(0.17, 0.17, 0.17), duration)

func raycastHandler():
	#var collisionPoint = raycast.get_collision_point()
	#var distanceFromCollisionPoint: float = player_model.global_position.distance_to(collisionPoint)
	#shadow.scale *= distanceFromCollisionPoint
	if jumpRay.is_colliding():
		canJump = true
	else:
		canJump = false


func updateCamera(delta: float):
	var target = global_position
	var flat = camera.global_position - target
	flat.y = 0
	var dist = flat.length()
	if dist < 0.001:
		flat = Vector3.BACK
		dist = 1.0
	var dir = flat / dist
	
	if dist < CAMMINDIST:
		var push = 1.0 - dist / CAMMINDIST
		var side = dir.cross(Vector3(velocity.x, 0, velocity.z)).y
		var swingDir = 1.0 if side >= 0.0 else -1.0
		dir = dir.rotated(Vector3.UP, swingDir * push * CAMSWING * delta)
	
	var wantedDist = clampf(dist, CAMMINDIST, CAMMAXDIST)
	var desired = target + dir * wantedDist + Vector3.UP * CAMHEIGHT
	
	camera.global_position = camera.global_position.lerp(desired, 1.0 - exp(-CAMFOLLOW * delta))
	camera.look_at(target + Vector3.UP * CAMLOOKHEIGHT)
	
func updateCollision():
	if crouching:
		collision.shape = crouchingCollision
		collision.position.y = standingColY + collisionCrouchOffset
	else:
		collision.shape = normalCollision
		collision.position.y = standingColY

func updateTilt(delta):
	var target = get_floor_normal() if is_on_floor() else Vector3.UP
	floorNormal = floorNormal.slerp(target, 1.0-exp(-12.0 * delta)).normalized()
	print(floorNormal)
	player_model.quaternion = Quaternion(Vector3.UP, floorNormal) * Quaternion(Vector3.UP, modelYaw)
