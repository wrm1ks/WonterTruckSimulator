extends Node3D

const ROAD_LENGTH := 1400.0
const TREE_COUNT := 1050
const UI_FONT := 20

var truck: CharacterBody3D
var camera: Camera3D
var speed := 0.0
var fuel := 100.0
var money := 2500
var deliveries := 0
var hud: Label
var notice: Label
var speed_value: Label
var fuel_value: Label
var money_value: Label
var fuel_bar: ProgressBar
var route_value: Label
var delivery_value: Label
var delivery_area: Area3D
var rng := RandomNumberGenerator.new()
var snow: StandardMaterial3D
var asphalt: StandardMaterial3D
var pine: StandardMaterial3D
var pine_light: StandardMaterial3D
var red: StandardMaterial3D
var metal: StandardMaterial3D
var dark: StandardMaterial3D
var glass: StandardMaterial3D
var gold: StandardMaterial3D
var ui_layer: CanvasLayer
var phone_panel: Panel
var phone_button: Button
var active_order: int = -1
var camera_yaw := 0.0
var camera_pitch := -22.0
var camera_follow_initialized := false
var truck_steer_visual := 0.0
var steering_input_smooth := 0.0
var touch_control_buttons: Dictionary = {}
var active_touch_actions: Dictionary = {}
var touch_button_normal_styles: Dictionary = {}
var rolling_wheels: Array[Node3D] = []
var speed_gauge: Control

const ORDERS := [
    {"title": "Лесоматериалы", "destination": "СЕВЕРНЫЙ ПОСЁЛОК", "z": -210.0, "reward": 1250, "distance": "2,4 КМ"},
    {"title": "Запчасти для базы", "destination": "ЛЕСНАЯ БАЗА", "z": -735.0, "reward": 2450, "distance": "7,5 КМ"},
    {"title": "Продукты", "destination": "ЮЖНЫЙ ГОРОД", "z": -1120.0, "reward": 3100, "distance": "11,3 КМ"}
]

func _ready() -> void:
    Engine.max_fps = 0
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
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
    _make_hud()
    _make_phone()
    notice.text = "ТЫ НА ГЛАВНОЙ БАЗЕ  •  ОТКРОЙ ТЕЛЕФОН И ВОЗЬМИ ЗАКАЗ"

func _input(event: InputEvent) -> void:
    # Track each finger independently so steering and pedals can be held together.
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if touch.pressed:
            for action in touch_control_buttons:
                var control: Control = touch_control_buttons[action]
                if is_instance_valid(control) and control.get_global_rect().has_point(touch.position):
                    active_touch_actions[touch.index] = action
                    Input.action_press(action)
                    _set_touch_button_visual(action, true)
                    break
        elif active_touch_actions.has(touch.index):
            var action: String = active_touch_actions[touch.index]
            Input.action_release(action)
            active_touch_actions.erase(touch.index)
            var still_held := false
            for held_action in active_touch_actions.values():
                if held_action == action:
                    still_held = true
                    break
            if not still_held:
                _set_touch_button_visual(action, false)

func _unhandled_input(event: InputEvent) -> void:
    if camera == null:
        return
    var viewport_size := get_viewport().get_visible_rect().size
    if event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        if active_touch_actions.has(drag.index):
            return
        if _is_camera_drag_allowed(drag.position, viewport_size):
            camera_yaw = clampf(camera_yaw - drag.relative.x * 0.16, -105.0, 105.0)
            camera_pitch = clampf(camera_pitch - drag.relative.y * 0.10, -48.0, -8.0)
            camera.rotation_degrees = Vector3(camera_pitch, rad_to_deg(truck.rotation.y) + camera_yaw, 0)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        var motion := event as InputEventMouseMotion
        if _is_camera_drag_allowed(motion.position, viewport_size):
            camera_yaw = clampf(camera_yaw - motion.relative.x * 0.12, -105.0, 105.0)
            camera_pitch = clampf(camera_pitch - motion.relative.y * 0.08, -48.0, -8.0)
            camera.rotation_degrees = Vector3(camera_pitch, rad_to_deg(truck.rotation.y) + camera_yaw, 0)

func _is_camera_drag_allowed(point: Vector2, viewport_size: Vector2) -> bool:
    # Never rotate the camera when a finger is operating a driving control.
    for action in touch_control_buttons:
        var control: Control = touch_control_buttons[action]
        if is_instance_valid(control) and control.get_global_rect().has_point(point):
            return false
    var driving_zone := Rect2(Vector2(viewport_size.x - 365.0, viewport_size.y - 345.0), Vector2(365.0, 345.0))
    return not driving_zone.has_point(point)

func _physics_process(delta: float) -> void:
    if truck == null:
        return
    var accelerator := Input.get_action_strength("accelerate")
    var brake := Input.get_action_strength("brake")
    var steering := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
    # Brake first stops forward motion; once stopped it engages reverse.
    if accelerator > 0.0:
        if speed < 0.0:
            speed = move_toward(speed, 0.0, 15.0 * delta)
        elif fuel > 0.0:
            speed = move_toward(speed, 29.0, 10.5 * delta)
    elif brake > 0.0:
        if speed > 0.0:
            speed = move_toward(speed, 0.0, 22.0 * delta)
        elif fuel > 0.0:
            speed = move_toward(speed, -8.0, 5.5 * delta)
    else:
        speed = move_toward(speed, 0.0, 1.1 * delta)
    # Smooth steering input and progressive steering response at low/high speed.
    steering_input_smooth = move_toward(steering_input_smooth, steering, (4.2 if absf(steering) > 0.01 else 3.0) * delta)
    var steering_authority := clampf(absf(speed) / 3.5, 0.18, 1.0)
    var turn_rate := 0.48 * steering_authority
    var travel_direction := -1.0 if speed < -0.15 else 1.0
    truck.rotate_y(-steering_input_smooth * turn_rate * travel_direction * delta)
    truck_steer_visual = lerpf(truck_steer_visual, steering_input_smooth * steering_authority, 1.0 - exp(-5.0 * delta))
    truck.rotation.z = lerpf(truck.rotation.z, -truck_steer_visual * 0.055, delta * 2.8)
    truck.rotation.x = lerpf(truck.rotation.x, clampf(-speed * 0.0014, -0.035, 0.035), delta * 2.0)
    var forward := -truck.global_transform.basis.z
    truck.velocity.x = forward.x * speed
    truck.velocity.z = forward.z * speed
    truck.velocity.y -= 24.0 * delta
    truck.move_and_slide()
    _update_camera(delta)
    for wheel in rolling_wheels:
        if is_instance_valid(wheel):
            wheel.rotate_x(-speed * delta / 0.61)
    fuel = maxf(0.0, fuel - absf(speed) * delta * 0.0007)
    if speed_value:
        speed_value.text = "%03d" % int(absf(speed) * 3.2)
        if speed_gauge:
            speed_gauge.set("speed_kmh", float(absf(speed) * 3.2))
            speed_gauge.queue_redraw()
        fuel_value.text = "%d%%" % int(fuel)
        fuel_bar.value = fuel
        money_value.text = "%s ₽" % _format_money(money)
        delivery_value.text = "%02d" % deliveries

func _mat(color: Color, roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _make_materials() -> void:
    snow = _mat(Color(0.88, 0.94, 1.0), 0.98)
    asphalt = _mat(Color(0.105, 0.145, 0.19), 0.94)
    pine = _mat(Color(0.018, 0.105, 0.082), 0.94)
    pine_light = _mat(Color(0.055, 0.19, 0.15), 0.92)
    red = _mat(Color(0.68, 0.075, 0.045), 0.42, 0.18)
    metal = _mat(Color(0.58, 0.68, 0.76), 0.48, 0.35)
    dark = _mat(Color(0.035, 0.055, 0.07), 0.62, 0.15)
    glass = _mat(Color(0.055, 0.16, 0.22, 0.32), 0.18, 0.25)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    gold = _mat(Color(1.0, 0.66, 0.22), 0.35, 0.1)

func _make_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.12, 0.25, 0.43)
    sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.91)
    sky_mat.ground_bottom_color = Color(0.24, 0.31, 0.38)
    sky_mat.ground_horizon_color = Color(0.74, 0.82, 0.89)
    sky_mat.sun_angle_max = 18.0
    env.sky.sky_material = sky_mat
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.78, 0.83, 0.94)
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.glow_enabled = true
    env.glow_intensity = 0.42
    env.glow_strength = 0.72
    env.glow_bloom = 0.08
    env.ssao_enabled = true
    env.ssao_radius = 2.0
    env.ssao_intensity = 1.35
    env.adjustment_enabled = true
    env.adjustment_contrast = 1.08
    env.adjustment_saturation = 0.92
    env.fog_enabled = true
    env.fog_light_color = Color(0.69, 0.78, 0.9)
    env.fog_density = 0.00105
    env.fog_sky_affect = 0.82
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-24, -32, 0)
    sun.light_color = Color(1.0, 0.82, 0.66)
    sun.light_energy = 1.55
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
    sun.directional_shadow_max_distance = 180.0
    sun.shadow_bias = 0.035
    add_child(sun)

func _make_road() -> void:
    _box("SnowField", Vector3(0, -0.75, -ROAD_LENGTH * 0.5), Vector3(270, 1.2, ROAD_LENGTH + 300), snow)
    var snow_surface := ShaderMaterial.new()
    snow_surface.shader = load("res://Shaders/winter_snow.gdshader")
    get_node("SnowField/MeshInstance3D").material_override = snow_surface
    _box("WinterRoad", Vector3(0, -0.08, -ROAD_LENGTH * 0.5), Vector3(13.5, 0.22, ROAD_LENGTH + 80), asphalt)
    var asphalt_surface := ShaderMaterial.new()
    asphalt_surface.shader = load("res://Shaders/winter_asphalt.gdshader")
    get_node("WinterRoad/MeshInstance3D").material_override = asphalt_surface
    _box("SnowShoulderL", Vector3(-8.2, -0.01, -ROAD_LENGTH * 0.5), Vector3(3.2, 0.42, ROAD_LENGTH + 80), snow)
    _box("SnowShoulderR", Vector3(8.2, -0.01, -ROAD_LENGTH * 0.5), Vector3(3.2, 0.42, ROAD_LENGTH + 80), snow)
    var line_mat := _mat(Color(0.75, 0.82, 0.88), 0.75)
    for z in range(0, int(ROAD_LENGTH), 28):
        _visual_box("RoadDash", Vector3(0, 0.045, -float(z)), Vector3(0.13, 0.025, 7), line_mat)
    for side in [-1.0, 1.0]:
        for z in range(0, int(ROAD_LENGTH), 90):
            _visual_box("RoadReflector", Vector3(side * 6.25, 0.34, -float(z)), Vector3(0.16, 0.55, 0.16), gold)

func _make_forest() -> void:
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.12
    trunk_mesh.bottom_radius = 0.28
    trunk_mesh.height = 3.6
    var crown_mesh := CylinderMesh.new()
    crown_mesh.top_radius = 0.0
    crown_mesh.bottom_radius = 1.75
    crown_mesh.height = 4.2
    var crown_mesh_small := CylinderMesh.new()
    crown_mesh_small.top_radius = 0.0
    crown_mesh_small.bottom_radius = 1.28
    crown_mesh_small.height = 3.5
    var trunks := _new_multimesh(trunk_mesh, TREE_COUNT)
    var crowns_low := _new_multimesh(crown_mesh, TREE_COUNT)
    var crowns_high := _new_multimesh(crown_mesh_small, TREE_COUNT)
    var snow_cap_mesh := CylinderMesh.new()
    snow_cap_mesh.top_radius = 0.0
    snow_cap_mesh.bottom_radius = 1.5
    snow_cap_mesh.height = 1.25
    var snow_caps := _new_multimesh(snow_cap_mesh, TREE_COUNT)
    var snow_cap_material := _mat(Color(0.91, 0.96, 1.0), 0.98)
    for i in range(TREE_COUNT):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * rng.randf_range(15.0, 122.0)
        var z := -rng.randf_range(8.0, ROAD_LENGTH)
        var s := rng.randf_range(0.72, 1.55)
        var p := Vector3(x, 0.6, z)
        var b := Basis().scaled(Vector3(s, s, s))
        trunks.set_instance_transform(i, Transform3D(b, p + Vector3(0, 1.8 * s, 0)))
        crowns_low.set_instance_transform(i, Transform3D(b, p + Vector3(0, 4.15 * s, 0)))
        crowns_high.set_instance_transform(i, Transform3D(b, p + Vector3(0, 5.65 * s, 0)))
        var snow_basis := Basis().scaled(Vector3(s, s, s))
        snow_caps.set_instance_transform(i, Transform3D(snow_basis, p + Vector3(0, 4.75 * s, 0)))
    _add_multimesh(trunks, dark, "ForestTrunks")
    _add_multimesh(crowns_low, pine, "ForestPinesLower")
    _add_multimesh(crowns_high, pine_light, "ForestPinesUpper")
    _add_multimesh(snow_caps, snow_cap_material, "ForestSnowCaps")

func _new_multimesh(mesh: Mesh, count: int) -> MultiMesh:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = mesh
    mm.instance_count = count
    return mm

func _add_multimesh(mm: MultiMesh, material: Material, node_name: String) -> void:
    var instance := MultiMeshInstance3D.new()
    instance.name = node_name
    instance.multimesh = mm
    instance.material_override = material
    add_child(instance)

func _make_settlements() -> void:
    _base(Vector3(25, 0, 8), "MAIN_BASE")
    _town(Vector3(-38, 0, -470), "NORTH")
    _base(Vector3(28, 0, -490), "BASE_2")
    _town(Vector3(40, 0, -1010), "FOREST")
    _base(Vector3(-30, 0, -1040), "BASE_3")

func _base(p: Vector3, label: String) -> void:
    _box(label + "_Yard", p + Vector3(0, -0.12, 0), Vector3(58, 0.25, 42), _mat(Color(0.67, 0.75, 0.81)))
    _box(label + "_Warehouse", p + Vector3(17, 4, -12), Vector3(22, 8, 15), _mat(Color(0.24, 0.32, 0.4)))
    _box(label + "_Roof", p + Vector3(17, 8.4, -12), Vector3(23, 0.8, 16), snow)
    _box(label + "_Office", p + Vector3(-15, 2.5, -12), Vector3(12, 5, 10), metal)
    _visual_box(label + "_Sign", p + Vector3(17, 6.5, -4.25), Vector3(8, 1.0, 0.16), red)
    var roof_dark := _mat(Color(0.13, 0.19, 0.25), 0.78)
    var trim := _mat(Color(0.78, 0.84, 0.89), 0.62, 0.12)
    var warm_glass := _mat(Color(0.9, 0.62, 0.28), 0.32, 0.05)
    _visual_box(label + "_WarehouseRoofLeft", p + Vector3(11.5, 8.85, -12), Vector3(12.5, 0.22, 16.8), roof_dark)
    var roof_l := get_child(get_child_count() - 1) as MeshInstance3D
    roof_l.rotation.z = deg_to_rad(-12.0)
    _visual_box(label + "_WarehouseRoofRight", p + Vector3(22.5, 8.85, -12), Vector3(12.5, 0.22, 16.8), roof_dark)
    var roof_r := get_child(get_child_count() - 1) as MeshInstance3D
    roof_r.rotation.z = deg_to_rad(12.0)
    for x in [-22.0, -15.0, -8.0]:
        _visual_box(label + "_OfficeWindowFrame", p + Vector3(x, 2.8, -6.88), Vector3(2.6, 2.0, 0.16), trim)
        _visual_box(label + "_OfficeWindow", p + Vector3(x, 2.8, -6.98), Vector3(2.25, 1.65, 0.08), warm_glass)
    _visual_box(label + "_OfficeDoor", p + Vector3(-15, 1.3, -6.92), Vector3(1.7, 2.6, 0.12), dark)
    _visual_box(label + "_LoadingDoor", p + Vector3(17, 3.2, -4.31), Vector3(5.2, 5.7, 0.12), trim)
    for x in [-8.0, 0.0, 8.0]:
        _visual_box(label + "_YardLightPole", p + Vector3(x, 4.5, 12.0), Vector3(0.16, 9.0, 0.16), dark)
        _visual_box(label + "_YardLamp", p + Vector3(x, 9.0, 12.0), Vector3(1.1, 0.22, 0.7), gold)

func _town(p: Vector3, town_name: String) -> void:
    for i in range(8):
        var x := float(i % 4) * 15.0 - 24.0
        var z := float(i / 4) * -20.0
        var h := rng.randf_range(5.0, 9.0)
        var wall := _mat(Color(0.34 + rng.randf() * 0.16, 0.4 + rng.randf() * 0.15, 0.47 + rng.randf() * 0.15))
        _box(town_name + "_House", p + Vector3(x, h * 0.5, z), Vector3(10, h, 11), wall)
        _box(town_name + "_Roof", p + Vector3(x, h + 0.25, z), Vector3(11, 0.5, 12), snow)
        _visual_box(town_name + "_WindowFrame", p + Vector3(x - 2.5, 2.6, z + 5.62), Vector3(2.8, 1.9, 0.12), dark)
        _visual_box(town_name + "_Window", p + Vector3(x - 2.5, 2.6, z + 5.7), Vector3(2.5, 1.6, 0.08), glass)
        _visual_box(town_name + "_Door", p + Vector3(x + 2.4, 1.2, z + 5.63), Vector3(1.45, 2.4, 0.12), dark)
        _visual_box(town_name + "_Chimney", p + Vector3(x + 3.3, h + 1.1, z - 2.7), Vector3(0.8, 2.2, 0.8), metal)
        var roof_slope := MeshInstance3D.new()
        var roof_mesh := BoxMesh.new()
        roof_mesh.size = Vector3(5.8, 0.38, 12.4)
        roof_slope.mesh = roof_mesh
        roof_slope.material_override = snow
        roof_slope.position = p + Vector3(x - 2.6, h + 0.65, z)
        roof_slope.rotation.z = deg_to_rad(-22.0)
        add_child(roof_slope)

func _make_truck() -> void:
    truck = CharacterBody3D.new()
    truck.name = "PlayerTruck_KAMAZ_5320"
    truck.position = Vector3(12.0, 1.0, 15.0)
    add_child(truck)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.85, 3.15, 6.25)
    collision.shape = shape
    collision.position = Vector3(0, 0.25, -0.05)
    truck.add_child(collision)

    # Ladder chassis, cross-members and drivetrain.
    _truck_box("MainChassis", Vector3(0, -0.42, 0.05), Vector3(1.12, 0.42, 6.0), dark)
    for z in [-2.25, -0.85, 0.75, 2.15]:
        _truck_box("ChassisCrossmember", Vector3(0, -0.43, z), Vector3(2.35, 0.16, 0.18), metal)
    _truck_box("FrontAxle", Vector3(0, -0.72, -2.0), Vector3(2.55, 0.18, 0.22), metal)
    _truck_box("RearAxle", Vector3(0, -0.72, 1.65), Vector3(2.65, 0.2, 0.24), metal)
    _truck_box("DriveShaft", Vector3(0, -0.48, 0.15), Vector3(0.16, 0.16, 2.2), metal)

    # Engine bay and classic 5320 cab silhouette.
    _truck_box("EngineHood", Vector3(0, 0.12, -2.72), Vector3(2.38, 0.5, 0.72), red)
    _truck_box("CabLower", Vector3(0, 0.43, -1.78), Vector3(2.52, 1.02, 2.1), red)
    _truck_box("CabRoof", Vector3(0, 2.12, -1.78), Vector3(2.58, 0.2, 2.18), red)
    _truck_box("CabRearWall", Vector3(0, 1.34, -0.68), Vector3(2.48, 1.48, 0.12), red)
    _truck_box("WindshieldGlass", Vector3(0, 1.48, -2.845), Vector3(2.18, 1.02, 0.035), glass)
    _truck_box("WindshieldRubberTop", Vector3(0, 2.02, -2.87), Vector3(2.26, 0.07, 0.06), dark)
    _truck_box("WindshieldRubberBottom", Vector3(0, 0.94, -2.87), Vector3(2.26, 0.07, 0.06), dark)
    _truck_box("DoorLeft", Vector3(-1.265, 0.94, -1.75), Vector3(0.07, 1.05, 1.78), red)
    _truck_box("DoorRight", Vector3(1.265, 0.94, -1.75), Vector3(0.07, 1.05, 1.78), red)
    _truck_box("SideGlassLeft", Vector3(-1.305, 1.62, -1.76), Vector3(0.025, 0.76, 1.48), glass)
    _truck_box("SideGlassRight", Vector3(1.305, 1.62, -1.76), Vector3(0.025, 0.76, 1.48), glass)
    _truck_box("VentWindowLeft", Vector3(-1.31, 1.62, -2.55), Vector3(0.03, 0.72, 0.32), glass)
    _truck_box("VentWindowRight", Vector3(1.31, 1.62, -2.55), Vector3(0.03, 0.72, 0.32), glass)

    # Front fascia, grille, lamps and bumper.
    _truck_box("FrontPanel", Vector3(0, 0.42, -3.13), Vector3(2.48, 0.8, 0.12), red)
    _truck_box("FrontPanelLowerTrim", Vector3(0, 0.02, -3.18), Vector3(2.25, 0.09, 0.08), metal)
    _truck_box("KamAZBadgeBase", Vector3(0, 0.91, -3.18), Vector3(0.42, 0.18, 0.06), metal)
    _truck_box("CabRoofSunVisor", Vector3(0, 2.2, -2.91), Vector3(2.5, 0.1, 0.22), dark)
    _truck_box("GrilleInset", Vector3(0, 0.45, -3.205), Vector3(1.05, 0.54, 0.035), dark)
    for y in [0.23, 0.36, 0.49, 0.62, 0.75]:
        _truck_box("GrilleSlat", Vector3(0, y, -3.23), Vector3(0.96, 0.035, 0.035), metal)
    _truck_box("FrontBumper", Vector3(0, -0.12, -3.34), Vector3(2.86, 0.32, 0.28), metal)
    _truck_box("BumperStep", Vector3(0, 0.07, -3.38), Vector3(1.35, 0.07, 0.22), dark)
    for side in [-1.0, 1.0]:
        _truck_box("HeadlampHousing", Vector3(side * 0.91, 0.42, -3.22), Vector3(0.52, 0.42, 0.1), dark)
        _truck_box("HeadlampLens", Vector3(side * 0.91, 0.43, -3.28), Vector3(0.4, 0.29, 0.035), gold)
        _truck_cylinder("RoundFogLamp", Vector3(side * 1.12, -0.08, -3.39), 0.12, 0.05, gold, 90.0)
        _truck_box("WheelSplashGuard", Vector3(side * 1.31, -0.04, -2.02), Vector3(0.12, 0.13, 1.45), dark)
        _truck_box("Indicator", Vector3(side * 1.18, 0.34, -3.25), Vector3(0.13, 0.16, 0.04), gold)
        _truck_box("WheelArchLeft" if side < 0 else "WheelArchRight", Vector3(side * 1.24, 0.02, -2.0), Vector3(0.16, 0.48, 1.55), dark)
        _truck_box("DoorHandle", Vector3(side * 1.35, 1.08, -1.35), Vector3(0.05, 0.08, 0.25), metal)
        _truck_box("MirrorArm", Vector3(side * 1.48, 1.42, -2.52), Vector3(0.1, 0.1, 0.78), dark)
        _truck_box("MirrorHousing", Vector3(side * 1.55, 1.55, -2.91), Vector3(0.18, 0.42, 0.34), dark)
        _truck_box("MirrorGlass", Vector3(side * 1.65, 1.55, -2.91), Vector3(0.025, 0.32, 0.24), metal)
        _truck_box("StepBracket", Vector3(side * 1.27, -0.37, -1.2), Vector3(0.14, 0.12, 0.55), dark)
        _truck_box("CabStep", Vector3(side * 1.35, -0.48, -1.2), Vector3(0.48, 0.12, 0.72), metal)
        _truck_box("FuelTank", Vector3(side * 1.17, -0.12, 0.55), Vector3(0.38, 0.56, 1.0), metal)
        _truck_cylinder("FuelTankCap", Vector3(side * 1.18, 0.19, 0.55), 0.11, 0.04, gold)

    # Flatbed deck, headboard and realistic wooden side rails.
    _truck_box("CargoDeck", Vector3(0, 0.18, 1.65), Vector3(2.5, 0.16, 2.55), metal)
    _truck_box("CargoHeadboard", Vector3(0, 0.85, 0.25), Vector3(2.42, 1.18, 0.12), dark)
    for side in [-1.0, 1.0]:
        _truck_box("BedSideRail", Vector3(side * 1.19, 0.62, 1.72), Vector3(0.09, 0.75, 2.55), red)
        for z in [0.65, 1.45, 2.25]:
            _truck_box("BedStake", Vector3(side * 1.18, 0.9, z), Vector3(0.12, 1.1, 0.12), metal)
    for z in [-2.0, 0.8, 2.05]:
        for side in [-1.0, 1.0]:
            var tyre := _truck_cylinder("Tyre", Vector3(side * 1.37, -0.62, z), 0.61, 0.38, dark, 90.0)
            rolling_wheels.append(tyre)
            _truck_cylinder("SteelWheelRim", Vector3(side * 1.58, -0.62, z), 0.31, 0.04, metal, 90.0)
            var wheel_arch := MeshInstance3D.new()
            var arch_mesh := TorusMesh.new()
            arch_mesh.inner_radius = 0.68
            arch_mesh.outer_radius = 0.76
            arch_mesh.rings = 20
            arch_mesh.ring_segments = 12
            wheel_arch.mesh = arch_mesh
            wheel_arch.material_override = dark
            wheel_arch.position = Vector3(side * 1.28, -0.62, z)
            wheel_arch.rotation_degrees.y = 90.0
            truck.add_child(wheel_arch)
            _truck_cylinder("HubCap", Vector3(side * 1.61, -0.62, z), 0.13, 0.05, gold, 90.0)
            for lug in range(8):
                var angle := TAU * float(lug) / 8.0
                _truck_sphere("WheelNut", Vector3(side * 1.64, -0.62 + sin(angle) * 0.22, z + cos(angle) * 0.22), Vector3(0.045, 0.045, 0.045), metal)

    # Exhaust stack, air intake, mudguards, rear lights and tow gear.
    _truck_cylinder("ExhaustPipe", Vector3(1.1, 1.02, 0.35), 0.09, 1.55, dark)
    _truck_cylinder("ExhaustTop", Vector3(1.1, 1.82, 0.35), 0.14, 0.12, metal)
    _truck_cylinder("AirIntake", Vector3(-1.05, 1.28, 0.05), 0.12, 1.25, dark)
    _truck_box("RearBumper", Vector3(0, -0.12, 3.05), Vector3(2.7, 0.22, 0.22), metal)
    _truck_box("RearTowHook", Vector3(0, -0.36, 3.16), Vector3(0.34, 0.28, 0.25), dark)
    for side in [-1.0, 1.0]:
        _truck_box("RearLamp", Vector3(side * 1.08, 0.12, 3.02), Vector3(0.22, 0.42, 0.08), red)
        _truck_box("Mudflap", Vector3(side * 1.36, -0.55, 2.3), Vector3(0.08, 0.75, 0.55), dark)

    # Cab interior: seats, dashboard, wheel, gear lever and door trim.
    var cabin_dark := _mat(Color(0.075, 0.095, 0.105), 0.92)
    var upholstery := _mat(Color(0.19, 0.22, 0.23), 0.96)
    var dashboard_mat := _mat(Color(0.09, 0.12, 0.13), 0.82)
    _truck_box("Dashboard", Vector3(0, 0.92, -2.48), Vector3(2.18, 0.34, 0.55), dashboard_mat)
    _truck_box("InstrumentCluster", Vector3(0, 1.16, -2.48), Vector3(0.82, 0.2, 0.12), dark)
    for gauge_x in [-0.27, 0.0, 0.27]:
        _truck_cylinder("GaugeDial", Vector3(gauge_x, 1.17, -2.405), 0.085, 0.025, metal, 90.0)
    _truck_box("DashboardGlovebox", Vector3(0.7, 0.89, -2.46), Vector3(0.62, 0.2, 0.06), cabin_dark)
    for side in [-1.0, 1.0]:
        _truck_box("SeatBase", Vector3(side * 0.58, 0.65, -1.35), Vector3(0.72, 0.18, 0.78), dark)
        _truck_box("SeatCushion", Vector3(side * 0.58, 0.79, -1.42), Vector3(0.68, 0.18, 0.68), upholstery)
        _truck_box("SeatBack", Vector3(side * 0.58, 1.18, -1.08), Vector3(0.68, 0.78, 0.2), upholstery)
        _truck_box("SeatHeadrest", Vector3(side * 0.58, 1.66, -1.08), Vector3(0.42, 0.22, 0.18), dark)
        _truck_box("DoorArmrest", Vector3(side * 1.22, 0.82, -1.55), Vector3(0.12, 0.12, 0.78), cabin_dark)
        _truck_box("DoorPocket", Vector3(side * 1.22, 0.48, -1.6), Vector3(0.1, 0.22, 0.6), dark)
    _truck_cylinder("SteeringColumn", Vector3(-0.58, 1.02, -2.05), 0.07, 0.48, metal, 90.0)
    var steering := MeshInstance3D.new()
    var steering_mesh := TorusMesh.new()
    steering_mesh.inner_radius = 0.27
    steering_mesh.outer_radius = 0.32
    steering_mesh.rings = 16
    steering_mesh.ring_segments = 12
    steering.mesh = steering_mesh
    steering.material_override = dark
    steering.position = Vector3(-0.58, 1.27, -2.13)
    steering.rotation_degrees.x = 68
    truck.add_child(steering)
    _truck_box("SteeringSpoke", Vector3(-0.58, 1.27, -2.13), Vector3(0.06, 0.38, 0.06), metal)
    _truck_cylinder("GearLever", Vector3(0.08, 0.84, -1.82), 0.035, 0.48, metal)
    _truck_sphere("GearKnob", Vector3(0.08, 1.1, -1.82), Vector3(0.12, 0.12, 0.12), dark)
    _truck_box("FloorMat", Vector3(0, 0.35, -1.9), Vector3(1.8, 0.08, 1.1), cabin_dark)
    _truck_box("SunVisor", Vector3(0, 2.0, -2.68), Vector3(1.9, 0.08, 0.16), dark)
    _truck_box("WiperLeft", Vector3(-0.52, 0.99, -2.91), Vector3(0.78, 0.035, 0.035), dark)
    _truck_box("WiperRight", Vector3(0.52, 0.99, -2.91), Vector3(0.78, 0.035, 0.035), dark)

    # Additional cab detailing: roof marker lamps, door seams, handles and steps.
    for marker_x in [-0.92, -0.46, 0.0, 0.46, 0.92]:
        _truck_box("RoofMarkerHousing", Vector3(marker_x, 2.23, -2.78), Vector3(0.20, 0.10, 0.10), dark)
        _truck_box("RoofMarkerLens", Vector3(marker_x, 2.24, -2.84), Vector3(0.12, 0.055, 0.035), gold)
    for side in [-1.0, 1.0]:
        _truck_box("DoorSeamFront", Vector3(side * 1.31, 0.92, -2.36), Vector3(0.035, 1.12, 0.035), dark)
        _truck_box("DoorSeamRear", Vector3(side * 1.31, 0.92, -0.92), Vector3(0.035, 1.12, 0.035), dark)
        _truck_box("SideMarker", Vector3(side * 1.34, 0.18, -0.65), Vector3(0.045, 0.12, 0.22), gold)
        _truck_box("StepGrip", Vector3(side * 1.36, -0.405, -1.2), Vector3(0.40, 0.025, 0.52), dark)
    _truck_box("FrontGrilleBadge", Vector3(0.0, 0.91, -3.225), Vector3(0.28, 0.11, 0.035), gold)
    _truck_box("FrontTowPlate", Vector3(0.0, -0.12, -3.50), Vector3(0.62, 0.16, 0.035), dark)
    _truck_box("RearLicensePlate", Vector3(0.0, 0.18, 3.145), Vector3(0.58, 0.22, 0.04), metal)

    camera = Camera3D.new()
    camera.name = "FollowCamera"
    camera.top_level = true
    camera.position = truck.global_position + Vector3(0, 5.4, 10.2)
    camera.rotation_degrees = Vector3(camera_pitch, rad_to_deg(truck.rotation.y), 0)
    camera.fov = 66.0
    camera.current = true
    camera.far = 600.0
    truck.add_child(camera)
    camera_follow_initialized = true

func _update_camera(delta: float) -> void:
    if camera == null or truck == null:
        return
    var yaw_world := truck.rotation.y + deg_to_rad(camera_yaw)
    var follow_offset := Vector3(0.0, 5.4, 10.2).rotated(Vector3.UP, yaw_world)
    var target_position := truck.global_position + follow_offset
    if not camera_follow_initialized:
        camera.global_position = target_position
        camera_follow_initialized = true
    else:
        camera.global_position = camera.global_position.lerp(target_position, 1.0 - exp(-5.5 * delta))
    camera.rotation_degrees = Vector3(camera_pitch, rad_to_deg(yaw_world), 0.0)

func _truck_cylinder(n: String, p: Vector3, radius: float, height: float, material: Material, rotation_z: float = 0.0) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 20
    node.mesh = mesh
    node.material_override = material
    node.position = p
    node.rotation_degrees.z = rotation_z
    node.name = n
    truck.add_child(node)
    return node

func _truck_sphere(n: String, p: Vector3, scale_value: Vector3, material: Material) -> void:
    var node := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    node.mesh = mesh
    node.scale = scale_value
    node.material_override = material
    node.position = p
    node.name = n
    truck.add_child(node)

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
    pass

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
    _visual_box("DeliveryMarker", Vector3(0, 0.12, z), Vector3(15, 0.15, 0.5), gold)

func _on_delivery(body: Node3D) -> void:
    if body != truck:
        return
    if active_order < 0:
        return
    var order: Dictionary = ORDERS[active_order]
    deliveries += 1
    var reward := int(order["reward"])
    money += reward
    delivery_area.queue_free()
    delivery_area = null
    active_order = -1
    notice.text = "ЗАКАЗ ВЫПОЛНЕН  •  +%s ₽" % _format_money(reward)
    route_value.text = "ЗАКАЗ ЗАВЕРШЁН  •  ВОЗВРАЩАЙСЯ НА БАЗУ"
    if phone_button:
        phone_button.text = "ТЕЛЕФОН  •  НОВЫЕ ЗАКАЗЫ"

func _make_phone() -> void:
    phone_button = Button.new()
    phone_button.text = "ТЕЛЕФОН  •  ЗАКАЗЫ"
    phone_button.position = Vector2(24, 178)
    phone_button.size = Vector2(190, 48)
    phone_button.add_theme_font_size_override("font_size", 14)
    phone_button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
    phone_button.add_theme_stylebox_override("normal", _panel_style(Color(0.035, 0.12, 0.19, 0.9), 14))
    phone_button.add_theme_stylebox_override("hover", _panel_style(Color(0.08, 0.24, 0.34, 0.96), 14))
    phone_button.add_theme_stylebox_override("pressed", _panel_style(Color(0.08, 0.42, 0.58, 0.98), 14))
    phone_button.focus_mode = Control.FOCUS_NONE
    phone_button.pressed.connect(_toggle_phone)
    ui_layer.add_child(phone_button)

    phone_panel = _ui_panel(Vector2.ZERO, Vector2(460, 390), Color(0.018, 0.045, 0.075, 0.97), 24)
    phone_panel.anchor_left = 0.5
    phone_panel.anchor_right = 0.5
    phone_panel.anchor_top = 0.5
    phone_panel.anchor_bottom = 0.5
    phone_panel.offset_left = -230
    phone_panel.offset_right = 230
    phone_panel.offset_top = -195
    phone_panel.offset_bottom = 195
    phone_panel.visible = false
    _ui_label(phone_panel, "NORTHLINE  /  МОБИЛЬНЫЙ ДИСПЕТЧЕР", Vector2(22, 16), Vector2(410, 30), 18, Color(0.94, 0.98, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
    _ui_label(phone_panel, "Выбери заказ. Оплата поступит после доставки.", Vector2(22, 50), Vector2(410, 24), 12, Color(0.58, 0.76, 0.88), HORIZONTAL_ALIGNMENT_LEFT)
    var close_button := Button.new()
    close_button.text = "✕"
    close_button.position = Vector2(406, 12)
    close_button.size = Vector2(38, 38)
    close_button.add_theme_font_size_override("font_size", 20)
    close_button.add_theme_stylebox_override("normal", _panel_style(Color(0.25, 0.09, 0.1, 0.9), 12))
    close_button.pressed.connect(_toggle_phone)
    phone_panel.add_child(close_button)
    for i in range(ORDERS.size()):
        var order: Dictionary = ORDERS[i]
        var y := 92.0 + float(i) * 88.0
        var order_button := Button.new()
        order_button.position = Vector2(20, y)
        order_button.size = Vector2(420, 76)
        order_button.text = "%s     •     %s\n%s     /     НАГРАДА: %s ₽" % [str(order["title"]), str(order["distance"]), str(order["destination"]), _format_money(int(order["reward"]))]
        order_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        order_button.add_theme_font_size_override("font_size", 14)
        order_button.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
        order_button.add_theme_stylebox_override("normal", _panel_style(Color(0.055, 0.12, 0.17, 0.96), 14))
        order_button.add_theme_stylebox_override("hover", _panel_style(Color(0.07, 0.23, 0.31, 0.98), 14))
        order_button.add_theme_stylebox_override("pressed", _panel_style(Color(0.08, 0.42, 0.58, 0.98), 14))
        order_button.pressed.connect(_accept_order.bind(i))
        phone_panel.add_child(order_button)

func _toggle_phone() -> void:
    if phone_panel == null:
        return
    if not phone_panel.visible:
        phone_panel.visible = true
        phone_panel.pivot_offset = phone_panel.size * 0.5
        phone_panel.scale = Vector2(0.94, 0.94)
        phone_panel.modulate.a = 0.0
        var opening := create_tween().set_parallel(true)
        opening.tween_property(phone_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        opening.tween_property(phone_panel, "modulate:a", 1.0, 0.18)
    else:
        var closing := create_tween().set_parallel(true)
        closing.tween_property(phone_panel, "scale", Vector2(0.96, 0.96), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        closing.tween_property(phone_panel, "modulate:a", 0.0, 0.15)
        closing.chain().tween_callback(func(): phone_panel.visible = false)

func _accept_order(index: int) -> void:
    if index < 0 or index >= ORDERS.size():
        return
    if delivery_area and is_instance_valid(delivery_area):
        delivery_area.queue_free()
    active_order = index
    var order: Dictionary = ORDERS[index]
    route_value.text = "МАРШРУТ  •  " + str(order["destination"])
    notice.text = "ЗАКАЗ ПРИНЯТ  •  " + str(order["title"])
    _spawn_delivery(float(order["z"]))
    _toggle_phone()
    phone_button.text = "ТЕЛЕФОН  •  ЗАКАЗ В РАБОТЕ"

func _make_hud() -> void:
    ui_layer = CanvasLayer.new()
    ui_layer.layer = 5
    add_child(ui_layer)

    var brand := _ui_panel(Vector2(24, 20), Vector2(245, 76), Color(0.025, 0.065, 0.105, 0.88), 18)
    _ui_label(brand, "NORTHLINE", Vector2(16, 8), Vector2(210, 30), 23, Color(0.96, 0.98, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
    _ui_label(brand, "WINTER TRUCKING  /  РЕЙС 01", Vector2(17, 40), Vector2(210, 20), 11, Color(0.55, 0.76, 0.9), HORIZONTAL_ALIGNMENT_LEFT)

    var route := _ui_panel(Vector2(0, 20), Vector2(360, 76), Color(0.025, 0.065, 0.105, 0.84), 18)
    route.anchor_left = 0.5
    route.anchor_right = 0.5
    route.offset_left = -180
    route.offset_right = 180
    route_value = _ui_label(route, "МАРШРУТ  •  ДОСТАВКА ГРУЗА", Vector2(16, 9), Vector2(328, 22), 14, Color(0.9, 0.96, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
    _ui_label(route, "ГЛАВНАЯ БАЗА     →     СЕВЕРНЫЙ ПОСЁЛОК", Vector2(12, 36), Vector2(336, 18), 11, Color(0.58, 0.76, 0.88), HORIZONTAL_ALIGNMENT_CENTER)

    var economy := _ui_panel(Vector2(-244, 20), Vector2(220, 76), Color(0.025, 0.065, 0.105, 0.88), 18)
    economy.anchor_left = 1.0
    economy.anchor_right = 1.0
    money_value = _ui_label(economy, "2 500 ₽", Vector2(12, 8), Vector2(196, 32), 23, Color(0.98, 0.82, 0.48), HORIZONTAL_ALIGNMENT_CENTER)
    _ui_label(economy, "БАЛАНС", Vector2(12, 42), Vector2(196, 17), 11, Color(0.58, 0.76, 0.88), HORIZONTAL_ALIGNMENT_CENTER)

    var delivery_card := _ui_panel(Vector2(24, 110), Vector2(120, 56), Color(0.025, 0.065, 0.105, 0.72), 14)
    _ui_label(delivery_card, "ДОСТАВКИ", Vector2(8, 5), Vector2(104, 17), 10, Color(0.58, 0.76, 0.88), HORIZONTAL_ALIGNMENT_CENTER)
    delivery_value = _ui_label(delivery_card, "00", Vector2(8, 22), Vector2(104, 28), 21, Color(0.96, 0.98, 1.0), HORIZONTAL_ALIGNMENT_CENTER)

    var dashboard := _ui_panel(Vector2(0, -142), Vector2(370, 122), Color(0.018, 0.045, 0.075, 0.94), 28)
    dashboard.anchor_left = 0.5
    dashboard.anchor_right = 0.5
    dashboard.anchor_top = 1.0
    dashboard.anchor_bottom = 1.0
    dashboard.offset_left = -185
    dashboard.offset_right = 185
    speed_gauge = Control.new()
    speed_gauge.position = Vector2(8, 5)
    speed_gauge.size = Vector2(112, 112)
    speed_gauge.set_script(load("res://Scripts/speed_gauge.gd"))
    dashboard.add_child(speed_gauge)
    speed_value = _ui_label(dashboard, "000", Vector2(16, 38), Vector2(96, 38), 30, Color(0.98, 0.99, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
    _ui_label(dashboard, "KM/H", Vector2(16, 72), Vector2(96, 18), 10, Color(0.55, 0.82, 0.96), HORIZONTAL_ALIGNMENT_CENTER)
    _ui_label(dashboard, "FUEL  /  ТОПЛИВО", Vector2(145, 24), Vector2(205, 18), 11, Color(0.65, 0.79, 0.88), HORIZONTAL_ALIGNMENT_LEFT)
    fuel_value = _ui_label(dashboard, "100%", Vector2(145, 45), Vector2(205, 28), 23, Color(0.65, 0.95, 0.82), HORIZONTAL_ALIGNMENT_LEFT)
    fuel_bar = ProgressBar.new()
    fuel_bar.position = Vector2(145, 82)
    fuel_bar.size = Vector2(205, 12)
    fuel_bar.min_value = 0
    fuel_bar.max_value = 100
    fuel_bar.value = fuel
    fuel_bar.show_percentage = false
    var bar_bg := StyleBoxFlat.new()
    bar_bg.bg_color = Color(0.13, 0.2, 0.25, 1)
    bar_bg.corner_radius_top_left = 5
    bar_bg.corner_radius_top_right = 5
    bar_bg.corner_radius_bottom_left = 5
    bar_bg.corner_radius_bottom_right = 5
    fuel_bar.add_theme_stylebox_override("background", bar_bg)
    var bar_fill := StyleBoxFlat.new()
    bar_fill.bg_color = Color(0.25, 0.78, 0.58)
    bar_fill.corner_radius_top_left = 5
    bar_fill.corner_radius_top_right = 5
    bar_fill.corner_radius_bottom_left = 5
    bar_fill.corner_radius_bottom_right = 5
    fuel_bar.add_theme_stylebox_override("fill", bar_fill)
    dashboard.add_child(fuel_bar)

    notice = Label.new()
    notice.anchor_left = 0.5
    notice.anchor_right = 0.5
    notice.offset_left = -300
    notice.offset_right = 300
    notice.offset_top = 128
    notice.offset_bottom = 158
    notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice.add_theme_font_size_override("font_size", 15)
    notice.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
    ui_layer.add_child(notice)

    _touch_button("‹", Vector2(34, -142), "steer_left", true, Vector2(96, 96))
    _touch_button("›", Vector2(146, -142), "steer_right", true, Vector2(96, 96))
    _touch_button("ГАЗ\n▲", Vector2(-178, -158), "accelerate", false, Vector2(142, 126))
    _touch_button("ТОРМОЗ / НАЗАД\n▼", Vector2(-178, -300), "brake", false, Vector2(142, 122))

func _ui_panel(position: Vector2, size: Vector2, color: Color, radius: int) -> Panel:
    var panel := Panel.new()
    panel.position = position
    panel.size = size
    panel.add_theme_stylebox_override("panel", _panel_style(color, radius))
    ui_layer.add_child(panel)
    return panel

func _ui_label(parent: Control, caption: String, position: Vector2, size: Vector2, font_size: int, color: Color, alignment: HorizontalAlignment) -> Label:
    var label := Label.new()
    label.text = caption
    label.position = position
    label.size = size
    label.horizontal_alignment = alignment
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    parent.add_child(label)
    return label

func _format_money(value: int) -> String:
    var raw := str(value)
    var result := ""
    for i in range(raw.length()):
        if i > 0 and (raw.length() - i) % 3 == 0:
            result += " "
        result += raw[i]
    return result

func _panel_style(color: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = radius
    style.corner_radius_top_right = radius
    style.corner_radius_bottom_left = radius
    style.corner_radius_bottom_right = radius
    style.border_width_left = 1
    style.border_width_right = 1
    style.border_width_top = 1
    style.border_width_bottom = 1
    style.border_color = Color(0.65, 0.82, 1.0, 0.25)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style

func _touch_button(caption: String, offset: Vector2, action: String, left_side: bool, button_size: Vector2) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = button_size
    button.add_theme_font_size_override("font_size", 21 if caption.contains("ТОРМОЗ") else 25)
    button.add_theme_color_override("font_pressed_color", Color.WHITE)
    button.add_theme_color_override("font_focus_color", Color.WHITE)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_constant_override("outline_size", 1)
    button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    var is_pedal := action == "accelerate" or action == "brake"
    var normal_style := _panel_style(Color(0.025, 0.12, 0.19, 0.94) if action == "accelerate" else Color(0.20, 0.055, 0.045, 0.94) if action == "brake" else Color(0.035, 0.105, 0.16, 0.82), 26 if is_pedal else 30)
    normal_style.border_width_left = 2
    normal_style.border_width_right = 2
    normal_style.border_width_top = 2
    normal_style.border_width_bottom = 2
    normal_style.border_color = Color(0.20, 0.88, 0.72, 0.9) if action == "accelerate" else Color(1.0, 0.35, 0.25, 0.9) if action == "brake" else Color(0.56, 0.82, 1.0, 0.48)
    normal_style.shadow_color = Color(0.0, 0.025, 0.06, 0.55)
    normal_style.shadow_size = 12
    normal_style.shadow_offset = Vector2(0, 5)
    button.add_theme_stylebox_override("normal", normal_style)
    var hover_style := _panel_style(Color(0.035, 0.25, 0.20, 0.98) if action == "accelerate" else Color(0.34, 0.075, 0.055, 0.98) if action == "brake" else Color(0.055, 0.22, 0.32, 0.94), 26 if is_pedal else 30)
    hover_style.border_color = Color(0.55, 0.88, 1.0, 0.78)
    button.add_theme_stylebox_override("hover", hover_style)
    var pressed_style := _panel_style(Color(0.02, 0.55, 0.38, 1.0) if action == "accelerate" else Color(0.72, 0.12, 0.08, 1.0) if action == "brake" else Color(0.04, 0.43, 0.58, 0.98), 26 if is_pedal else 30)
    pressed_style.shadow_size = 3
    button.add_theme_stylebox_override("pressed", pressed_style)
    button.anchor_left = 0.0 if left_side else 1.0
    button.anchor_right = 0.0 if left_side else 1.0
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.position = offset
    button.focus_mode = Control.FOCUS_NONE
    button.mouse_filter = Control.MOUSE_FILTER_IGNORE
    touch_control_buttons[action] = button
    touch_button_normal_styles[action] = normal_style
    button.button_down.connect(func():
        Input.action_press(action)
        var press_tween := create_tween()
        press_tween.tween_property(button, "scale", Vector2(0.94, 0.94), 0.07)
    )
    button.button_up.connect(func():
        Input.action_release(action)
        var release_tween := create_tween()
        release_tween.tween_property(button, "scale", Vector2.ONE, 0.10)
    )
    ui_layer.add_child(button)

func _set_touch_button_visual(action: String, pressed: bool) -> void:
    if not touch_control_buttons.has(action):
        return
    var button: Button = touch_control_buttons[action]
    if not is_instance_valid(button):
        return
    if pressed:
        button.add_theme_stylebox_override("normal", button.get_theme_stylebox("pressed"))
        var press_tween := create_tween()
        press_tween.tween_property(button, "scale", Vector2(0.96, 0.96), 0.06)
    else:
        button.add_theme_stylebox_override("normal", touch_button_normal_styles[action])
        var release_tween := create_tween()
        release_tween.tween_property(button, "scale", Vector2.ONE, 0.09)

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
