extends CharacterBody3D

const WALK_SPEED := 5.8
const RUN_SPEED := 9.0
const JUMP_VELOCITY := 5.4
const GRAVITY := 17.0
const REACH := 13.0

var look_sensitivity := 0.0027
var pitch := 0.0
var touch_look_id := -1
var move_vector := Vector2.ZERO
var run_enabled := false
var selected_tool := 0
var camera: Camera3D
var hud: CanvasLayer
var status_label: Label
var tool_label: Label
var fire_button: Button

const TOOL_NAMES := ["КУВАЛДА", "ДРОБОВИК", "ЗАРЯД"]

func _ready() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 1.8
    var collision := CollisionShape3D.new()
    collision.shape = capsule
    collision.position.y = 0.9
    add_child(collision)
    camera = Camera3D.new()
    camera.position = Vector3(0, 1.55, 0)
    camera.current = true
    camera.fov = 82
    add_child(camera)
    _make_hud()
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    var input_dir := -global_transform.basis.z * move_vector.y + global_transform.basis.x * move_vector.x
    input_dir.y = 0
    input_dir = input_dir.normalized()
    var speed := RUN_SPEED if run_enabled or Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
    velocity.x = move_toward(velocity.x, input_dir.x * speed, delta * 24.0)
    velocity.z = move_toward(velocity.z, input_dir.z * speed, delta * 24.0)
    if Input.is_key_pressed(KEY_SPACE) and is_on_floor():
        velocity.y = JUMP_VELOCITY
    move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().size.x * 0.43:
            touch_look_id = event.index
    elif event is InputEventScreenDrag and event.index == touch_look_id:
        _look(event.relative)
    elif event is InputEventScreenTouch and not event.pressed and event.index == touch_look_id:
        touch_look_id = -1
    elif event is InputEventKey and event.pressed:
        if event.keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.keycode == KEY_1:
            _select_tool(0)
        elif event.keycode == KEY_2:
            _select_tool(1)
        elif event.keycode == KEY_3:
            _select_tool(2)

func _look(delta_pos: Vector2) -> void:
    rotate_y(-delta_pos.x * look_sensitivity)
    pitch = clamp(pitch - delta_pos.y * look_sensitivity, -1.42, 1.42)
    camera.rotation.x = pitch

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := Panel.new()
    panel.position = Vector2(18, 14)
    panel.size = Vector2(285, 86)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.05, 0.065, 0.82)
    style.set_corner_radius_all(13)
    panel.add_theme_stylebox_override("panel", style)
    hud.add_child(panel)
    var title := Label.new()
    title.text = "VOXEL CITY  /  FREE ROAM"
    title.position = Vector2(14, 10)
    title.add_theme_font_size_override("font_size", 17)
    panel.add_child(title)
    status_label = Label.new()
    status_label.text = "Разрушай окружение. Найди свой путь."
    status_label.position = Vector2(14, 43)
    status_label.add_theme_font_size_override("font_size", 13)
    panel.add_child(status_label)

    tool_label = Label.new()
    tool_label.text = "ИНСТРУМЕНТ: " + TOOL_NAMES[selected_tool]
    tool_label.anchor_left = 0.5
    tool_label.anchor_right = 0.5
    tool_label.position = Vector2(-115, 18)
    tool_label.size = Vector2(230, 36)
    tool_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tool_label.add_theme_font_size_override("font_size", 16)
    hud.add_child(tool_label)

    _make_button("ОГОНЬ", Vector2(-145, -105), Vector2(126, 68), _fire, Color(0.75, 0.29, 0.16))
    _make_button("ИНСТРУМЕНТ", Vector2(-285, -105), Vector2(126, 68), _next_tool, Color(0.22, 0.37, 0.54))
    _make_button("ПРЫЖОК", Vector2(-145, -185), Vector2(126, 62), _jump, Color(0.2, 0.43, 0.62))
    _make_button("БЕГ", Vector2(-285, -185), Vector2(126, 62), _toggle_run, Color(0.2, 0.48, 0.34))
    _move_button("▲", Vector2(30, -208), Vector2(82, 58), Vector2(0, 1))
    _move_button("▼", Vector2(30, -72), Vector2(82, 58), Vector2(0, -1))
    _move_button("◀", Vector2(-5, -140), Vector2(72, 58), Vector2(-1, 0))
    _move_button("▶", Vector2(105, -140), Vector2(72, 58), Vector2(1, 0))
    _make_button("СТОП", Vector2(30, -140), Vector2(72, 58), func(): move_vector = Vector2.ZERO, Color(0.3, 0.33, 0.36))

func _make_button(caption: String, offset: Vector2, button_size: Vector2, callback: Callable, color: Color) -> void:
    var button := Button.new()
    button.text = caption
    button.size = button_size
    button.anchor_left = 1.0 if offset.x < 0 else 0.0
    button.anchor_right = button.anchor_left
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.add_theme_font_size_override("font_size", 15)
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(15)
    style.content_margin_left = 5
    style.content_margin_right = 5
    button.add_theme_stylebox_override("normal", style)
    var pressed := style.duplicate()
    pressed.bg_color = color.lightened(0.18)
    button.add_theme_stylebox_override("pressed", pressed)
    button.pressed.connect(callback)
    hud.add_child(button)

func _move_button(caption: String, offset: Vector2, button_size: Vector2, direction: Vector2) -> void:
    var button := Button.new()
    button.text = caption
    button.size = button_size
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.add_theme_font_size_override("font_size", 18)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.12, 0.19, 0.25, 0.88)
    style.set_corner_radius_all(14)
    button.add_theme_stylebox_override("normal", style)
    button.button_down.connect(func(): move_vector = direction)
    button.button_up.connect(func(): if move_vector == direction: move_vector = Vector2.ZERO)
    hud.add_child(button)

func _jump() -> void:
    if is_on_floor():
        velocity.y = JUMP_VELOCITY

func _toggle_run() -> void:
    run_enabled = not run_enabled
    status_label.text = "Бег включён" if run_enabled else "Обычная скорость"

func _next_tool() -> void:
    _select_tool((selected_tool + 1) % TOOL_NAMES.size())

func _select_tool(index: int) -> void:
    selected_tool = index
    tool_label.text = "ИНСТРУМЕНТ: " + TOOL_NAMES[selected_tool]

func _ray_hit(direction: Vector3 = Vector3.ZERO) -> Dictionary:
    var from := camera.global_position
    var dir := -camera.global_transform.basis.z if direction == Vector3.ZERO else direction.normalized()
    var query := PhysicsRayQueryParameters3D.create(from, from + dir * REACH)
    query.exclude = [get_rid()]
    return get_world_3d().direct_space_state.intersect_ray(query)

func _fire() -> void:
    if selected_tool == 0:
        _use_hammer()
    elif selected_tool == 1:
        _use_shotgun()
    else:
        _use_charge()

func _use_hammer() -> void:
    var hit := _ray_hit()
    if hit and hit.collider is StaticBody3D and hit.collider.get_meta("destructible", false):
        var count: int = get_parent().destroy_at(hit.position, 1.35, 3.4, 5)
        status_label.text = "Удар! Разрушено: %d" % count
    else:
        status_label.text = "Подойди ближе и целься в стену."

func _use_shotgun() -> void:
    var forward := -camera.global_transform.basis.z
    var right := camera.global_transform.basis.x
    var up := camera.global_transform.basis.y
    var hits := 0
    for i in range(9):
        var spread := right * randf_range(-0.105, 0.105) + up * randf_range(-0.075, 0.075)
        var hit := _ray_hit(forward + spread)
        if hit and hit.collider is StaticBody3D and hit.collider.get_meta("destructible", false):
            hits += get_parent().destroy_at(hit.position, 0.9, 5.0, 2)
    status_label.text = "Выстрел! Разбито блоков: %d" % hits

func _use_charge() -> void:
    var hit := _ray_hit()
    if hit:
        get_parent().explode(hit.position, 5.4)
        status_label.text = "ВЗРЫВ! Обломки разлетаются."
    else:
        status_label.text = "Целься в поверхность для взрыва."

func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT:
            _fire()
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            selected_tool = 2
            _use_charge()
