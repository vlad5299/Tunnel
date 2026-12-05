extends Node3D

@onready var tunnel_root: Node3D = $Tunnel
@onready var player: Node3D = $Player

var _ps1_mat: ShaderMaterial

func _ready() -> void:
	_ps1_mat = ShaderMaterial.new()
	_ps1_mat.shader = load("res://shaders/ps1_retro.gdshader")
	_ps1_mat.set_shader_parameter("albedo_tex", load("res://assets/textures/snow_ps1.png"))
	_apply_ps1_and_collision(tunnel_root)
	_spawn_hide_nooks()
	_spawn_distant_monster_audio()

func _apply_ps1_and_collision(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = _ps1_mat
		mi.create_trimesh_collision()
	for child in node.get_children():
		_apply_ps1_and_collision(child)

func _spawn_hide_nooks() -> void:
	if not FileAccess.file_exists("res://hide_nooks.json"):
		return
	var f := FileAccess.open("res://hide_nooks.json", FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_ARRAY:
		return

	for nook in data:
		var area := Area3D.new()
		area.name = "HideNook"
		var pos_arr = nook["entry_pos"]
		area.position = Vector3(pos_arr[0], pos_arr[1], pos_arr[2])
		area.set_meta("hide_pos", Vector3(nook["pos"][0], nook["pos"][1], nook["pos"][2]))
		area.set_meta("exit_pos", Vector3(pos_arr[0], pos_arr[1], pos_arr[2]))
		area.set_meta("hide_yaw", float(nook["yaw"]))

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.2, 0.9, 1.2)
		col.shape = box
		area.add_child(col)
		add_child(area)

		area.body_entered.connect(func(body):
			if body == player and player.has_method("set_nearby_nook"):
				player.set_nearby_nook(area)
		)
		area.body_exited.connect(func(body):
			if body == player and player.has_method("clear_nearby_nook"):
				player.clear_nearby_nook(area)
		)

func _spawn_distant_monster_audio() -> void:
	# Spatial 3D audio sources deep in the maze so you hear crawling & breathing from afar
	var crawl_pos := Vector3(8.8, 0.25, -8.8)
	var p1 := AudioStreamPlayer3D.new()
	p1.stream = load("res://assets/audio/02_monster_crawling.wav")
	p1.position = crawl_pos
	p1.max_distance = 14.0
	p1.unit_size = 2.5
	p1.autoplay = true
	add_child(p1)
	p1.finished.connect(func(): p1.play())

	var breath_pos := Vector3(4.4, 0.25, -13.2)
	var p2 := AudioStreamPlayer3D.new()
	p2.stream = load("res://assets/audio/03_monster_breathing_rattle.wav")
	p2.position = breath_pos
	p2.max_distance = 13.0
	p2.unit_size = 2.2
	p2.autoplay = true
	add_child(p2)
	p2.finished.connect(func(): p2.play())
