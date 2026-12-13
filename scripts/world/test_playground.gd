extends Node3D

@onready var sun_light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var player: PlayerController = $Player
@onready var multimesh_pillars: MultiMeshInstance3D = $MultiMeshPillars

func _ready() -> void:
	SettingsManager.register_scene_targets(player.camera_rig.camera, sun_light, world_env)
	_populate_instanced_bollards()

func _populate_instanced_bollards() -> void:
	if multimesh_pillars == null or multimesh_pillars.multimesh == null:
		return
	var mm: MultiMesh = multimesh_pillars.multimesh
	var count: int = 32
	mm.instance_count = count
	for i: int in range(count):
		var side: float = -18.0 if (i % 2 == 0) else 18.0
		var z_pos: float = -45.0 + float(i / 2) * 6.0
		var xf: Transform3D = Transform3D(Basis.IDENTITY, Vector3(side, 0.5, z_pos))
		mm.set_instance_transform(i, xf)
