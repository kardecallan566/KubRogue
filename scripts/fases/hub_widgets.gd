extends RefCounted
## Widgets desenhados da hub "Jardim ensolarado" (Conceito A).
## Tudo vetorial no código: cubos flutuantes, pólen/brilhos, moeda e
## ícones dos botões — nenhum asset novo além do fundo pintado.

class FloatingCube:
    extends Control
    ## Cubo isométrico colorido que quica e balança devagar.
    var dimension := 2
    var phase := 0.0
    var amplitude := 12.0
    var speed := 1.0
    var tilt := 0.06
    var palette: Array[Color] = []
    var _base_pos := Vector2.ZERO
    var _time := 0.0

    func setup(n: int, colors: Array[Color], p_phase: float,
            p_amplitude: float, p_speed: float) -> void:
        dimension = clampi(n, 2, 3)
        palette = colors
        phase = p_phase
        amplitude = p_amplitude
        speed = p_speed
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _ready() -> void:
        _base_pos = position
        set_process(true)

    func _process(delta: float) -> void:
        _time += delta
        var bob := sin(_time * speed + phase)
        position = _base_pos + Vector2(sin(_time * speed * 0.6 + phase) * 5.0,
            bob * amplitude)
        rotation = sin(_time * speed * 0.8 + phase) * tilt
        queue_redraw()

    func _face(origin: Vector2, dx: Vector2, dy: Vector2,
            colors: Array[Color]) -> void:
        var gap := 0.045
        for ix in range(dimension):
            for iy in range(dimension):
                var u0 := (float(ix) + gap) / dimension
                var u1 := (float(ix) + 1.0 - gap) / dimension
                var v0 := (float(iy) + gap) / dimension
                var v1 := (float(iy) + 1.0 - gap) / dimension
                var pts := PackedVector2Array([
                    origin + dx * u0 + dy * v0,
                    origin + dx * u1 + dy * v0,
                    origin + dx * u1 + dy * v1,
                    origin + dx * u0 + dy * v1])
                var fill: Color = colors[(ix * dimension + iy) % colors.size()]
                draw_colored_polygon(pts, fill)
                # Brilho superior do adesivo.
                var shine := PackedVector2Array([
                    pts[0], pts[1],
                    pts[1].lerp(pts[2], 0.32), pts[0].lerp(pts[3], 0.32)])
                draw_colored_polygon(shine, Color(1, 1, 1, 0.22))

    func _draw() -> void:
        var s := minf(size.x, size.y)
        if s <= 0.0 or palette.is_empty():
            return
        pivot_offset = size * 0.5
        var cx := size.x * 0.5
        var w := s * 0.44
        var top := Vector2(cx, size.y * 0.5 - w * 1.02)
        var right := Vector2(cx + w, size.y * 0.5 - w * 0.52)
        var front := Vector2(cx, size.y * 0.5 - w * 0.02)
        var left := Vector2(cx - w, size.y * 0.5 - w * 0.52)
        var drop := Vector2(0, w * 1.0)
        # Sombra suave embaixo.
        draw_circle(Vector2(cx, size.y * 0.5 + w * 1.12), w * 0.72,
            Color(0.12, 0.28, 0.14, 0.16))
        # Corpo branco arredondado atrás dos adesivos.
        var body := PackedVector2Array([top, right, right + drop,
            front + drop, left + drop, left])
        draw_colored_polygon(body, Color("#fdfdf8"))
        draw_polyline(PackedVector2Array([top, right, right + drop,
            front + drop, left + drop, left, top]),
            Color(0.16, 0.30, 0.24, 0.35), 2.0, true)
        var top_colors: Array[Color] = [palette[0], palette[1 % palette.size()],
            palette[2 % palette.size()], palette[3 % palette.size()]]
        var left_colors: Array[Color] = [palette[4 % palette.size()],
            palette[5 % palette.size()], palette[1 % palette.size()],
            palette[0]]
        var right_colors: Array[Color] = [palette[2 % palette.size()],
            palette[3 % palette.size()], palette[5 % palette.size()],
            palette[4 % palette.size()]]
        _face(top, right - top, left - top, top_colors)
        _face(left, front - left, drop, left_colors)
        _face(front, right - front, drop, right_colors)
        # Brilhinhos ao redor.
        for i in range(3):
            var a := _time * 1.7 + phase + float(i) * 2.1
            var p := Vector2(cx, size.y * 0.5) + Vector2(cos(a), sin(a) * 0.7) * w * 1.25
            var r := 3.0 + 2.0 * (0.5 + 0.5 * sin(a * 2.3))
            draw_circle(p, r, Color(1.0, 0.92, 0.55, 0.75))
            draw_line(p + Vector2(-r * 2.2, 0), p + Vector2(r * 2.2, 0),
                Color(1.0, 0.95, 0.65, 0.55), 1.6, true)
            draw_line(p + Vector2(0, -r * 2.2), p + Vector2(0, r * 2.2),
                Color(1.0, 0.95, 0.65, 0.55), 1.6, true)

class SparkleField:
    extends Control
    ## Pólen e brilhos subindo devagar pela tela inteira.
    var amount := 42
    var _dots: Array = []
    var _time := 0.0

    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        var rng := RandomNumberGenerator.new()
        rng.seed = 20261229
        for i in range(amount):
            _dots.append({
                "x": rng.randf(), "y": rng.randf(),
                "r": rng.randf_range(1.4, 3.6),
                "speed": rng.randf_range(0.008, 0.026),
                "sway": rng.randf_range(0.6, 1.8),
                "phase": rng.randf() * TAU,
                "warm": rng.randf() < 0.55,
            })
        set_process(amount > 0)

    func _process(delta: float) -> void:
        _time += delta
        queue_redraw()

    func _draw() -> void:
        if size.x <= 0.0:
            return
        for dot in _dots:
            var y := fposmod(float(dot["y"]) - _time * float(dot["speed"]), 1.0)
            var x := float(dot["x"]) + sin(_time * float(dot["sway"])
                + float(dot["phase"])) * 0.008
            var twinkle := 0.45 + 0.55 * (0.5 + 0.5 * sin(
                _time * 2.2 + float(dot["phase"]) * 3.0))
            var color := Color(1.0, 0.90, 0.55, 0.65 * twinkle) \
                if bool(dot["warm"]) else Color(1, 1, 1, 0.55 * twinkle)
            draw_circle(Vector2(x * size.x, y * size.y),
                float(dot["r"]), color)

class CoinIcon:
    extends Control
    func _ready() -> void:
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var c := size * 0.5
        var r := minf(size.x, size.y) * 0.46
        draw_circle(c + Vector2(0, 2), r, Color(0.45, 0.30, 0.05, 0.35))
        draw_circle(c, r, Color("#f7b733"))
        draw_circle(c, r * 0.78, Color("#ffd75e"))
        draw_arc(c, r * 0.78, 0, TAU, 40, Color("#d98e1d"), 2.4, true)
        # Cubinho gravado na moeda.
        var w := r * 0.34
        var top := c + Vector2(0, -w * 1.05)
        var right := c + Vector2(w, -w * 0.52)
        var front := c + Vector2(0, 0)
        var left := c + Vector2(-w, -w * 0.52)
        var drop := Vector2(0, w)
        draw_colored_polygon(PackedVector2Array([top, right, front, left]),
            Color("#e8a33d"))
        draw_colored_polygon(PackedVector2Array([left, front, front + drop,
            left + drop]), Color("#d98e1d"))
        draw_colored_polygon(PackedVector2Array([front, right, right + drop,
            front + drop]), Color("#c97f14"))
        draw_circle(c + Vector2(-r * 0.34, -r * 0.40), r * 0.13,
            Color(1, 1, 1, 0.65))

class ButtonIcon:
    extends Control
    ## Ícone vetorial dentro de um círculo de vidro, estilo casual.
    var kind := "play"
    var disc := Color("#57b93e")

    func setup(p_kind: String, p_disc: Color) -> void:
        kind = p_kind
        disc = p_disc
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func _draw() -> void:
        var c := size * 0.5
        var r := minf(size.x, size.y) * 0.47
        draw_circle(c + Vector2(0, 2), r, Color(0, 0, 0, 0.18))
        draw_circle(c, r, disc)
        draw_arc(c, r * 0.96, 0, TAU, 44, Color(1, 1, 1, 0.55), 2.0, true)
        draw_circle(c + Vector2(-r * 0.30, -r * 0.42), r * 0.20,
            Color(1, 1, 1, 0.30))
        var ink := Color.WHITE
        match kind:
            "play":
                draw_colored_polygon(PackedVector2Array([
                    c + Vector2(-r * 0.28, -r * 0.42),
                    c + Vector2(r * 0.48, 0),
                    c + Vector2(-r * 0.28, r * 0.42)]), ink)
            "book":
                var w := r * 0.62
                var h := r * 0.52
                draw_colored_polygon(PackedVector2Array([
                    c + Vector2(-w, -h * 0.8), c + Vector2(0, -h),
                    c + Vector2(0, h), c + Vector2(-w, h * 0.8)]), ink)
                draw_colored_polygon(PackedVector2Array([
                    c + Vector2(w, -h * 0.8), c + Vector2(0, -h),
                    c + Vector2(0, h), c + Vector2(w, h * 0.8)]),
                    Color(1, 1, 1, 0.82))
                draw_line(c + Vector2(0, -h), c + Vector2(0, h),
                    disc.darkened(0.25), 2.4, true)
                for i in range(3):
                    var yy := -h * 0.45 + float(i) * h * 0.45
                    draw_line(c + Vector2(-w * 0.78, yy),
                        c + Vector2(-w * 0.18, yy - h * 0.10),
                        disc.darkened(0.15), 2.2, true)
                    draw_line(c + Vector2(w * 0.18, yy - h * 0.10),
                        c + Vector2(w * 0.78, yy),
                        disc.darkened(0.15), 2.2, true)
            "gear":
                for i in range(8):
                    var a := TAU * float(i) / 8.0
                    var dir := Vector2(cos(a), sin(a))
                    draw_line(c + dir * r * 0.42, c + dir * r * 0.68,
                        ink, r * 0.30, true)
                draw_circle(c, r * 0.52, ink)
                draw_circle(c, r * 0.24, disc)
            "exit":
                draw_line(c + Vector2(-r * 0.36, -r * 0.36),
                    c + Vector2(r * 0.36, r * 0.36), ink, r * 0.20, true)
                draw_line(c + Vector2(r * 0.36, -r * 0.36),
                    c + Vector2(-r * 0.36, r * 0.36), ink, r * 0.20, true)
            "calendar":
                var w := r * 0.58
                var h := r * 0.52
                var rect := Rect2(c - Vector2(w, h), Vector2(w * 2, h * 2))
                draw_rect(rect, ink)
                draw_rect(Rect2(rect.position, Vector2(w * 2, h * 0.62)),
                    Color("#e4573d"))
                for gx in range(3):
                    for gy in range(2):
                        draw_circle(c + Vector2(-w * 0.55 + float(gx) * w * 0.55,
                            h * 0.05 + float(gy) * h * 0.5), r * 0.09,
                            disc.darkened(0.1))
