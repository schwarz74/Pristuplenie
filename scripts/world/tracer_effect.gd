class_name TracerEffect
extends Node3D
## Short-lived PS2-style 3D visual effects: bullet tracer lines, impact sparks,
## and cigarette smoke puffs. Self-frees when its lifetime ends.

var _lifetime: float = 0.10
var _age: float = 0.0
var _velocity: Vector3 = Vector3.ZERO
var _grow_rate: float = 0.0
var _mat: StandardMaterial3D


static func spawn_tracer(parent: Node, from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	var dist := from_pos.distance_to(to_pos)
	if dist < 0.15:
		return
	var fx := TracerEffect.new()
	fx._lifetime = 0.075
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.022, 0.022, dist)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	fx._mat = mat
	fx.add_child(mi)
	parent.add_child(fx)
	var mid := (from_pos + to_pos) * 0.5
	fx.global_position = mid
	var dir := (to_pos - from_pos).normalized()
	if absf(dir.dot(Vector3.UP)) > 0.99:
		fx.look_at(to_pos, Vector3.RIGHT)
	else:
		fx.look_at(to_pos, Vector3.UP)


static func spawn_impact(parent: Node, hit_pos: Vector3, is_flesh: bool) -> void:
	var fx := TracerEffect.new()
	fx._lifetime = 0.22 if is_flesh else 0.16
	fx._velocity = Vector3(randf_range(-0.8, 0.8), 1.4, randf_range(-0.8, 0.8))
	fx._grow_rate = 1.8
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.14) if is_flesh else Vector3(0.10, 0.10, 0.10)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.82, 0.10, 0.08, 0.92) if is_flesh else Color(0.95, 0.86, 0.55, 0.90)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	fx._mat = mat
	fx.add_child(mi)
	parent.add_child(fx)
	fx.global_position = hit_pos


static func spawn_smoke(parent: Node, pos: Vector3) -> void:
	var fx := TracerEffect.new()
	fx._lifetime = 0.85
	fx._velocity = Vector3(randf_range(-0.25, 0.25), 0.75, randf_range(-0.25, 0.25))
	fx._grow_rate = 1.4
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.12, 0.12)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.78, 0.80, 0.82, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	fx._mat = mat
	fx.add_child(mi)
	parent.add_child(fx)
	fx.global_position = pos


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lifetime:
		queue_free()
		return
	global_position += _velocity * delta
	if _grow_rate > 0.0:
		scale += Vector3.ONE * (_grow_rate * delta)
	if _mat != null:
		var t := 1.0 - (_age / _lifetime)
		_mat.albedo_color.a = clampf(t, 0.0, 1.0)
