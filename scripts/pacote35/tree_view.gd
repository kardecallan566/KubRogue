extends Control
## Refino visual (30/12/2026): tela da arvore redesenhada a partir do
## conceito aprovado pelo K.A.D.E.C — arvore magica pintada em tela
## cheia (assets/arvore-magica.jpg, bytes crus sem import), nos como
## medalhoes/frutos brilhantes embutidos nos galhos pintados, caminho
## de luz dourada ligando os nos comprados, folhas caindo, vaga-lumes
## e luz viajando pelo galho ao comprar. Regras/custos intactos:
## isto e so apresentacao (posicoes casadas com a arte gerada).
signal node_selected(id: String)

const Rules = preload("res://scripts/pacote35/progress_rules.gd")
const FontService = preload("res://scripts/fases/font_service.gd")

## Posicoes (fracoes da tela 16:9) sobre os galhos da arte:
## mao = galho alto a esquerda, slimes = galho baixo a esquerda,
## economia = galho central alto, fever = galho a direita.
## Camada 1 perto do tronco, camada 4 na ponta do galho.
const NODE_SPOTS := {
    "mao": [Vector2(0.348, 0.428), Vector2(0.272, 0.362),
        Vector2(0.198, 0.288), Vector2(0.186, 0.178)],
    "slimes": [Vector2(0.332, 0.700), Vector2(0.248, 0.664),
        Vector2(0.162, 0.610), Vector2(0.088, 0.542)],
    "economia": [Vector2(0.478, 0.402), Vector2(0.502, 0.300),
        Vector2(0.538, 0.206), Vector2(0.590, 0.136)],
    "fever": [Vector2(0.648, 0.440), Vector2(0.728, 0.386),
        Vector2(0.802, 0.326), Vector2(0.838, 0.208)],
}
## Origem do caminho de luz de cada galho (coracao do tronco).
const BRANCH_ORIGINS := {
    "mao": Vector2(0.424, 0.462),
    "slimes": Vector2(0.404, 0.662),
    "economia": Vector2(0.478, 0.478),
    "fever": Vector2(0.602, 0.502),
}
## Rotulo do galho perto da ponta (deslocamento em fracoes).
const LABEL_SPOTS := {
    "mao": Vector2(0.108, 0.168),
    "slimes": Vector2(0.088, 0.452),
    "economia": Vector2(0.578, 0.052),
    "fever": Vector2(0.748, 0.148),
}

static var _bg_texture: Texture2D

var owned_nodes: Array = []
var balance := 0
var selected_id := ""
var reduced := false
var _time := 0.0
var _pulse_id := ""
var _pulse_time := 99.0
var _travel_from := Vector2.ZERO
var _travel_to := Vector2.ZERO
var _travel_time := 99.0
var _leaves: Array[Dictionary] = []
var _flies: Array[Dictionary] = []
var _pill_style: StyleBoxFlat
var _label_style: StyleBoxFlat


func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    clip_contents = true
    # Folhas e vaga-lumes deterministicos (sem RNG de cena).
    var seed_value := 1234567
    for n in range(26):
        seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
        var a := float(seed_value & 1023) / 1023.0
        seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
        var b := float(seed_value & 1023) / 1023.0
        _leaves.append({"x": a, "phase": b * TAU,
            "speed": 0.028 + b * 0.030, "size": 5.0 + a * 6.0,
            "hue": b})
    for n in range(24):
        seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
        var a := float(seed_value & 1023) / 1023.0
        seed_value = (seed_value * 1103515245 + 12345) & 0x7fffffff
        var b := float(seed_value & 1023) / 1023.0
        _flies.append({"x": 0.04 + a * 0.92, "y": 0.10 + b * 0.78,
            "phase": a * TAU * 3.0, "speed": 0.5 + b * 0.9})
    _pill_style = StyleBoxFlat.new()
    _pill_style.bg_color = Color(0.23, 0.13, 0.04, 0.88)
    _pill_style.border_color = Color("#ffd75e")
    _pill_style.set_border_width_all(2)
    _pill_style.set_corner_radius_all(999)
    _pill_style.content_margin_left = 10
    _pill_style.content_margin_right = 10
    _pill_style.content_margin_top = 2
    _pill_style.content_margin_bottom = 3
    _label_style = StyleBoxFlat.new()
    _label_style.bg_color = Color(0.16, 0.10, 0.03, 0.72)
    _label_style.border_color = Color(1.0, 0.84, 0.37, 0.85)
    _label_style.set_border_width_all(2)
    _label_style.set_corner_radius_all(999)
    _label_style.content_margin_left = 12
    _label_style.content_margin_right = 12
    _label_style.content_margin_top = 3
    _label_style.content_margin_bottom = 4


static func background_texture() -> Texture2D:
    if _bg_texture != null:
        return _bg_texture
    var bytes := FileAccess.get_file_as_bytes(
        "res://assets/arvore-magica.jpg")
    if not bytes.is_empty():
        var image := Image.new()
        if image.load_jpg_from_buffer(bytes) == OK:
            _bg_texture = ImageTexture.create_from_image(image)
    return _bg_texture


func setup(p_owned: Array, p_balance: int) -> void:
    owned_nodes = p_owned.duplicate()
    balance = p_balance
    queue_redraw()


func select(id: String) -> void:
    selected_id = id
    queue_redraw()


## Compra: luz viaja do no anterior (ou do tronco) ate o no novo,
## depois o pulso expande. O caminho dourado acende atras dela.
func trigger_pulse(id: String) -> void:
    _pulse_id = id
    _pulse_time = 0.0
    var entry := Rules.node_by_id(id)
    _travel_to = node_position(entry)
    var requirement := Rules.node_requirement(id)
    if requirement.is_empty():
        _travel_from = _spot(BRANCH_ORIGINS[String(entry["branch"])])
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


func node_position(entry: Dictionary) -> Vector2:
    var spots: Array = NODE_SPOTS[String(entry["branch"])]
    return _spot(spots[clampi(int(entry["layer"]) - 1, 0, 3)])


func _unit() -> float:
    return clampf(minf(size.x / 1280.0, size.y / 720.0), 0.55, 1.4)


func _draw() -> void:
    var bg := background_texture()
    if bg != null:
        # Cover: preenche sem distorcer (arte 1600x900, tela 16:9).
        var tex_size := bg.get_size()
        var scale_now := maxf(size.x / tex_size.x, size.y / tex_size.y)
        var drawn := tex_size * scale_now
        draw_texture_rect(bg, Rect2((size - drawn) * 0.5, drawn), false)
    else:
        draw_rect(Rect2(Vector2.ZERO, size), Color("#2e5d33"))
    # Vinheta quente suave nas bordas para os medalhoes saltarem.
    for i in range(4):
        var inset := float(i) * 16.0
        draw_rect(Rect2(inset, inset, size.x - inset * 2.0,
            size.y - inset * 2.0),
            Color(0.10, 0.16, 0.04, 0.10 - float(i) * 0.022),
            false, 16.0)
    _draw_paths()
    _draw_branch_labels()
    for entry in Rules.NODES:
        _draw_node(entry)
    _draw_travel()
    _draw_air()


## Caminho de luz: fio apagado guiando o galho inteiro e fio
## dourado brilhante (3 passadas) ate onde ja foi comprado.
func _draw_paths() -> void:
    var unit := _unit()
    for branch in Rules.BRANCHES:
        var branch_id := String(branch["id"])
        var points: Array[Vector2] = [_spot(BRANCH_ORIGINS[branch_id])]
        for layer in range(1, 5):
            points.append(node_position(
                {"branch": branch_id, "layer": layer}))
        # Guia apagada do galho inteiro.
        for i in range(points.size() - 1):
            draw_line(points[i], points[i + 1],
                Color(1.0, 0.95, 0.80, 0.28), 3.0 * unit, true)
        # Luz dourada nos trechos comprados, com brilho correndo.
        for layer in range(1, 5):
            var node_id := "%s_%d" % [branch_id, layer]
            if not owned_nodes.has(node_id):
                break
            var a := points[layer - 1]
            var b := points[layer]
            var shimmer := 0.75 + 0.25 * sin(_time * 3.0
                + float(layer) * 1.3)
            draw_line(a, b, Color(1.0, 0.62, 0.10, 0.35 * shimmer),
                13.0 * unit, true)
            draw_line(a, b, Color(1.0, 0.80, 0.22, 0.85 * shimmer),
                6.5 * unit, true)
            draw_line(a, b, Color(1.0, 0.98, 0.85, 0.95),
                2.6 * unit, true)
            # Faiscas viajando pelo trecho aceso.
            if not reduced:
                for k in range(2):
                    var t := fmod(_time * 0.45 + float(k) * 0.5
                        + float(layer) * 0.23, 1.0)
                    var at := a.lerp(b, t)
                    draw_circle(at, 3.4 * unit,
                        Color(1.0, 0.95, 0.70, 0.9))
                    draw_circle(at, 6.5 * unit,
                        Color(1.0, 0.80, 0.25, 0.30))


func _draw_branch_labels() -> void:
    var font := FontService.extrabold()
    var font_size := int(17.0 * _unit())
    for branch in Rules.BRANCHES:
        var branch_id := String(branch["id"])
        var label := "%s %s" % [String(branch["icon"]),
            String(branch["name"]).to_upper()]
        var text_size := font.get_string_size(label,
            HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
        var at := _spot(LABEL_SPOTS[branch_id])
        var rect := Rect2(at - Vector2(text_size.x * 0.5 + 12.0,
            font_size * 0.85), Vector2(text_size.x + 24.0,
            font_size * 1.7))
        _label_style.draw(get_canvas_item(), rect)
        draw_string(font, at + Vector2(-text_size.x * 0.5,
            font_size * 0.36), label, HORIZONTAL_ALIGNMENT_CENTER,
            -1, font_size, Color("#fff3c4"))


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
    var radius := (40.0 if layer == 4 else 34.0) * unit * breathe
    # Halo: comprado aceso, compravel pulsando chamando o clique.
    if owned:
        var glow := 0.30 + 0.10 * sin(_time * 2.6 + at.y * 0.02)
        draw_circle(at, radius * 1.55, Color(color, glow * 0.55))
        draw_circle(at, radius * 1.30, Color(1.0, 0.84, 0.30, glow))
    elif buyable:
        var pulse := 0.5 + 0.5 * sin(_time * 3.6)
        draw_circle(at, radius + (10.0 + pulse * 9.0) * unit,
            Color(1.0, 0.84, 0.30, 0.16 + pulse * 0.20))
        draw_arc(at, radius + (7.0 + pulse * 6.0) * unit, 0, TAU, 48,
            Color(1.0, 0.90, 0.45, 0.55 + pulse * 0.40),
            3.0 * unit, true)
    # Sombra de contato no galho + aro dourado de medalhao.
    draw_circle(at + Vector2(0, radius * 0.16), radius * 1.04,
        Color(0.08, 0.05, 0.01, 0.38))
    draw_circle(at, radius, Color("#7a4a08"))
    draw_circle(at, radius * 0.94, Color("#f2b63c"))
    draw_circle(at, radius * 0.86, Color("#ffe9a8"))
    # Disco na cor do galho (cinza se bloqueado), com luz de cima.
    var disc := color if (owned or buyable) else Color("#8b948c")
    if buyable and not owned:
        disc = disc.lightened(0.10)
    draw_circle(at, radius * 0.78, disc.darkened(0.28))
    draw_circle(at + Vector2(0, -radius * 0.05), radius * 0.72, disc)
    draw_circle(at + Vector2(-radius * 0.22, -radius * 0.34),
        radius * 0.34, Color(1, 1, 1, 0.34 if owned or buyable else 0.16))
    draw_arc(at, radius * 0.78, 0, TAU, 48,
        Color(1, 1, 1, 0.35), 2.0 * unit, true)
    # Pulso da compra recem-feita.
    if id == _pulse_id and _pulse_time > 0.55 and _pulse_time < 1.6:
        var t := (_pulse_time - 0.55) / 1.05
        draw_arc(at, radius + t * 95.0 * unit, 0, TAU, 56,
            Color(1.0, 0.88, 0.40, 0.90 * (1.0 - t)), 5.0 * unit, true)
        draw_circle(at, radius * (1.0 + 0.35 * (1.0 - t)),
            Color(1, 1, 1, 0.40 * (1.0 - t)))
    # Selecionado: anel branco/dourado bem visivel.
    if id == selected_id:
        draw_arc(at, radius + 6.0 * unit, 0, TAU, 56,
            Color(0.16, 0.10, 0.02, 0.75), 7.0 * unit, true)
        draw_arc(at, radius + 6.0 * unit, 0, TAU, 56,
            Color.WHITE, 3.6 * unit, true)
    # Icone do no ou cadeado desenhado.
    var font := FontService.extrabold()
    if owned or buyable:
        var glyph := String(entry["icon"])
        var glyph_px := int(radius * 0.92)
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
    # Selo de comprado no canto do medalhao.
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
    # Pilula de custo em Estrelas sob o medalhao.
    if not owned:
        var caption := "★ %d" % int(entry["cost"])
        var caption_px := int(17.0 * unit)
        var caption_size := font.get_string_size(caption,
            HORIZONTAL_ALIGNMENT_CENTER, -1, caption_px)
        var pill := Rect2(at + Vector2(-caption_size.x * 0.5 - 11.0,
            radius * 0.92), Vector2(caption_size.x + 22.0,
            caption_px * 1.55))
        _pill_style.draw(get_canvas_item(), pill)
        draw_string(font, at + Vector2(-caption_size.x * 0.5,
            radius * 0.92 + caption_px * 1.08), caption,
            HORIZONTAL_ALIGNMENT_CENTER, -1, caption_px,
            Color("#ffd75e") if buyable else Color("#cfc8b8"))


func _draw_lock(at: Vector2, s: float) -> void:
    var ink := Color("#3d4540")
    # Arco do cadeado + corpo arredondado + buraco da chave.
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


## Luz viajando pelo galho ate o no comprado, com rastro.
func _draw_travel() -> void:
    if _travel_time > 0.85:
        return
    var unit := _unit()
    var t := clampf(_travel_time / 0.62, 0.0, 1.0)
    var eased := t * t * (3.0 - 2.0 * t)
    var mid := (_travel_from + _travel_to) * 0.5 \
        + Vector2(0, -46.0 * unit)
    var at := _travel_from.lerp(mid, eased).lerp(
        mid.lerp(_travel_to, eased), eased)
    for ghost in range(6, 0, -1):
        var gt := clampf(eased - float(ghost) * 0.045, 0.0, 1.0)
        var gpos := _travel_from.lerp(mid, gt).lerp(
            mid.lerp(_travel_to, gt), gt)
        draw_circle(gpos, (13.0 - float(ghost) * 1.6) * unit,
            Color(1.0, 0.82, 0.28, 0.30 - float(ghost) * 0.04))
    draw_circle(at, 17.0 * unit, Color(1.0, 0.80, 0.24, 0.45))
    draw_circle(at, 10.0 * unit, Color(1.0, 0.95, 0.72, 0.95))
    draw_circle(at, 5.0 * unit, Color.WHITE)
    if not reduced:
        for k in range(5):
            var angle := _time * 9.0 + float(k) * TAU / 5.0
            var spark := at + Vector2(cos(angle), sin(angle)) \
                * 22.0 * unit
            draw_circle(spark, 3.0 * unit,
                Color(1.0, 0.92, 0.55, 0.9))


## Folhas caindo e vaga-lumes respirando sobre a pintura.
func _draw_air() -> void:
    var unit := _unit()
    var leaf_count := 7 if reduced else _leaves.size()
    for n in range(leaf_count):
        var leaf := _leaves[n]
        var fall := fmod(_time * float(leaf["speed"])
            + float(leaf["phase"]) / TAU, 1.15) - 0.08
        var sway := sin(_time * 1.3 + float(leaf["phase"])) * 26.0
        var at := Vector2(float(leaf["x"]) * size.x + sway,
            fall * size.y)
        var s := float(leaf["size"]) * unit
        var tone := Color("#8fd14f") if float(leaf["hue"]) < 0.6 \
            else Color("#e8b93c")
        tone.a = 0.55
        var tilt := sin(_time * 2.1 + float(leaf["phase"])) * 0.9
        var side := Vector2(cos(tilt), sin(tilt))
        var up := Vector2(-side.y, side.x)
        draw_colored_polygon(PackedVector2Array([
            at + up * s, at + side * s * 0.45,
            at - up * s, at - side * s * 0.45]), tone)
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
            0.20 * glow))
        draw_circle(at, 2.6 * unit, Color(1.0, 0.97, 0.78,
            0.95 * glow))


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed \
            and event.button_index == MOUSE_BUTTON_LEFT:
        var best_id := ""
        var best_distance := 52.0 * _unit()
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
