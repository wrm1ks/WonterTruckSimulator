extends Control

var speed_kmh: float = 0.0

func _draw() -> void:
    var center := size * 0.5
    var radius := minf(size.x, size.y) * 0.40
    var start_angle := deg_to_rad(140.0)
    var end_angle := deg_to_rad(400.0)
    draw_circle(center, radius + 10.0, Color(0.015, 0.035, 0.055, 0.72))
    draw_arc(center, radius, start_angle, end_angle, 72, Color(0.22, 0.34, 0.43, 0.95), 7.0, true)
    var ratio := clampf(speed_kmh / 120.0, 0.0, 1.0)
    draw_arc(center, radius, start_angle, lerpf(start_angle, end_angle, ratio), 72, Color(0.18, 0.82, 0.95, 1.0), 7.0, true)
    for i in range(13):
        var t := float(i) / 12.0
        var angle := lerpf(start_angle, end_angle, t)
        var outer := center + Vector2(cos(angle), sin(angle)) * (radius - 2.0)
        var inner := center + Vector2(cos(angle), sin(angle)) * (radius - (10.0 if i % 3 == 0 else 6.0))
        draw_line(inner, outer, Color(0.78, 0.91, 0.98, 0.95), 2.0 if i % 3 == 0 else 1.2, true)
    var needle_angle := lerpf(start_angle, end_angle, ratio)
    var needle_end := center + Vector2(cos(needle_angle), sin(needle_angle)) * (radius - 15.0)
    draw_line(center, needle_end, Color(1.0, 0.72, 0.32, 1.0), 3.0, true)
    draw_circle(center, 5.0, Color(0.96, 0.98, 1.0, 1.0))
