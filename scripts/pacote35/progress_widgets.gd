extends RefCounted
## Pacote 3.5: widgets desenhados das conquistas/arvore.
## Medalha com fita, brilho e estrela; icone de Estrela da moeda
## de progressao. Nada de glifo chapado: desenho vetorial no _draw.


class MedalIcon:
    extends Control
    var tier := "bronze"
    var earned := true
    var glyph := "★"
    var _time := 0.0

    func setup(p_tier: String, p_earned: bool, p_glyph: String) -> void:
        tier = p_tier
        earned = p_earned
        glyph = p_glyph
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        queue_redraw()

    func _process(delta: float) -> void:
        if earned and tier == "ouro":
            _time += delta
            queue_redraw()

    func _metal() -> Color:
        if not earned:
            return Color("#9aa39c")
        match tier:
            "prata":
                return Color("#d7dee6")
            "ouro":
                return Color("#ffd75e")
            _:
                return Color("#e09a5a")

    func _metal_dark() -> Color:
        if not earned:
            return Color("#6f7a72")
        match tier:
            "prata":
                return Color("#8fa3b5")
            "ouro":
                return Color("#d9a441")
            _:
                return Color("#a05f2c")

    func _draw() -> void:
        var center := size * Vector2(0.5, 0.58)
        var radius := minf(size.x, size.y) * 0.34
        # Fitas atras da medalha.
        var ribbon := Color("#3f9be0") if earned else Color("#8b968e")
        var ribbon_dark := ribbon.darkened(0.25)
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(-radius * 0.55, -radius * 0.7),
            center + Vector2(-radius * 0.05, -radius * 0.95),
            center + Vector2(-radius * 0.25, -radius * 2.0),
            center + Vector2(-radius * 0.85, -radius * 1.85)]), ribbon_dark)
        draw_colored_polygon(PackedVector2Array([
            center + Vector2(radius * 0.55, -radius * 0.7),
            center + Vector2(radius * 0.05, -radius * 0.95),
            center + Vector2(radius * 0.25, -radius * 2.0),
            center + Vector2(radius * 0.85, -radius * 1.85)]), ribbon)
        # Corpo da medalha: aro escuro, face metalica, anel interno.
        draw_circle(center + Vector2(0, radius * 0.08), radius,
            Color(0.1, 0.16, 0.1, 0.30))
        draw_circle(center, radius, _metal_dark())
        draw_circle(center, radius * 0.88, _metal())
        draw_arc(center, radius * 0.72, 0, TAU, 40,
            _metal_dark(), radius * 0.07, true)
        # Estrela central em relevo.
        var star := PackedVector2Array()
        for i in range(10):
            var angle := -PI * 0.5 + float(i) * PI / 5.0
            var r := radius * (0.52 if i % 2 == 0 else 0.24)
            star.append(center + Vector2(cos(angle), sin(angle)) * r)
        draw_colored_polygon(star, _metal_dark())
        var star_inner := PackedVector2Array()
        for point in star:
            star_inner.append(center + (point - center) * 0.82
                + Vector2(0, -radius * 0.03))
        draw_colored_polygon(star_inner,
            _metal().lightened(0.18) if earned else _metal())
        # Brilho especular que varre a medalha de ouro.
        if earned:
            var sweep := 0.5 + 0.5 * sin(_time * 1.7) \
                if tier == "ouro" else 0.35
            var shine_center := center + Vector2(
                lerpf(-radius * 0.45, radius * 0.45, sweep),
                -radius * 0.42)
            draw_circle(shine_center, radius * 0.20,
                Color(1, 1, 1, 0.55))
            draw_circle(shine_center + Vector2(radius * 0.16,
                radius * 0.10), radius * 0.10, Color(1, 1, 1, 0.4))


class StarIcon:
    extends Control
    var _time := 0.0

    func _init() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _process(delta: float) -> void:
        _time += delta
        queue_redraw()

    func _draw() -> void:
        var center := size * 0.5
        var radius := minf(size.x, size.y) * 0.46 \
            * (1.0 + 0.05 * sin(_time * 2.6))
        var star := PackedVector2Array()
        for i in range(10):
            var angle := -PI * 0.5 + float(i) * PI / 5.0
            var r := radius if i % 2 == 0 else radius * 0.48
            star.append(center + Vector2(cos(angle), sin(angle)) * r)
        draw_colored_polygon(star, Color("#d9a441"))
        var inner := PackedVector2Array()
        for point in star:
            inner.append(center + (point - center) * 0.84
                + Vector2(0, -radius * 0.04))
        draw_colored_polygon(inner, Color("#ffd75e"))
        draw_circle(center + Vector2(-radius * 0.22, -radius * 0.30),
            radius * 0.13, Color(1, 1, 1, 0.75))
