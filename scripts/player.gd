extends CharacterBody3D

const SPEED := 6.0
const RUN_SPEED := 9.0
const JUMP_VELOCITY := 5.2
const GRAVITY := 16.0
const REACH := 10.0

var look_sensitivity := 0.003
var pitch := 0.0
var touch_look_id := -1
var last_touch := Vector2.ZERO
var move_vector := Vector2.ZERO
var selected_tool := 0
var hud: CanvasLayer
var camera: Camera3D
var status_label: Label
var joystick_base: Control
var joystick_knob: Control
var joystick_touch := -1
var run_enabled := false

func _ready() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 1.8
    var collision := CollisionShape3D.new()
    collision.shape = capsule
    collision.position = Vector3(0, 0.9, 0)
    add_child(collision)

    camera = Camera3D.new()
    camera.position = Vector3(0, 1.55, 0)
    camera.current = true
    camera.fov = 78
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
    var current_speed := RUN_SPEED if run_enabled or Input.is_key_pressed(KEY_SHIFT) else SPEED
    velocity.x = input_dir.x * current_speed
    velocity.z = input_dir.z * current_speed
    if Input.is_key_pressed(KEY_SPACE) and is_on_floor():
        velocity.y = JUMP_VELOCITY
    move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x > get_viewport().size.x * 0.42:
                touch_look_id = event.index
                last_touch = event.position
        elif event.index == touch_look_id:
            touch_look_id = -1
    elif event is InputEventScreenDrag and event.index == touch_look_id:
        _look(event.relative)
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _look(delta_pos: Vector2) -> void:
    rotate_y(-delta_pos.x * look_sensitivity)
    pitch = clamp(pitch - delta_pos.y * look_sensitivity, -1.35, 1.35)
    camera.rotation.x = pitch

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)

    var title := Label.new()
    title.text = "VOXEL CITY  •  SANDBOX"
    title.position = Vector2(20, 14)
    title.add_theme_font_size_override("font_size", 22)
    hud.add_child(title)

    status_label = Label.new()
    status_label.text = "Свайп справа — обзор  •  Удар — разрушить"
    status_label.position = Vector2(20, 48)
    status_label.add_theme_font_size_override("font_size", 15)
    hud.add_child(status_label)

    _button("УДАР", Vector2(-145, -105), Vector2(122, 70), _use_tool, Color(0.72,0.28,0.18))
    _button("ПРЫЖОК", Vector2(-285, -105), Vector2(122, 70), _jump, Color(0.2,0.43,0.68))
    _button("БОМБА", Vector2(-145, -190), Vector2(122, 65), _explode, Color(0.5,0.28,0.62))
    _button("БЕГ", Vector2(-285, -190), Vector2(122, 65), _toggle_run, Color(0.22,0.5,0.38))
    _move_button("▲", Vector2(28, -205), Vector2(92, 60), Vector2(0, 1))
    _move_button("▼", Vector2(28, -65), Vector2(92, 60), Vector2(0, -1))
    _move_button("◀", Vector2(0, -135), Vector2(72, 60), Vector2(-1, 0))
    _move_button("▶", Vector2(100, -135), Vector2(72, 60), Vector2(1, 0))
    _button("СТОП", Vector2(28, -135), Vector2(72, 60), func(): move_vector = Vector2.ZERO, Color(0.35,0.35,0.35))

func _button(caption: String, offset: Vector2, button_size: Vector2, callback: Callable, color: Color) -> void:
    var button := Button.new()
    button.text = caption
    button.size = button_size
    button.anchor_left = 1.0 if offset.x < 0 else 0.0
    button.anchor_right = button.anchor_left
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.add_theme_font_size_override("font_size", 17)
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = 16
    style.corner_radius_top_right = 16
    style.corner_radius_bottom_left = 16
    style.corner_radius_bottom_right = 16
    style.content_margin_left = 8
    style.content_margin_right = 8
    button.add_theme_stylebox_override("normal", style)
    var pressed_style := style.duplicate()
    pressed_style.bg_color = color.lightened(0.2)
    button.add_theme_stylebox_override("pressed", pressed_style)
    button.pressed.connect(callback)
    hud.add_child(button)

func _move_button(caption: String, offset: Vector2, button_size: Vector2, direction: Vector2) -> void:
    var button := Button.new()
    button.text = caption
    button.size = button_size
    button.anchor_left = 0.0
    button.anchor_right = 0.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.add_theme_font_size_override("font_size", 17)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.22, 0.32, 0.42)
    style.corner_radius_top_left = 16
    style.corner_radius_top_right = 16
    style.corner_radius_bottom_left = 16
    style.corner_radius_bottom_right = 16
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

func _ray_hit() -> Dictionary:
    var from := camera.global_position
    var to := from + -camera.global_transform.basis.z * REACH
    var query := PhysicsRayQueryParameters3D.create(from, to)
    return get_world_3d().direct_space_state.intersect_ray(query)

func _use_tool() -> void:
    var hit := _ray_hit()
    if hit and hit.collider is StaticBody3D and hit.collider.get_meta("destructible", false):
        var removed: int = get_parent().destroy_at(hit.position, 1.5, 3.2)
        status_label.text = "Разрушено блоков: %d" % removed
    else:
        status_label.text = "Наведи прицел на здание и подойди ближе."

func _explode() -> void:
    var hit := _ray_hit()
    if hit:
        get_parent().explode(hit.position, 4.8)
        status_label.text = "БА-БАХ! Взрыв разрушил окрестность."
    else:
        status_label.text = "Смотри на поверхность, чтобы поставить заряд."

func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT:
            _use_tool()
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            _explode()
