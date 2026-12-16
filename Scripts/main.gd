extends Node3D

const ROAD_LENGTH := 1400.0
const TREE_COUNT := 720

var truck: CharacterBody3D
var camera: Camera3D
var speed := 0.0
var fuel := 100.0
var money := 2500
var deliveries := 0
var hud: Label
var notice: Label
var delivery_area: Area3D
var rng := RandomNumberGenerator.new()
var snow: StandardMaterial3D
var asphalt: StandardMaterial3D
var pine: StandardMaterial3D
var red: StandardMaterial3D
var metal: StandardMaterial3D
var dark: StandardMaterial3D

func _ready() -> void:
    rng.seed = 24681357
    for action in ["accelerate", "brake", "steer_left", "steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    _make_materials()
    _make_environment()
    _make_road()
    _make_forest()
    _make_settlements()
    _make_truck()
    _make_delivery()
    _make_hud()
    notice.text = "Зимний рейс начался. Следуй по дороге к пункту разгрузки."

func _physics_process(delta: float) -> void:
    if truck == null:
        return
    var throttle := Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
    var steering := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
    speed = move_toward(speed, throttle * 24.0 if fuel > 0.0 else 0.0, (10.0 if throttle != 0.0 else 5.0) * delta)
    truck.rotate_y(-steering * delta * clampf(absf(speed) / 8.0, 0.0, 1.0) * 0.75)
    var forward := -truck.global_transform.basis.z
    truck.velocity.x = forward.x * speed
    truck.velocity.z = forward.z * speed
    truck.velocity.y -= 24.0 * delta
    truck.move_and_slide()
    fuel = maxf(0.0, fuel - absf(speed) * delta * 0.00075)
    if camera:
        camera.position = camera.position.lerp(Vector3(0, 7.2, 13.5), delta * 2.0)
    hud.text = "СКОРОСТЬ %03d км/ч     ТОПЛИВО %d%%     ДЕНЬГИ %d ₽" % [int(absf(speed) * 3.2), int(fuel), money]

func _mat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _make_materials() -> void:
    snow = _mat(Color(0.86, 0.92, 0.98), 0.95)
    asphalt = _mat(Color(0.20, 0.25, 0.30), 0.9)
    pine = _mat(Color(0.035, 0.16, 0.12))
    red = _mat(Color(0.72, 0.12, 0.07), 0.5)
    metal = _mat(Color(0.68, 0.75, 0.80), 0.55)
    dark = _mat(Color(0.10, 0.15, 0.18))

func _make_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72, 0.82, 0.94)
    env.ambient_light_energy = 0.7
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.76, 0.84, 0.92)
    env.fog_density = 0.0018
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.15
    sun.shadow_enabled = true
    add_child(sun)

func _make_road() -> void:
    _box("SnowField", Vector3(0, -0.65, -ROAD_LENGTH * 0.5), Vector3(260, 1, ROAD_LENGTH + 300), snow)
    _box("WinterRoad", Vector3(0, -0.08, -ROAD_LENGTH * 0.5), Vector3(13, 0.22, ROAD_LENGTH + 80), asphalt)
    _box("SnowEdgeL", Vector3(-7.3, -0.02, -ROAD_LENGTH * 0.5), Vector3(1.6, 0.16, ROAD_LENGTH + 80), snow)
    _box("SnowEdgeR", Vector3(7.3, -0.02, -ROAD_LENGTH * 0.5), Vector3(1.6, 0.16, ROAD_LENGTH + 80), snow)
    for z in range(0, int(ROAD_LENGTH), 24):
        _visual_box("RoadMarker", Vector3(0, 0.045, -float(z)), Vector3(0.16, 0.025, 8), _mat(Color(0.82, 0.87, 0.9)))

func _make_forest() -> void:
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.16
    trunk_mesh.bottom_radius = 0.25
    trunk_mesh.height = 3.0
    var crown_mesh := CylinderMesh.new()
    crown_mesh.top_radius = 0.0
    crown_mesh.bottom_radius = 1.55
    crown_mesh.height = 5.8
    var trunks := MultiMesh.new()
    trunks.transform_format = MultiMesh.TRANSFORM_3D
    trunks.mesh = trunk_mesh
    trunks.instance_count = TREE_COUNT
    var crowns := MultiMesh.new()
    crowns.transform_format = MultiMesh.TRANSFORM_3D
    crowns.mesh = crown_mesh
    crowns.instance_count = TREE_COUNT
    for i in range(TREE_COUNT):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * rng.randf_range(15.0, 112.0)
        var z := -rng.randf_range(8.0, ROAD_LENGTH)
        var s := rng.randf_range(0.72, 1.45)
        var p := Vector3(x, 0.8, z)
        var b := Basis().scaled(Vector3(s, s, s))
        trunks.set_instance_transform(i, Transform3D(b, p + Vector3(0, 1.5 * s, 0)))
        crowns.set_instance_transform(i, Transform3D(b, p + Vector3(0, 4.4 * s, 0)))
    var ti := MultiMeshInstance3D.new()
    ti.multimesh = trunks
    ti.material_override = dark
    add_child(ti)
    var ci := MultiMeshInstance3D.new()
    ci.multimesh = crowns
    ci.material_override = pine
    add_child(ci)

func _make_settlements() -> void:
    _base(Vector3(25, 0, 8), "MAIN_BASE")
    _town(Vector3(-38, 0, -470), "NORTH")
    _base(Vector3(28, 0, -490), "BASE_2")
    _town(Vector3(40, 0, -1010), "FOREST")
    _base(Vector3(-30, 0, -1040), "BASE_3")

func _base(p: Vector3, label: String) -> void:
    _box(label + "_Yard", p + Vector3(0, -0.12, 0), Vector3(58, 0.25, 42), _mat(Color(0.72, 0.79, 0.84)))
    _box(label + "_Warehouse", p + Vector3(17, 4, -12), Vector3(22, 8, 15), _mat(Color(0.35, 0.40, 0.44)))
    _box(label + "_Roof", p + Vector3(17, 8.4, -12), Vector3(23, 0.8, 16), snow)
    _box(label + "_Office", p + Vector3(-15, 2.5, -12), Vector3(12, 5, 10), metal)

func _town(p: Vector3, town_name: String) -> void:
    for i in range(8):
        var x := float(i % 4) * 15.0 - 24.0
        var z := float(i / 4) * -20.0
        var h := rng.randf_range(5.0, 9.0)
        _box(town_name + "_House", p + Vector3(x, h * 0.5, z), Vector3(10, h, 11), _mat(Color(0.46, 0.51, 0.56)))
        _box(town_name + "_Roof", p + Vector3(x, h + 0.25, z), Vector3(11, 0.5, 12), snow)

func _make_truck() -> void:
    truck = CharacterBody3D.new()
    truck.name = "PlayerTruck"
    truck.position = Vector3(0, 1.0, -20)
    add_child(truck)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.7, 2.5, 6.5)
    collision.shape = shape
    collision.position = Vector3(0, 0.25, 0)
    truck.add_child(collision)
    _truck_box("Chassis", Vector3(0, -0.25, 0), Vector3(2.6, 0.65, 6.1), dark)
    _truck_box("Cab", Vector3(0, 0.85, -1.75), Vector3(2.45, 1.75, 2.0), red)
    _truck_box("Windshield", Vector3(0, 1.05, -2.78), Vector3(2.1, 1.1, 0.08), _mat(Color(0.15, 0.27, 0.34), 0.25))
    _truck_box("Trailer", Vector3(0, 1.05, 3.9), Vector3(2.55, 2.7, 5.2), metal)
    for x in [-1.25, 1.25]:
        for z in [-2.0, 0.0, 2.0, 4.6]:
            var wheel := MeshInstance3D.new()
            var mesh := CylinderMesh.new()
            mesh.top_radius = 0.55
            mesh.bottom_radius = 0.55
            mesh.height = 0.32
            wheel.mesh = mesh
            wheel.material_override = dark
            wheel.rotation_degrees.z = 90
            wheel.position = Vector3(x, -0.65, z)
            truck.add_child(wheel)
    camera = Camera3D.new()
    camera.position = Vector3(0, 7.2, 13.5)
    camera.rotation_degrees = Vector3(-18, 0, 0)
    camera.current = true
    truck.add_child(camera)

func _truck_box(n: String, p: Vector3, s: Vector3, material: Material) -> void:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = s
    mi.mesh = mesh
    mi.material_override = material
    mi.position = p
    mi.name = n
    truck.add_child(mi)

func _make_delivery() -> void:
    _spawn_delivery(-210.0)

func _spawn_delivery(z: float) -> void:
    delivery_area = Area3D.new()
    delivery_area.position = Vector3(0, 1.0, z)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(18, 5, 18)
    cs.shape = shape
    delivery_area.add_child(cs)
    delivery_area.body_entered.connect(_on_delivery)
    add_child(delivery_area)
    _visual_box("DeliveryMarker", Vector3(0, 0.12, z), Vector3(15, 0.15, 0.5), _mat(Color(0.95, 0.62, 0.12), 0.5))

func _on_delivery(body: Node3D) -> void:
    if body != truck:
        return
    deliveries += 1
    money += 750
    delivery_area.queue_free()
    notice.text = "Груз доставлен! +750 ₽. Следующий пункт отмечен."
    _spawn_delivery(-210.0 - float(deliveries) * 260.0)

func _make_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(22, 18)
    hud.add_theme_font_size_override("font_size", 22)
    hud.add_theme_color_override("font_color", Color(0.05, 0.09, 0.13))
    hud.text = "СКОРОСТЬ 000 км/ч     ТОПЛИВО 100%     ДЕНЬГИ 2500 ₽"
    layer.add_child(hud)
    notice = Label.new()
    notice.position = Vector2(22, 58)
    notice.add_theme_font_size_override("font_size", 17)
    notice.add_theme_color_override("font_color", Color(0.08, 0.12, 0.16))
    layer.add_child(notice)
    _touch_button(layer, "◀", Vector2(28, -112), "steer_left", true)
    _touch_button(layer, "▶", Vector2(126, -112), "steer_right", true)
    _touch_button(layer, "ГАЗ", Vector2(-150, -120), "accelerate", false)
    _touch_button(layer, "ТОРМОЗ", Vector2(-150, -56), "brake", false)

func _touch_button(layer: CanvasLayer, caption: String, offset: Vector2, action: String, left_side: bool) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(88, 72)
    button.add_theme_font_size_override("font_size", 20)
    button.anchor_left = 0.0 if left_side else 1.0
    button.anchor_right = 0.0 if left_side else 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    layer.add_child(button)

func _box(n: String, p: Vector3, s: Vector3, material: Material) -> void:
    var body := StaticBody3D.new()
    body.name = n
    body.position = p
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = s
    mi.mesh = mesh
    mi.material_override = material
    body.add_child(mi)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = s
    cs.shape = shape
    body.add_child(cs)
    add_child(body)

func _visual_box(n: String, p: Vector3, s: Vector3, material: Material) -> void:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = s
    mi.mesh = mesh
    mi.material_override = material
    mi.position = p
    mi.name = n
    add_child(mi)

# CI trigger: run the Android export workflow after the Godot project update.
