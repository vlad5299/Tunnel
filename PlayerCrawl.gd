extends CharacterBody3D

@export var crawl_speed: float = 1.45
@export var back_speed: float = 0.90
@export var look_sensitivity: float = 0.0045

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight: SpotLight3D = $Head/Flashlight
@onready var crawl_audio: AudioStreamPlayer = $CrawlAudio
@onready var crackle_audio: AudioStreamPlayer = $CrackleAudio
@onready var hide_btn: Button = $"../HUD/HideButton"
@onready var light_btn: Button = $"../HUD/LightButton"
@onready var vhs_rect: ColorRect = $"../HUD/VHSOverlay"
@onready var rec_label: Label = $"../HUD/RecLabel"

var _pitch: float = 0.0
var _bob_time: float = 0.0
var _look_touch_id: int = -1
var _move_touch_id: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _move_vec: Vector2 = Vector2.ZERO

var _nearby_nook: Area3D = null
var _is_hiding: bool = false
var _saved_pos: Vector3 = Vector3.ZERO
var _vhs_time: float = 0.0

func _ready() -> void:
	hide_btn.visible = false
	hide_btn.pressed.connect(_on_hide_pressed)
	light_btn.pressed.connect(_on_light_pressed)
	crawl_audio.finished.connect(func():
		if velocity.length() > 0.1:
			crawl_audio.play()
	)
	crackle_audio.finished.connect(func():
		if velocity.length() > 0.1:
			crackle_audio.play()
	)

func set_nearby_nook(area: Area3D) -> void:
	_nearby_nook = area
	if not _is_hiding:
		hide_btn.text = "ЗАЛЕЗТЬ В ПРОЁМ"
		hide_btn.visible = true

func clear_nearby_nook(area: Area3D) -> void:
	if _nearby_nook == area and not _is_hiding:
		_nearby_nook = null
		hide_btn.visible = false

func _on_hide_pressed() -> void:
	if _is_hiding:
		_is_hiding = false
		var tw := create_tween()
		tw.tween_property(self, "global_position", _saved_pos, 0.35)
		hide_btn.text = "ЗАЛЕЗТЬ В ПРОЁМ"
		if _nearby_nook == null:
			hide_btn.visible = false
	elif _nearby_nook != null:
		_is_hiding = true
		_saved_pos = global_position
		var target_pos: Vector3 = _nearby_nook.get_meta("hide_pos")
		var target_yaw: float = _nearby_nook.get_meta("hide_yaw")
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "global_position", target_pos, 0.35)
		tw.tween_property(self, "rotation:y", target_yaw, 0.35)
		hide_btn.text = "ВЫЛЕЗТИ"

func _on_light_pressed() -> void:
	flashlight.visible = not flashlight.visible
	light_btn.text = "ФОНАРИК: ВКЛ" if flashlight.visible else "ФОНАРИК: ВЫКЛ"

func _unhandled_input(event: InputEvent) -> void:
	var half_w := get_viewport().get_visible_rect().size.x * 0.45
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < half_w and _move_touch_id == -1:
				_move_touch_id = event.index
				_move_origin = event.position
				_move_vec = Vector2.ZERO
			elif event.position.x >= half_w and _look_touch_id == -1:
				_look_touch_id = event.index
		else:
			if event.index == _move_touch_id:
				_move_touch_id = -1
				_move_vec = Vector2.ZERO
			elif event.index == _look_touch_id:
				_look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == _move_touch_id:
			var delta_v := (event.position - _move_origin) / 70.0
			_move_vec = delta_v.limit_length(1.0)
		elif event.index == _look_touch_id:
			rotate_y(-event.relative.x * look_sensitivity)
			_pitch = clamp(_pitch - event.relative.y * look_sensitivity, -0.45, 0.45)
			head.rotation.x = _pitch

func _physics_process(delta: float) -> void:
	_vhs_time += delta
	var mat := vhs_rect.material as ShaderMaterial

	if _is_hiding:
		velocity = Vector3.ZERO
		if crawl_audio.playing:
			crawl_audio.stop()
		if crackle_audio.playing:
			crackle_audio.stop()
		if mat:
			mat.set_shader_parameter("static_amount", 0.03)
			mat.set_shader_parameter("time_sec", _vhs_time)
		return

	var input_z: float = Input.get_axis("ui_down", "ui_up")
	var input_x: float = Input.get_axis("ui_left", "ui_right")
	if abs(_move_vec.y) > 0.08 or abs(_move_vec.x) > 0.08:
		input_z = -_move_vec.y
		input_x = _move_vec.x

	var fwd: Vector3 = -transform.basis.z
	var right: Vector3 = transform.basis.x
	var move_dir := (fwd * input_z + right * input_x)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var spd: float = crawl_speed if input_z >= 0.0 else back_speed
	velocity.x = move_dir.x * spd
	velocity.z = move_dir.z * spd
	velocity.y = -4.0

	var is_moving := Vector2(velocity.x, velocity.z).length() > 0.1
	if is_moving:
		_bob_time += delta * 7.0
		head.position.y = 0.22 + sin(_bob_time) * 0.025
		head.position.x = cos(_bob_time * 0.5) * 0.018
		camera.rotation.z = sin(_bob_time * 0.5) * 0.025
		if not crawl_audio.playing:
			crawl_audio.play()
		if not crackle_audio.playing:
			crackle_audio.play()
		if mat:
			mat.set_shader_parameter("static_amount", 0.11 + abs(sin(_vhs_time * 19.0)) * 0.06)
	else:
		camera.rotation.z = lerp(camera.rotation.z, 0.0, delta * 6.0)
		if crawl_audio.playing:
			crawl_audio.stop()
		if crackle_audio.playing:
			crackle_audio.stop()
		if mat:
			mat.set_shader_parameter("static_amount", 0.035)

	if mat:
		mat.set_shader_parameter("time_sec", _vhs_time)
	rec_label.visible = fmod(_vhs_time, 1.2) < 0.85

	move_and_slide()
