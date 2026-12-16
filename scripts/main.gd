extends Node3D

const CITY_RADIUS := 3
const MAX_DEBRIS := 90
var blocks: Dictionary = {}
var debris_nodes: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
var player: Node3D

func _ready() -> void:
    rng.randomize()
    player = get_node_or_null("Player")
    _setup_environment()
    _build_city()
    _build_road_markings()
    _build_park()

func _setup_environment() -> void:
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.76, 0.81, 0.9)
    env.ambient_light_energy = 0.8
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.65, 0.73, 0.82)
    env.fog_density = 0.0018
    $WorldEnvironment.environment = env

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.2
    sun.shadow_enabled = true
    add_child(sun)

    var ground := StaticBody3D.new()
    ground.name = "Ground"
    ground.position = Vector3(0, -0.5, 0)
    var ground_mesh := BoxMesh.new()
    ground_mesh.size = Vector3(120, 1, 120)
    var ground_mi := MeshInstance3D.new()
    ground_mi.mesh = ground_mesh
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color(0.19, 0.23, 0.22)
    ground_mi.material_override = ground_mat
    ground.add_child(ground_mi)
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = ground_mesh.size
    ground_shape.shape = ground_box
    ground.add_child(ground_shape)
    add_child(ground)

func _build_city() -> void:
    var palette := [
        Color(0.55, 0.59, 0.63), Color(0.68, 0.58, 0.46),
        Color(0.42, 0.51, 0.59), Color(0.72, 0.70, 0.62),
        Color(0.39, 0.43, 0.48), Color(0.64, 0.68, 0.66)
    ]
    for gx in range(-CITY_RADIUS, CITY_RADIUS + 1):
        for gz in range(-CITY_RADIUS, CITY_RADIUS + 1):
            if abs(gx) <= 1 and abs(gz) <= 1:
                continue
            if rng.randf() < 0.13:
                continue
            var floors := rng.randi_range(3, 6)
            var width := rng.randi_range(3, 5)
            var depth := rng.randi_range(3, 5)
            var base := Vector3(gx * 10.0, 0, gz * 10.0)
            var col: Color = palette[rng.randi_range(0, palette.size() - 1)]
            for y in range(floors):
                for x in range(width):
                    for z in range(depth):
                        if y > 0 and y % 2 == 1 and (x == 0 or x == width - 1) and z % 2 == 0:
                            continue
                        if x > 0 and x < width - 1 and z > 0 and z < depth - 1 and rng.randf() < 0.035:
                            continue
                        var p := base + Vector3(x - width / 2.0, y + 0.5, z - depth / 2.0)
                        var tint := col.lightened(0.07 if (x + z) % 2 == 0 else 0.0)
                        _add_voxel(p, tint)

func _add_voxel(pos: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    body.set_meta("destructible", true)
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE * 0.96
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.9
    mi.material_override = mat
    body.add_child(mi)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3.ONE * 0.96
    shape.shape = box
    body.add_child(shape)
    add_child(body)
    blocks[body.get_instance_id()] = body

func _build_road_markings() -> void:
    var road_mat := StandardMaterial3D.new()
    road_mat.albedo_color = Color(0.82, 0.76, 0.48)
    for i in range(-3, 4):
        for j in range(-5, 6):
            var stripe := MeshInstance3D.new()
            var mesh := BoxMesh.new()
            mesh.size = Vector3(0.18, 0.025, 1.2)
            stripe.mesh = mesh
            stripe.position = Vector3(i * 10.0 + 5.0, 0.02, j * 10.0)
            stripe.material_override = road_mat
            add_child(stripe)

func _build_park() -> void:
    for i in range(14):
        var x := rng.randf_range(-9.0, 9.0)
        var z := rng.randf_range(-9.0, 9.0)
        if abs(x) < 3.0 and abs(z) < 3.0:
            continue
        var trunk := _make_prop(Vector3(x, 1.0, z), Vector3(0.45, 2.0, 0.45), Color(0.32, 0.2, 0.12))
        add_child(trunk)
        var crown := _make_prop(Vector3(x, 2.5, z), Vector3(2.0, 2.0, 2.0), Color(0.16, 0.38, 0.2))
        add_child(crown)

func _make_prop(pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = pos
    var mesh := BoxMesh.new()
    mesh.size = size
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mi.material_override = mat
    body.add_child(mi)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    return body

func destroy_at(world_position: Vector3, radius: float = 1.45, power: float = 3.0) -> int:
    var candidates: Array[Node3D] = []
    for value in blocks.values():
        if is_instance_valid(value) and value.global_position.distance_to(world_position) <= radius:
            candidates.append(value)
    candidates.sort_custom(func(a, b): return a.global_position.distance_to(world_position) < b.global_position.distance_to(world_position))
    var limit := mini(12 if radius > 2.0 else 4, candidates.size())
    for i in range(limit):
        var block := candidates[i]
        blocks.erase(block.get_instance_id())
        var color: Color = block.get_child(0).material_override.albedo_color
        _spawn_debris(block.global_position, color, power, world_position)
        block.queue_free()
    return limit

func explode(world_position: Vector3, radius: float = 4.5) -> void:
    destroy_at(world_position, radius, 9.0)
    _spawn_blast(world_position, radius)

func _spawn_debris(pos: Vector3, color: Color, power: float, origin: Vector3) -> void:
    var debris := RigidBody3D.new()
    debris.global_position = pos
    debris.mass = 0.65
    var mesh := BoxMesh.new()
    mesh.size = Vector3.ONE * rng.randf_range(0.55, 0.9)
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color.darkened(0.08)
    mi.material_override = mat
    debris.add_child(mi)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = mesh.size
    shape.shape = box
    debris.add_child(shape)
    add_child(debris)
    var direction := (pos - origin).normalized()
    if direction.length() < 0.1:
        direction = Vector3.UP
    direction.y = maxf(direction.y, 0.45)
    debris.apply_central_impulse(direction * power * rng.randf_range(0.7, 1.3))
    debris_nodes.append(debris)
    if debris_nodes.size() > MAX_DEBRIS:
        var old: Node3D = debris_nodes.pop_front()
        if is_instance_valid(old):
            old.queue_free()
    get_tree().create_timer(8.0).timeout.connect(func():
        if is_instance_valid(debris):
            debris.queue_free()
            debris_nodes.erase(debris))

func _spawn_blast(pos: Vector3, radius: float) -> void:
    var flash := OmniLight3D.new()
    flash.position = pos
    flash.light_color = Color(1.0, 0.42, 0.12)
    flash.light_energy = 5.0
    flash.omni_range = radius * 3.0
    add_child(flash)
    var timer := get_tree().create_timer(0.22)
    timer.timeout.connect(func():
        if is_instance_valid(flash):
            flash.queue_free())
