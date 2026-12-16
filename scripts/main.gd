extends Node3D

const MAX_DEBRIS := 110
const VOXEL := 0.92
var blocks: Dictionary = {}
var debris_nodes: Array[RigidBody3D] = []
var rng := RandomNumberGenerator.new()
var material_cache: Dictionary = {}

func _ready() -> void:
    rng.randomize()
    _setup_environment()
    _build_ground_and_roads()
    _build_city()
    _build_street_props()

func _mat(color: Color, roughness: float = 0.88) -> StandardMaterial3D:
    var key := color.to_html(false) + "_" + str(roughness)
    if material_cache.has(key):
        return material_cache[key]
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    material_cache[key] = m
    return m

func _setup_environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.16, 0.25, 0.39)
    sky_mat.sky_horizon_color = Color(0.67, 0.72, 0.76)
    sky_mat.ground_bottom_color = Color(0.12, 0.14, 0.16)
    sky_mat.ground_horizon_color = Color(0.43, 0.46, 0.48)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72, 0.77, 0.86)
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.58, 0.64, 0.69)
    env.fog_density = 0.0012
    env.ssr_enabled = false
    $WorldEnvironment.environment = env

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 65.0
    add_child(sun)

func _static_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collision := true) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = pos
    var mesh := BoxMesh.new()
    mesh.size = size
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = _mat(color)
    body.add_child(mi)
    if collision:
        var shape := CollisionShape3D.new()
        var box := BoxShape3D.new()
        box.size = size
        shape.shape = box
        body.add_child(shape)
    parent.add_child(body)
    return body

func _build_ground_and_roads() -> void:
    _static_box(self, Vector3(0, -0.65, 0), Vector3(110, 1, 110), Color(0.22, 0.25, 0.24))
    var asphalt := _mat(Color(0.105, 0.12, 0.13))
    var road_mesh := BoxMesh.new()
    road_mesh.size = Vector3(10.5, 0.12, 100)
    var road := MeshInstance3D.new()
    road.mesh = road_mesh
    road.position = Vector3(0, -0.06, 0)
    road.material_override = asphalt
    add_child(road)
    var cross := MeshInstance3D.new()
    var cross_mesh := BoxMesh.new()
    cross_mesh.size = Vector3(100, 0.12, 10.5)
    cross.mesh = cross_mesh
    cross.position.y = -0.055
    cross.material_override = asphalt
    add_child(cross)
    var line_mat := _mat(Color(0.86, 0.75, 0.43))
    for z in range(-45, 46, 5):
        _visual_box(Vector3(0, 0.012, z), Vector3(0.16, 0.025, 2.1), line_mat)
    for x in range(-45, 46, 5):
        _visual_box(Vector3(x, 0.012, 0), Vector3(2.1, 0.025, 0.16), line_mat)
    var curb_mat := _mat(Color(0.48, 0.49, 0.47))
    for side in [-1, 1]:
        _static_box(self, Vector3(side * 5.55, 0.12, 0), Vector3(0.35, 0.3, 100), Color(0.48, 0.49, 0.47))
        _static_box(self, Vector3(0, 0.12, side * 5.55), Vector3(100, 0.3, 0.35), Color(0.48, 0.49, 0.47))

func _visual_box(pos: Vector3, size: Vector3, material: Material) -> void:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    mi.position = pos
    mi.material_override = material
    add_child(mi)

func _build_city() -> void:
    var palettes := [
        [Color(0.48, 0.51, 0.53), Color(0.62, 0.59, 0.52), Color(0.24, 0.29, 0.33)],
        [Color(0.54, 0.43, 0.34), Color(0.68, 0.62, 0.51), Color(0.20, 0.24, 0.28)],
        [Color(0.38, 0.47, 0.51), Color(0.58, 0.63, 0.64), Color(0.17, 0.22, 0.25)],
        [Color(0.52, 0.53, 0.48), Color(0.70, 0.67, 0.58), Color(0.22, 0.25, 0.24)]
    ]
    var lot_positions := [
        Vector2(-15, -15), Vector2(15, -15), Vector2(-15, 15), Vector2(15, 15)
    ]
    for i in range(lot_positions.size()):
        var lot: Vector2 = lot_positions[i]
        _build_building(Vector3(lot.x, 0, lot.y), palettes[i % palettes.size()], i)

func _build_building(origin: Vector3, palette: Array, seed: int) -> void:
    var w := rng.randi_range(6, 8)
    var d := rng.randi_range(6, 8)
    var floors := rng.randi_range(3, 5)
    var wall: Color = palette[0]
    var trim: Color = palette[1]
    var glass: Color = palette[2]
    var floor_height := 2.6
    var height := floors * floor_height
    # Solid lower floor, upper floors have window openings and visible interiors.
    for y in range(floors * 3):
        var level := int(y / 3)
        for x in range(w):
            for z in range(d):
                var edge := x == 0 or x == w - 1 or z == 0 or z == d - 1
                var is_window := false
                if level > 0 and edge:
                    if (z == 0 or z == d - 1):
                        is_window = x > 1 and x < w - 2 and x % 2 == 0 and y % 3 != 0
                    else:
                        is_window = z > 1 and z < d - 2 and z % 2 == 0 and y % 3 != 0
                if is_window:
                    if y % 3 == 1:
                        _add_voxel(origin + Vector3(x - w / 2.0, y * 0.86 + 0.45, z - d / 2.0), glass, true)
                    continue
                var color: Color = trim if y % 3 == 0 else wall
                if edge and y % 3 == 0:
                    color = trim
                _add_voxel(origin + Vector3(x - w / 2.0, y * 0.86 + 0.45, z - d / 2.0), color, true)
    # Roof parapet and rooftop equipment.
    for x in range(w):
        _add_voxel(origin + Vector3(x - w / 2.0, height + 0.35, -d / 2.0), trim, true)
        _add_voxel(origin + Vector3(x - w / 2.0, height + 0.35, d / 2.0), trim, true)
    for z in range(d):
        _add_voxel(origin + Vector3(-w / 2.0, height + 0.35, z - d / 2.0), trim, true)
        _add_voxel(origin + Vector3(w / 2.0, height + 0.35, z - d / 2.0), trim, true)
    _static_box(self, origin + Vector3(0, height + 0.9, 0), Vector3(2.1, 1.1, 2.1), Color(0.29, 0.31, 0.32))
    # Shopfront / entrance awning.
    _static_box(self, origin + Vector3(0, 1.8, d / 2.0 + 0.45), Vector3(3.8, 0.22, 1.0), Color(0.17, 0.22, 0.25))
    _static_box(self, origin + Vector3(0, 0.9, d / 2.0 + 0.1), Vector3(2.0, 1.7, 0.12), glass)

func _add_voxel(pos: Vector3, color: Color, destructible: bool) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    if destructible:
        body.set_meta("destructible", true)
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE * VOXEL
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = _mat(color)
    body.add_child(mi)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3.ONE * VOXEL
    shape.shape = box
    body.add_child(shape)
    add_child(body)
    if destructible:
        blocks[body.get_instance_id()] = body

func _build_street_props() -> void:
    for z in range(-36, 37, 12):
        for side in [-1, 1]:
            var x: float = float(side) * 7.0
            _static_box(self, Vector3(x, 2.1, z), Vector3(0.16, 4.2, 0.16), Color(0.18, 0.2, 0.21))
            _static_box(self, Vector3(x, 4.2, z), Vector3(0.9, 0.18, 0.55), Color(0.9, 0.78, 0.48))
    # Parked cars with destructible body panels.
    for i in range(4):
        var z := -25.0 + i * 15.0
        var x := 7.8 if i % 2 == 0 else -7.8
        _static_box(self, Vector3(x, 0.65, z), Vector3(2.1, 0.8, 4.0), Color(0.25 + i * 0.08, 0.18, 0.16 + i * 0.09))
        _static_box(self, Vector3(x, 1.22, z), Vector3(1.65, 0.55, 2.0), Color(0.13, 0.19, 0.23))
        for side in [-1, 1]:
            _static_box(self, Vector3(x + float(side) * 0.92, 0.38, z - 1.2), Vector3(0.22, 0.48, 0.85), Color(0.08, 0.09, 0.1))

func destroy_at(world_position: Vector3, radius: float = 1.5, power: float = 3.2, limit_override: int = -1) -> int:
    var candidates: Array[StaticBody3D] = []
    for value in blocks.values():
        if is_instance_valid(value) and value.global_position.distance_to(world_position) <= radius:
            candidates.append(value)
    candidates.sort_custom(func(a, b): return a.global_position.distance_to(world_position) < b.global_position.distance_to(world_position))
    var limit := mini(limit_override if limit_override > 0 else (18 if radius > 2.0 else 5), candidates.size())
    for i in range(limit):
        var block := candidates[i]
        blocks.erase(block.get_instance_id())
        var color: Color = block.get_child(0).material_override.albedo_color
        _spawn_debris(block.global_position, color, power, world_position)
        block.queue_free()
    return limit

func explode(world_position: Vector3, radius: float = 5.0) -> void:
    destroy_at(world_position, radius, 10.0, 36)
    _spawn_blast(world_position, radius)

func _spawn_debris(pos: Vector3, color: Color, power: float, origin: Vector3) -> void:
    var debris := RigidBody3D.new()
    debris.global_position = pos
    debris.mass = 0.55
    debris.linear_damp = 0.12
    var size := rng.randf_range(0.35, 0.85)
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE * size
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = _mat(color.darkened(0.06))
    debris.add_child(mi)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = mesh.size
    shape.shape = box
    debris.add_child(shape)
    add_child(debris)
    var direction := pos - origin
    if direction.length() < 0.05:
        direction = Vector3.UP
    direction = direction.normalized()
    direction.y = maxf(direction.y, 0.48)
    debris.apply_central_impulse(direction * power * rng.randf_range(0.65, 1.35))
    debris_nodes.append(debris)
    if debris_nodes.size() > MAX_DEBRIS:
        var old: RigidBody3D = debris_nodes.pop_front()
        if is_instance_valid(old):
            old.queue_free()
    get_tree().create_timer(7.0).timeout.connect(func():
        if is_instance_valid(debris):
            debris.queue_free()
            debris_nodes.erase(debris))

func _spawn_blast(pos: Vector3, radius: float) -> void:
    var flash := OmniLight3D.new()
    flash.position = pos
    flash.light_color = Color(1.0, 0.38, 0.12)
    flash.light_energy = 7.0
    flash.omni_range = radius * 2.5
    add_child(flash)
    var sphere := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.25
    mesh.height = 0.5
    sphere.mesh = mesh
    sphere.position = pos
    sphere.material_override = _mat(Color(1.0, 0.38, 0.12, 0.65), 0.3)
    add_child(sphere)
    var tween := create_tween()
    tween.tween_property(sphere, "scale", Vector3.ONE * radius * 2.0, 0.28)
    tween.parallel().tween_property(flash, "light_energy", 0.0, 0.28)
    tween.tween_callback(func():
        if is_instance_valid(sphere): sphere.queue_free()
        if is_instance_valid(flash): flash.queue_free())
