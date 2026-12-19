class_name CollectibleSystem
extends RefCounted
## Spawns energy crystals, rare artifacts, and NULL BREAKER pickups.

enum ItemKind {
	CRYSTAL,
	ARTIFACT,
	NULL_BREAKER,
}

static func create_pickup(kind: int, surface: int, local_z: float) -> Node3D:
	var node := Node3D.new()
	node.set_meta("item_kind", kind)
	node.set_meta("surface", surface)
	node.set_meta("collected", false)

	var xy := GameConstants.surface_anchor_xy(surface, GameConstants.CORRIDOR_HALF_WIDTH, GameConstants.CORRIDOR_HALF_HEIGHT, 1.15)
	node.position = Vector3(xy.x, xy.y, local_z)

	var mesh := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true

	match kind:
		ItemKind.CRYSTAL:
			var b := BoxMesh.new()
			b.size = Vector3(0.45, 0.85, 0.45)
			mesh.mesh = b
			mesh.rotation_degrees = Vector3(35.0, 45.0, 0.0)
			mat.albedo_color = Color(0.0, 0.96, 1.0)
			mat.emission = Color(0.0, 0.96, 1.0)
			mat.emission_energy_multiplier = 2.6
		ItemKind.ARTIFACT:
			var t := TorusMesh.new()
			t.inner_radius = 0.42
			t.outer_radius = 0.62
			mesh.mesh = t
			mat.albedo_color = Color(1.0, 0.82, 0.16)
			mat.emission = Color(1.0, 0.78, 0.08)
			mat.emission_energy_multiplier = 3.2
		ItemKind.NULL_BREAKER:
			var p := PrismMesh.new()
			p.size = Vector3(1.1, 1.35, 1.1)
			mesh.mesh = p
			mat.albedo_color = Color(0.84, 0.24, 1.0)
			mat.emission = Color(0.84, 0.24, 1.0)
			mat.emission_energy_multiplier = 3.8

	mesh.material_override = mat
	node.add_child(mesh)
	return node
