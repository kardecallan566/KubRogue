extends Control
## Visual v2 (30/12/2026): arvore de HABILIDADES de verdade, no
## padrao do conceito aprovado pelo K.A.D.E.C — grafo funcional com
## raiz embaixo, 4 caminhos coloridos subindo em camadas, nos
## grandes com icone ligados por linhas de luz, painel de detalhe
## lateral (no hub) e fundo escuro discreto. Sem foto de tronco:
## o grafo e a estrela. Regras/custos intactos, so apresentacao.
signal node_selected(id: String)

const Rules = preload("res://scripts/pacote35/progress_rules.gd")
const FontService = preload("res://scripts/fases/font_service.gd")

## Geometria do grafo (fracoes da tela 16:9). O painel de detalhe
## do hub ocupa a direita; o grafo vive a esquerda/centro.
const ROOT_SPOT := Vector2(0.370, 0.920)
## X de cada no por galho/camada: leque aberto desde a camada 1
## para os medalhoes nao se sobreporem perto da raiz.
const NODE_X := {
    "mao": [0.155, 0.125, 0.110, 0.105],
    "slimes": [0.285, 0.265, 0.255, 0.245],
    "economia": [0.460, 0.480, 0.490, 0.495],
    "fever": [0.590, 0.615, 0.632, 0.640],
}
const LAYER_Y := [0.740, 0.570, 0.400, 0.235]

var owned_nodes: Array = []
var balance := 0
var selected_id := ""
var reduced := false
var _time := 0.0
var _pulse_id := ""
var _pulse_time := 99.0
var _travel_from := Vector2.ZERO
var _travel_to := Vector2.ZERO
var _travel_color := Color("#ffd75e")
var _travel_time := 99.0
var _flies: Array[Dictionary] = []
var _pill_style: StyleBoxFlat
var _label_style: StyleBoxFlat


func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    clip_contents = true
    var seed_value := 987654
    for n in range(26):
        seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
        var a := float(seed_value & 1023) / 1023.0
        seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
        var b := float(seed_value & 1023) / 1023.0
        _flies.append({"x": 0.03 + a * 0.94, "y": 0.08 + b * 0.84,
            "phase": a * TAU * 3.0, "speed": 0.5 + b * 0.9})
    _pill_style = StyleBoxFlat.new()
    _pill_style.bg_color = Color(0.05, 0.10, 0.10, 0.88)
    _pill_style.border_color = Color("#ffd75e")
    _pill_style.set_border_width_all(2)
    _pill_style.set_corner_radius_all(999)
    _pill_style.content_margin_left = 10
    _pill_style.content_margin_right = 10
    _pill_style.content_margin_top = 2
    _pill_style.content_margin_bottom = 3
    _label_style = StyleBoxFlat.new()
    _label_style.bg_color = Color(0.04, 0.10, 0.10, 0.78)
    _label_style.set_border_width_all(2)
    _label_style.set_corner_radius_all(999)
    _label_style.content_margin_left = 12
    _label_style.content_margin_right = 12
    _label_style.content_margin_top = 3
    _label_style.content_margin_bottom = 4


func setup(p_owned: Array, p_balance: int) -> void:
    owned_nodes = p_owned.duplicate()
    balance = p_balance
    queue_redraw()


func select(id: String) -> void:
    selected_id = id
    queue_redraw()


## Compra: luz viaja pelo caminho do no anterior (ou da raiz) ate
## o no novo, depois o pulso expande nele.
func trigger_pulse(id: String) -> void:
    _pulse_id = id
    _pulse_time = 0.0
    var entry := Rules.node_by_id(id)
    _travel_to = node_position(entry)
    _travel_color = Rules.branch_by_id(String(entry["branch"]))["color"]
    var requirement := Rules.node_requirement(id)
    if requirement.is_empty():
        _travel_from = _spot(ROOT_SPOT)
    else:
        _travel_from = node_position(Rules.node_by_id(requirement))
    _travel_time = 0.0
    queue_redraw()


func _process(delta: float) -> void:
    _time += delta
    _pulse_time += delta
    _travel_time += delta
    queue_redraw()


func _spot(fraction: Vector2) -> Vector2:
    return Vector2(fraction.x * size.x, fraction.y * size.y)


func _unit() -> float:
    return clampf(minf(size.x / 1280.0, size.y / 720.0), 0.55, 1.4)


## Posicao do no no grafo: caminho curvo da raiz ate o topo do
## galho, camada define a altura.
func node_position(entry: Dictionary) -> Vector2:
    var branch_id := String(entry["branch"])
    var layer := clampi(int(entry["layer"]), 1, 4)
    var xs: Array = NODE_X[branch_id]
    return _spot(Vector2(float(xs[layer - 1]), LAYER_Y[layer - 1]))


func _draw() -> void:
    _draw_background()
    _draw_paths()
    _draw_root()
    _draw_branch_labels()
    for entry in Rules.NODES:
        _draw_node(entry)
    _draw_travel()
    _draw_flies()


## Fundo escuro teal discreto: gradiente, vinheta e folhas nas
## bordas. Nada de tronco pintado competindo com o grafo.
func _draw_background() -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("#082228"))
    # Brilho suave atras do grafo.
    var center := _spot(Vector2(0.37, 0.52))
    for i in range(5, 0, -1):
        draw_circle(center, float(i) * 95.0 * _unit(),
            Color(0.25, 0.75, 0.70, 0.028))
    # Folhas-silhueta nas bordas.
    var leaf_tone := Color(0.03, 0.16, 0.14, 0.85)
    var seed_value := 424242
    for n in range(34):
        seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
        var a := float(seed_value & 1023) / 1023.0
        seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
        var b := float(seed_value & 1023) / 1023.0
        var edge := n % 4
        var at := Vector2.ZERO
        match edge:
            0: at = Vector2(a * size.x, b * 46.0)
            1: at = Vector2(a * size.x, size.y - b * 40.0)
            2: at = Vector2(b * 52.0, a * size.y)
            _: at = Vector2(size.x - b * 52.0, a * size.y)
        var s := (16.0 + a * 26.0) * _unit()
        var tilt := a * TAU + _time * 0.05
        var side := Vector2(cos(tilt), sin(tilt))
        var up := Vector2(-side.y, side.x)
        draw_colored_polygon(PackedVector2Array([
            at + up * s, at + side * s * 0.42,
            at - up * s, at - side * s * 0.42]), leaf_tone)
    # Vinheta.
    for i in range(4):
        var inset := float(i) * 18.0
        draw_rect(Rect2(inset, inset, size.x - inset * 2.0,
            size.y - inset * 2.0),
            Color(0.0, 0.03, 0.04, 0.16 - float(i) * 0.035),
            false, 18.0)


## Caminho curvo entre dois pontos do grafo (amostrado).
func _curve_points(a: Vector2, b: Vector2) -> PackedVector2Array:
    var points := PackedVector2Array()
    var mid := Vector2(lerpf(a.x, b.x, 0.35), (a.y + b.y) * 0.5)
    for i in range(17):
        var t := float(i) / 16.0
        points.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
    return points


func _draw_paths() -> void:
    var unit := _unit()
    for branch in Rules.BRANCHES:
        var branch_id := String(branch["id"])
        var color: Color = branch["color"]
        var points: Array[Vector2] = [_spot(ROOT_SPOT)]
        for layer in range(1, 5):
            points.append(node_position(
                {"branch": branch_id, "layer": layer}))
        for layer in range(1, 5):
            var node_id := "%s_%d" % [branch_id, layer]
            var owned := owned_nodes.has(node_id)
            var curve := _curve_points(points[layer - 1], points[layer])
            # Base escura do caminho (sempre legivel).
            draw_polyline(curve, Color(0.02, 0.06, 0.07, 0.9),
                11.0 * unit, true)
            if owned:
                var shimmer := 0.80 + 0.20 * sin(_time * 3.0
                    + float(layer) * 1.3)
                draw_polyline(curve, Color(color, 0.38 * shimmer),
                    10.0 * unit, true)
                draw_polyline(curve, Color(color, 0.95),
                    5.0 * unit, true)
                draw_polyline(curve, Color(1, 1, 1, 0.85),
                    2.0 * unit, true)
                if not reduced:
                    for k in range(2):
                        var t := fmod(_time * 0.40 + float(k) * 0.5
                            + float(layer) * 0.23, 1.0)
                        var at := curve[int(t * 16.0)]
                        draw_circle(at, 3.2 * unit,
                            Color(1, 1, 1, 0.9))
                        draw_circle(at, 6.5 * unit,
                            Color(color, 0.35))
            else:
                # Trecho bloqueado: fio apagado na cor do galho.
                draw_polyline(curve, Color(color, 0.28),
                    4.0 * unit, true)
                draw_polyline(curve, Color(1, 1, 1, 0.10),
                    1.6 * unit, true)


func _draw_root() -> void:
    var unit := _unit()
    var at := _spot(ROOT_SPOT)
    var pulse := 0.5 + 0.5 * sin(_time * 2.4)
    draw_circle(at, 58.0 * unit, Color(1.0, 0.84, 0.30,
        0.10 + pulse * 0.08))
    draw_circle(at, 44.0 * unit, Color("#7a4a08"))
    draw_circle(at, 41.0 * unit, Color("#f2b63c"))
    draw_circle(at, 36.0 * unit, Color("#ffe9a8"))
    draw_circle(at, 31.0 * unit, Color("#2e7d32"))
    draw_circle(at + Vector2(-8, -11) * unit, 12.0 * unit,
        Color(1, 1, 1, 0.30))
    var font := FontService.extrabold()
    var glyph_px := int(34.0 * unit)
    var glyph_size := font.get_string_size("🌱",
        HORIZONTAL_ALIGNMENT_CENTER, -1, glyph_px)
    draw_string(font, at + Vector2(-glyph_size.x * 0.5,
        glyph_px * 0.36), "🌱", HORIZONTAL_ALIGNMENT_CENTER,
        -1, glyph_px, Color.WHITE)


func _draw_branch_labels() -> void:
    var font := FontService.extrabold()
    var font_size := int(18.0 * _unit())
    for branch in Rules.BRANCHES:
        var branch_id := String(branch["id"])
        var color: Color = branch["color"]
        var top := node_position({"branch": branch_id, "layer": 4})
        var label := "%s %s" % [String(branch["icon"]),
            String(branch["name"]).to_upper()]
        var text_size := font.get_string_size(label,
            HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
        var at := top + Vector2(0, -74.0 * _unit())
        var rect := Rect2(at - Vector2(text_size.x * 0.5 + 13.0,
            font_size * 0.85), Vector2(text_size.x + 26.0,
            font_size * 1.7))
        _label_style.border_color = Color(color, 0.9)
        _label_style.draw(get_canvas_item(), rect)
        draw_string(font, at + Vector2(-text_size.x * 0.5,
            font_size * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER,
            -1, font_size, Color.WHITE)


func _draw_node(entry: Dictionary) -> void:
    var unit := _unit()
    var id := String(entry["id"])
    var at := node_position(entry)
    var branch: Dictionary = Rules.branch_by_id(String(entry["branch"]))
    var color: Color = branch["color"]
    var owned := owned_nodes.has(id)
    var buyable := Rules.node_buyable(id, owned_nodes, balance)
    var layer := int(entry["layer"])
    var breathe := 1.0 + sin(_time * 2.2 + float(layer) * 1.1
        + at.x * 0.01) * 0.022
    var radius := (46.0 if layer == 4 else 38.0) * unit * breathe
    if owned:
        var glow := 0.30 + 0.10 * sin(_time * 2.6 + at.y * 0.02)
        draw_circle(at, radius * 1.60, Color(color, glow * 0.55))
        draw_circle(at, radius * 1.32, Color(1.0, 0.84, 0.30, glow))
    elif buyable:
        var pulse := 0.5 + 0.5 * sin(_time * 3.6)
        draw_circle(at, radius + (11.0 + pulse * 10.0) * unit,
            Color(1.0, 0.84, 0.30, 0.16 + pulse * 0.20))
        draw_arc(at, radius + (8.0 + pulse * 6.0) * unit, 0, TAU, 48,
            Color(1.0, 0.90, 0.45, 0.55 + pulse * 0.40),
            3.0 * unit, true)
    # Aro dourado de medalhao + disco na cor do galho.
    draw_circle(at + Vector2(0, radius * 0.14), radius * 1.04,
        Color(0.0, 0.02, 0.03, 0.55))
    draw_circle(at, radius, Color("#7a4a08"))
    draw_circle(at, radius * 0.94, Color("#f2b63c"))
    draw_circle(at, radius * 0.86, Color("#ffe9a8"))
    var disc := color if (owned or buyable) else Color("#5d6a66")
    if buyable and not owned:
        disc = disc.lightened(0.10)
    draw_circle(at, radius * 0.78, disc.darkened(0.30))
    draw_circle(at + Vector2(0, -radius * 0.05), radius * 0.72, disc)
    draw_circle(at + Vector2(-radius * 0.22, -radius * 0.34),
        radius * 0.34, Color(1, 1, 1, 0.34 if owned or buyable else 0.14))
    draw_arc(at, radius * 0.78, 0, TAU, 48,
        Color(1, 1, 1, 0.35), 2.0 * unit, true)
    if id == _pulse_id and _pulse_time > 0.55 and _pulse_time < 1.6:
        var t := (_pulse_time - 0.55) / 1.05
        draw_arc(at, radius + t * 95.0 * unit, 0, TAU, 56,
            Color(1.0, 0.88, 0.40, 0.90 * (1.0 - t)), 5.0 * unit, true)
        draw_circle(at, radius * (1.0 + 0.35 * (1.0 - t)),
            Color(1, 1, 1, 0.40 * (1.0 - t)))
    if id == selected_id:
        draw_arc(at, radius + 6.0 * unit, 0, TAU, 56,
            Color(0.02, 0.05, 0.05, 0.85), 7.0 * unit, true)
        draw_arc(at, radius + 6.0 * unit, 0, TAU, 56,
            Color.WHITE, 3.6 * unit, true)
    var font := FontService.extrabold()
    if owned or buyable:
        var glyph := String(entry["icon"])
        var glyph_px := int(radius * 0.95)
        var glyph_size := font.get_string_size(glyph,
            HORIZONTAL_ALIGNMENT_CENTER, -1, glyph_px)
        var pos := at + Vector2(-glyph_size.x * 0.5, glyph_px * 0.36)
        draw_string_outline(font, pos, glyph,
            HORIZONTAL_ALIGNMENT_CENTER, -1, glyph_px,
            int(7.0 * unit), disc.darkened(0.45))
        draw_string(font, pos, glyph, HORIZONTAL_ALIGNMENT_CENTER,
            -1, glyph_px, Color.WHITE)
    else:
        _draw_lock(at, radius * 0.52)
    if owned:
        var badge := at + Vector2(radius * 0.72, -radius * 0.72)
        draw_circle(badge, radius * 0.30, Color("#7a4a08"))
        draw_circle(badge, radius * 0.26, Color("#57b93e"))
        var check_px := int(radius * 0.42)
        var check_size := font.get_string_size("✓",
            HORIZONTAL_ALIGNMENT_CENTER, -1, check_px)
        draw_string(font, badge + Vector2(-check_size.x * 0.5,
            check_px * 0.36), "✓", HORIZONTAL_ALIGNMENT_CENTER,
            -1, check_px, Color.WHITE)
    if not owned:
        var caption := "★ %d" % int(entry["cost"])
        var caption_px := int(17.0 * unit)
        var caption_size := font.get_string_size(caption,
            HORIZONTAL_ALIGNMENT_CENTER, -1, caption_px)
        var pill := Rect2(at + Vector2(-caption_size.x * 0.5 - 11.0,
            radius * 0.94), Vector2(caption_size.x + 22.0,
            caption_px * 1.55))
        _pill_style.draw(get_canvas_item(), pill)
        draw_string(font, at + Vector2(-caption_size.x * 0.5,
            radius * 0.94 + caption_px * 1.08), caption,
            HORIZONTAL_ALIGNMENT_CENTER, -1, caption_px,
            Color("#ffd75e") if buyable else Color("#aeb8b2"))


func _draw_lock(at: Vector2, s: float) -> void:
    var ink := Color("#2c3532")
    draw_arc(at + Vector2(0, -s * 0.28), s * 0.42, PI, TAU, 24,
        ink, s * 0.20, true)
    var body := Rect2(at + Vector2(-s * 0.58, -s * 0.28),
        Vector2(s * 1.16, s * 0.98))
    var style := StyleBoxFlat.new()
    style.bg_color = ink
    style.set_corner_radius_all(int(s * 0.22))
    style.draw(get_canvas_item(), body)
    draw_circle(at + Vector2(0, s * 0.12), s * 0.15,
        Color("#d8ded2"))
    draw_rect(Rect2(at + Vector2(-s * 0.07, s * 0.12),
        Vector2(s * 0.14, s * 0.34)), Color("#d8ded2"))


## Luz viajando pelo caminho ate o no comprado, com rastro.
func _draw_travel() -> void:
    if _travel_time > 0.85:
        return
    var unit := _unit()
    var t := clampf(_travel_time / 0.62, 0.0, 1.0)
    var eased := t * t * (3.0 - 2.0 * t)
    var curve := _curve_points(_travel_from, _travel_to)
    var at := curve[int(eased * 16.0)]
    for ghost in range(6, 0, -1):
        var gt := clampf(eased - float(ghost) * 0.045, 0.0, 1.0)
        var gpos := curve[int(gt * 16.0)]
        draw_circle(gpos, (13.0 - float(ghost) * 1.6) * unit,
            Color(_travel_color, 0.30 - float(ghost) * 0.04))
    draw_circle(at, 17.0 * unit, Color(_travel_color, 0.45))
    draw_circle(at, 10.0 * unit, Color(1.0, 0.95, 0.72, 0.95))
    draw_circle(at, 5.0 * unit, Color.WHITE)
    if not reduced:
        for k in range(5):
            var angle := _time * 9.0 + float(k) * TAU / 5.0
            var spark := at + Vector2(cos(angle), sin(angle)) \
                * 22.0 * unit
            draw_circle(spark, 3.0 * unit,
                Color(1.0, 0.92, 0.55, 0.9))


func _draw_flies() -> void:
    var unit := _unit()
    var fly_count := 7 if reduced else _flies.size()
    for n in range(fly_count):
        var fly := _flies[n]
        var at := Vector2(
            float(fly["x"]) * size.x
                + sin(_time * float(fly["speed"])
                    + float(fly["phase"])) * 30.0,
            float(fly["y"]) * size.y
                + cos(_time * float(fly["speed"]) * 0.8
                    + float(fly["phase"])) * 18.0)
        var glow := 0.35 + 0.65 * pow(0.5 + 0.5 * sin(
            _time * 2.4 + float(fly["phase"]) * 2.0), 2.0)
        draw_circle(at, 7.0 * unit, Color(1.0, 0.90, 0.45,
            0.18 * glow))
        draw_circle(at, 2.6 * unit, Color(1.0, 0.97, 0.78,
            0.90 * glow))


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed \
            and event.button_index == MOUSE_BUTTON_LEFT:
        var best_id := ""
        var best_distance := 54.0 * _unit()
        for entry in Rules.NODES:
            var distance := node_position(entry).distance_to(
                event.position)
            if distance < best_distance:
                best_distance = distance
                best_id = String(entry["id"])
        if not best_id.is_empty():
            select(best_id)
            node_selected.emit(best_id)
            accept_event()
