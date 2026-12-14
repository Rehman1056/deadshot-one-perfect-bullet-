class_name TargetUnit
extends Node3D

## Stylized low-poly tactical operative with Area3D Head (Layer 2) & Body (Layer 3) hitboxes,
## PathFollow3D patrol support, pause-at-waypoint support, brief mission-start optical glint,
## and pre-baked procedural knockdown animation.

var target_kind: String = "primary" # "primary" | "civilian" | "bodyguard"
var variant: String = "crimson_vest"
var civilian_label: String = "a non-target NPC"
var patrol_points: Array[Vector3] = []
var patrol_speed: float = 0.0
var pause_at_ends: float = 0.0

var _visual_root: Node3D
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _right_arm: MeshInstance3D
var _torso: MeshInstance3D
var _head_mesh: MeshInstance3D
var _glint_mesh: MeshInstance3D
var _beacon_mesh: MeshInstance3D
var _dust_particles: CPUParticles3D
var _head_area: Area3D
var _body_area: Area3D

var _patrol_idx: int = 0
var _patrol_t: float = 0.0
var _patrol_dir: int = 1
var _pause_timer: float = 0.0
var _walk_clock: float = 0.0
var _glint_timer: float = 1.6
var _is_down: bool = false
var _halted: bool = false

func setup(
	p_kind: String,
	p_variant: String,
	start_pos: Vector3,
	p_patrol_points: Array[Vector3] = [],
	p_speed: float = 0.0,
	p_pause: float = 0.0
) -> void:
	target_kind = p_kind
	variant = p_variant
	position = start_pos
	patrol_points = p_patrol_points
	patrol_speed = p_speed
	pause_at_ends = p_pause
	if patrol_points.size() >= 2:
		var seg := patrol_points[1] - patrol_points[0]
		var seg_len_sq := seg.length_squared()
		if seg_len_sq > 0.001:
			_patrol_t = clampf((start_pos - patrol_points[0]).dot(seg) / seg_len_sq, 0.0, 1.0)
	_build_character()

func _build_character() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	if variant == "armored_lead_vehicle" or variant == "armored_escort_vehicle":
		_build_vehicle()
		return

	# Palette by variant for instant silhouette readability at 140m–240m
	var body_hex := "#1E293B"
	var vest_hex := "#DC2626"
	var arm_hex := "#1E293B"
	var head_hex := "#CBD5E1"
	var hat_hex := ""
	var tie_hex := ""
	var visor_glow := ""
	var emissive_hex := ""
	var emissive_strength := 0.0
	var has_beacon := false
	var has_briefcase := false

	match variant:
		"crimson_vest":
			body_hex = "#1E293B"
			vest_hex = "#DC2626"
			arm_hex = "#1E293B"
			hat_hex = "#B91C1C"
		"perimeter_sentry":
			body_hex = "#0F172A"
			vest_hex = "#334155"
			arm_hex = "#1E293B"
			hat_hex = "#0F172A"
		"crimson_beret":
			body_hex = "#334155"
			vest_hex = "#475569"
			arm_hex = "#334155"
			hat_hex = "#EF4444"
		"red_tie_courier":
			body_hex = "#1E293B"
			vest_hex = "#F8FAFC"
			arm_hex = "#F8FAFC"
			hat_hex = "#0F172A"
			tie_hex = "#EF4444"
			has_briefcase = true
		"dark_guard":
			body_hex = "#0F172A"
			vest_hex = "#1E293B"
			arm_hex = "#0F172A"
			hat_hex = "#020617"
		"yellow_mechanic":
			body_hex = "#334155"
			vest_hex = "#FACC15"
			arm_hex = "#334155"
			hat_hex = "#EAB308"
		"recon_beacon":
			body_hex = "#1E293B"
			vest_hex = "#334155"
			arm_hex = "#1E293B"
			hat_hex = "#0F172A"
			has_beacon = true
		"saboteur_visor":
			body_hex = "#E2E8F0"
			vest_hex = "#F8FAFC"
			arm_hex = "#E2E8F0"
			hat_hex = "#1E293B"
			visor_glow = "#38BDF8"
		"thermal_saboteur":
			body_hex = "#F97316"
			vest_hex = "#FACC15"
			arm_hex = "#F97316"
			head_hex = "#FDE047"
			hat_hex = "#EA580C"
			visor_glow = "#FDE047"
			emissive_hex = "#F59E0B"
			emissive_strength = 1.85
		"cold_decoy":
			body_hex = "#0F172A"
			vest_hex = "#1E293B"
			arm_hex = "#0F172A"
			head_hex = "#475569"
			hat_hex = "#020617"
		"director_kael":
			body_hex = "#991B1B"
			vest_hex = "#DC2626"
			arm_hex = "#991B1B"
			hat_hex = "#1E293B"
			has_briefcase = true
		"bodyguard":
			body_hex = "#0F172A"
			vest_hex = "#1E293B"
			arm_hex = "#0F172A"
			hat_hex = "#334155"

	# Slightly scaled-up silhouette (2.25m tall) so targets read crisply at 140m–240m on 720p portrait
	_left_leg = LowPolyBuilder.add_box(_visual_root, Vector3(0.32, 0.95, 0.34), Vector3(-0.22, 0.48, 0.0), body_hex)
	_right_leg = LowPolyBuilder.add_box(_visual_root, Vector3(0.32, 0.95, 0.34), Vector3(0.22, 0.48, 0.0), body_hex)
	_torso = LowPolyBuilder.add_box(_visual_root, Vector3(0.82, 0.95, 0.46), Vector3(0.0, 1.42, 0.0), vest_hex)
	# Arms
	LowPolyBuilder.add_box(_visual_root, Vector3(0.24, 0.82, 0.26), Vector3(-0.56, 1.38, 0.0), arm_hex)
	_right_arm = LowPolyBuilder.add_box(_visual_root, Vector3(0.24, 0.82, 0.26), Vector3(0.56, 1.38, 0.0), arm_hex)
	# Head
	_head_mesh = LowPolyBuilder.add_box(_visual_root, Vector3(0.46, 0.48, 0.46), Vector3(0.0, 2.15, 0.0), head_hex)
	if emissive_strength > 0.0:
		_torso.material_override = LowPolyBuilder.make_flat_mat(vest_hex, 0.0, 0.6, emissive_hex, emissive_strength)
		_head_mesh.material_override = LowPolyBuilder.make_flat_mat(head_hex, 0.0, 0.6, emissive_hex, emissive_strength * 0.9)
		_left_leg.material_override = LowPolyBuilder.make_flat_mat(body_hex, 0.0, 0.7, emissive_hex, emissive_strength * 0.6)
		_right_leg.material_override = LowPolyBuilder.make_flat_mat(body_hex, 0.0, 0.7, emissive_hex, emissive_strength * 0.6)

	if tie_hex != "":
		var tie := LowPolyBuilder.add_box(_visual_root, Vector3(0.20, 0.72, 0.12), Vector3(0.0, 1.44, 0.25), tie_hex, Vector3.ZERO, false)
		tie.material_override = LowPolyBuilder.make_flat_mat(tie_hex, 0.0, 0.5, tie_hex, 0.75)

	if hat_hex != "":
		var hat := LowPolyBuilder.add_box(_visual_root, Vector3(0.54, 0.22, 0.54), Vector3(0.0, 2.44, 0.0), hat_hex)
		if variant == "crimson_beret" or variant == "crimson_vest":
			hat.material_override = LowPolyBuilder.make_flat_mat(hat_hex, 0.0, 0.8, hat_hex, 0.35)

	if visor_glow != "":
		var visor := LowPolyBuilder.add_box(_visual_root, Vector3(0.48, 0.16, 0.24), Vector3(0.0, 2.18, 0.22), visor_glow, Vector3.ZERO, false)
		visor.material_override = LowPolyBuilder.make_flat_mat(visor_glow, 0.2, 0.2, visor_glow, 3.2)

	if has_beacon:
		LowPolyBuilder.add_box(_visual_root, Vector3(0.46, 0.62, 0.28), Vector3(0.0, 1.48, -0.34), "#475569")
		_beacon_mesh = LowPolyBuilder.add_box(_visual_root, Vector3(0.24, 0.24, 0.24), Vector3(0.0, 1.92, -0.34), "#EF4444", Vector3.ZERO, false)
		_beacon_mesh.material_override = LowPolyBuilder.make_flat_mat("#EF4444", 0.0, 0.3, "#EF4444", 3.5)

	if has_briefcase:
		var case_mesh := LowPolyBuilder.add_box(_visual_root, Vector3(0.18, 0.48, 0.62), Vector3(-0.74, 0.92, 0.08), "#E2E8F0")
		case_mesh.material_override = LowPolyBuilder.make_flat_mat("#E2E8F0", 0.75, 0.3, "#F8FAFC", 0.45)

	# Brief optical glint at mission start for primary target identification
	if target_kind == "primary":
		_glint_mesh = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.55
		sm.height = 1.1
		sm.radial_segments = 6
		sm.rings = 3
		_glint_mesh.mesh = sm
		_glint_mesh.position = Vector3(0.0, 2.35, 0.0)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(1.0, 0.85, 0.35, 0.75)
		gmat.emission_enabled = true
		gmat.emission = Color("#FBBF24")
		gmat.emission_energy_multiplier = 3.2
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glint_mesh.material_override = gmat
		_visual_root.add_child(_glint_mesh)

	# Generous, fair mobile Area3D hitboxes: Layer 2 = Head, Layer 3 = Body
	_head_area = Area3D.new()
	_head_area.collision_layer = 2
	_head_area.collision_mask = 0
	_head_area.set_meta("target_ref", self)
	_head_area.set_meta("is_head", true)
	var head_cs := CollisionShape3D.new()
	var head_shape := SphereShape3D.new()
	head_shape.radius = 0.48
	head_cs.shape = head_shape
	head_cs.position = Vector3(0.0, 2.22, 0.0)
	_head_area.add_child(head_cs)
	_visual_root.add_child(_head_area)

	_body_area = Area3D.new()
	_body_area.collision_layer = 4 # Bit 3 = Layer 3
	_body_area.collision_mask = 0
	_body_area.set_meta("target_ref", self)
	_body_area.set_meta("is_head", false)
	var body_cs := CollisionShape3D.new()
	var body_shape := CapsuleShape3D.new()
	body_shape.radius = 0.58
	body_shape.height = 1.75
	body_cs.shape = body_shape
	body_cs.position = Vector3(0.0, 1.05, 0.0)
	_body_area.add_child(body_cs)
	_visual_root.add_child(_body_area)

func _build_vehicle() -> void:
	var is_vip := (variant == "armored_lead_vehicle")
	var vmesh := LowPolyBuilder.create_armored_vehicle(
		"#4B5320" if is_vip else "#1E293B",
		"#334155" if is_vip else "#0F172A"
	)
	_visual_root.add_child(vmesh)
	if is_vip:
		# Glowing crimson-amber VIP armored roof stripe + flashing roof beacon so center truck pops at 385m
		var stripe := LowPolyBuilder.add_box(vmesh, Vector3(2.86, 0.22, 4.7), Vector3(0.0, 3.12, -1.35), "#DC2626", Vector3.ZERO, false)
		stripe.material_override = LowPolyBuilder.make_flat_mat("#DC2626", 0.2, 0.3, "#F59E0B", 1.35)
		var hood_mark := LowPolyBuilder.add_box(vmesh, Vector3(2.55, 0.20, 0.72), Vector3(0.0, 2.22, 3.05), "#F59E0B", Vector3.ZERO, false)
		hood_mark.material_override = LowPolyBuilder.make_flat_mat("#F59E0B", 0.2, 0.3, "#FBBF24", 1.6)
		_beacon_mesh = LowPolyBuilder.add_box(vmesh, Vector3(0.62, 0.48, 0.62), Vector3(0.0, 3.45, -0.8), "#EF4444", Vector3.ZERO, false)
		_beacon_mesh.material_override = LowPolyBuilder.make_flat_mat("#EF4444", 0.0, 0.15, "#F59E0B", 4.2)

	# Rear desert tire dust trail
	_dust_particles = CPUParticles3D.new()
	_dust_particles.amount = 18
	_dust_particles.lifetime = 0.75
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust_particles.emission_box_extents = Vector3(1.1, 0.25, 0.4)
	_dust_particles.direction = Vector3(0.0, 0.45, -1.0)
	_dust_particles.spread = 22.0
	_dust_particles.initial_velocity_min = 2.0
	_dust_particles.initial_velocity_max = 4.5
	_dust_particles.gravity = Vector3(0.0, 0.5, 0.0)
	var dmesh := BoxMesh.new()
	dmesh.size = Vector3(0.45, 0.45, 0.45)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.72, 0.54, 0.36, 0.55)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmesh.material = dmat
	_dust_particles.mesh = dmesh
	_dust_particles.position = Vector3(0.0, 0.55, -3.9)
	_visual_root.add_child(_dust_particles)

	if is_vip and target_kind == "primary":
		_glint_mesh = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.78
		sm.height = 1.56
		sm.radial_segments = 6
		sm.rings = 3
		_glint_mesh.mesh = sm
		_glint_mesh.position = Vector3(0.0, 3.35, -0.4)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(1.0, 0.85, 0.35, 0.75)
		gmat.emission_enabled = true
		gmat.emission = Color("#FBBF24")
		gmat.emission_energy_multiplier = 3.2
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glint_mesh.material_override = gmat
		_visual_root.add_child(_glint_mesh)

	# Generous vehicle hitboxes: Layer 2 = roof turret / engine critical, Layer 3 = armored hull
	_head_area = Area3D.new()
	_head_area.collision_layer = 2
	_head_area.collision_mask = 0
	_head_area.set_meta("target_ref", self)
	_head_area.set_meta("is_head", true)
	var fw_cs := CollisionShape3D.new()
	var fw_shape := BoxShape3D.new()
	fw_shape.size = Vector3(3.1, 1.5, 4.2)
	fw_cs.shape = fw_shape
	fw_cs.position = Vector3(0.0, 2.65, 0.4)
	_head_area.add_child(fw_cs)
	_visual_root.add_child(_head_area)

	# Layer 3 = Armored Hull
	_body_area = Area3D.new()
	_body_area.collision_layer = 4
	_body_area.collision_mask = 0
	_body_area.set_meta("target_ref", self)
	_body_area.set_meta("is_head", false)
	var ch_cs := CollisionShape3D.new()
	var ch_shape := BoxShape3D.new()
	ch_shape.size = Vector3(3.2, 2.4, 7.6)
	ch_cs.shape = ch_shape
	ch_cs.position = Vector3(0.0, 1.5, 0.0)
	_body_area.add_child(ch_cs)
	_visual_root.add_child(_body_area)

func halt_motion() -> void:
	_halted = true
	if _dust_particles:
		_dust_particles.emitting = false

func _process(delta: float) -> void:
	if _is_down:
		return

	_walk_clock += delta

	# Fade mission-start optical glint after 1.6s of active aiming
	if _glint_mesh and _glint_mesh.visible:
		if GameManager.current_state == GameManager.GameState.AIMING:
			_glint_timer -= delta
			var pulse := 0.65 + 0.35 * sin(_walk_clock * 14.0)
			_glint_mesh.scale = Vector3.ONE * pulse * clampf(_glint_timer, 0.0, 1.0)
			if _glint_timer <= 0.0:
				_glint_mesh.visible = false

	# Blinking red beacon on Mission 3 Recon Specialist
	if _beacon_mesh:
		_beacon_mesh.visible = fmod(_walk_clock, 1.1) < 0.65

	# Multi-waypoint patrol movement (with optional pause at ends)
	var is_moving := false
	if not _halted and patrol_points.size() >= 2 and patrol_speed > 0.0:
		if _pause_timer > 0.0:
			_pause_timer -= delta
		else:
			var next_idx := _patrol_idx + _patrol_dir
			if next_idx >= patrol_points.size() or next_idx < 0:
				_patrol_dir = -_patrol_dir
				next_idx = clampi(_patrol_idx + _patrol_dir, 0, patrol_points.size() - 1)
			var a := patrol_points[_patrol_idx]
			var b := patrol_points[next_idx]
			var seg_len := maxf(0.1, a.distance_to(b))
			_patrol_t += (patrol_speed / seg_len) * delta
			if _patrol_t >= 1.0:
				_patrol_t = 0.0
				_patrol_idx = next_idx
				if _patrol_idx == patrol_points.size() - 1 or _patrol_idx == 0:
					_patrol_dir = -_patrol_dir
					_pause_timer = pause_at_ends
			var next_pos := a.lerp(b, _patrol_t)
			var move_vec := next_pos - position
			if move_vec.length_squared() > 0.0001:
				is_moving = true
				_visual_root.rotation.y = atan2(move_vec.x, move_vec.z)
			position = next_pos

	# Procedural stride or subtle lookout / watch-check animation (humanoids only)
	if _left_leg and _right_leg and _torso:
		if is_moving:
			var swing := sin(_walk_clock * 7.5) * 0.42
			_left_leg.rotation.x = swing
			_right_leg.rotation.x = -swing
			if _right_arm:
				_right_arm.rotation.x = lerpf(_right_arm.rotation.x, -swing * 0.6, minf(1.0, delta * 10.0))
		else:
			_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, minf(1.0, delta * 8.0))
			_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, minf(1.0, delta * 8.0))
			_torso.rotation.y = sin(_walk_clock * 1.4) * 0.16
			if _right_arm and variant == "red_tie_courier":
				_right_arm.rotation.x = lerpf(_right_arm.rotation.x, -0.85, minf(1.0, delta * 8.0))

func trigger_hit_knockdown() -> void:
	if variant == "armored_escort_vehicle":
		var tw_recoil := create_tween()
		tw_recoil.tween_property(_visual_root, "rotation_degrees:z", 5.5, 0.12)
		tw_recoil.tween_property(_visual_root, "rotation_degrees:z", 0.0, 0.25)
		return
	if _is_down:
		return
	_is_down = true
	halt_motion()
	if _glint_mesh:
		_glint_mesh.visible = false
	if _head_area:
		_head_area.collision_layer = 0
	if _body_area:
		_body_area.collision_layer = 0
	if variant == "armored_lead_vehicle":
		# Blacken & scorch the hull on rocket detonation
		var scorch := LowPolyBuilder.make_flat_mat("#111827", 0.1, 0.92, "#EA580C", 0.35)
		_recolor_subtree(_visual_root, scorch)
		# Dramatic upward blast launch + mid-air flip + slam back onto highway
		var tw_v := create_tween()
		tw_v.set_ignore_time_scale(true)
		tw_v.set_parallel(true)
		tw_v.tween_property(_visual_root, "position:y", 6.8, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw_v.tween_property(_visual_root, "rotation_degrees:z", 168.0, 0.88).set_ease(Tween.EASE_OUT)
		tw_v.tween_property(_visual_root, "rotation_degrees:x", -38.0, 0.88).set_ease(Tween.EASE_OUT)
		tw_v.chain().tween_property(_visual_root, "position:y", 0.35, 0.48).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
		return

func _recolor_subtree(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for ch in node.get_children():
		_recolor_subtree(ch, mat)
	var tw := create_tween()
	tw.set_parallel(true)
	if variant == "thermal_saboteur":
		var white_hot := LowPolyBuilder.make_flat_mat("#FFFFFF", 0.0, 0.2, "#FFFFFF", 4.5)
		for part in [_torso, _head_mesh, _left_leg, _right_leg]:
			if part:
				part.material_override = white_hot
	tw.tween_property(_visual_root, "rotation_degrees:x", -88.0, 0.48).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
	tw.tween_property(_visual_root, "position:y", -0.35, 0.48).set_ease(Tween.EASE_IN)
	tw.tween_property(_visual_root, "position:z", _visual_root.position.z - 0.65, 0.48).set_ease(Tween.EASE_OUT)
