extends Control
## Pacote 3.5: tela da arvore de progressao desenhada como arvore
## de verdade — tronco, galhos organicos curvos, folhas e nos que
## acendem. No comprado brilha na cor do galho; compravel pulsa;
## bloqueado fica apagado. Clique seleciona (detalhe fica na hub).
signal node_selected(id: String)

const Rules = preload("res://scripts/pacote35/progress_rules.gd")
const FontService = preload("res://scripts/fases/font_service.gd")

var owned_nodes: Array = []
var balance := 0
var selected_id := ""
var _time := 0.0
var _pulse_id := ""
var _pulse_time := 99.0
var _positions: Dictionary = {}


func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    clip_contents = true


func setup(p_owned: Array, p_balance: int) -> void:
    owned_nodes = p_owned.duplicate()
    balance = p_balance
    queue_redraw()


func select(id: String) -> void:
    selected_id = id
    queue_redraw()


## Pulso de luz expandindo do no recem-comprado.
func trigger_pulse(id: String) -> void:
    _pulse_id = id
    _pulse_time = 0.0
    queue_redraw()


func _process(delta: float) -> void:
    _time += delta
    _pulse_time += delta
    queue_redraw()


func node_position(entry: Dictionary) -> Vector2:
    var branch_index := 0
    for i in range(Rules.BRANCHES.size()):
        if String(Rules.BRANCHES[i]["id"]) == String(entry["branch"]):
            branch_index = i
    var layer := int(entry["layer"])
    var spread := size.x * 0.76
    var base_x := size.x * 0.12 + spread * (float(branch_index) + 0.5) \
        / float(Rules.BRANCHES.size())
    # Galho curva para fora conforme sobe, como arvore de verdade.
    var lean := (float(branch_index) - 1.5) * size.x * 0.010 \
        * float(layer)
    var y := size.y * (0.92 - 0.19 * float(layer))
    return Vector2(base_x + lean, y)


func _branch_curve(branch_index: int) -> Array[Vector2]:
    var points: Array[Vector2] = []
    var trunk_top := Vector2(size.x * 0.5, size.y * 0.86)
    var first := node_position({"branch": String(
        Rules.BRANCHES[branch_index]["id"]), "layer": 1})
    for step in range(13):
        var t := float(step) / 12.0
        var control := Vector2(lerpf(trunk_top.x, first.x, 0.35),
            size.y * 0.80)
        var a := trunk_top.lerp(control, t)
        var b := control.lerp(first, t)
        points.append(a.lerp(b, t))
    for layer in range(1, 5):
        points.append(node_position({"branch": String(
            Rules.BRANCHES[branch_index]["id"]), "layer": layer}))
    return points


func _draw() -> void:
    _positions.clear()
    # Ceu suave atras da copa.
    draw_rect(Rect2(Vector2.ZERO, size), Color("#eaf6df"))
    draw_circle(Vector2(size.x * 0.5, size.y * 0.34), size.x * 0.42,
        Color("#dff2c8"))
    draw_circle(Vector2(size.x * 0.5, size.y * 0.30), size.x * 0.30,
        Color("#eef9dd"))
    # Chao e tronco com raizes.
    draw_rect(Rect2(0, size.y * 0.90, size.x, size.y * 0.10),
        Color("#b7dd8e"))
    var trunk_base := Vector2(size.x * 0.5, size.y * 0.985)
    var trunk_top := Vector2(size.x * 0.5, size.y * 0.86)
    for root in range(-2, 3):
        draw_line(trunk_base + Vector2(float(root) * 26.0, 0),
            trunk_top + Vector2(float(root) * 4.0, 10.0),
            Color("#8a5a33"), 13.0 - absf(float(root)) * 2.0, true)
    draw_line(trunk_base, trunk_top, Color("#a06a3b"), 30.0, true)
    draw_line(trunk_base + Vector2(-6, 0), trunk_top + Vector2(-4, 0),
        Color("#bd8450"), 9.0, true)
    # Galhos organicos com folhas.
    for branch_index in range(Rules.BRANCHES.size()):
        var branch: Dictionary = Rules.BRANCHES[branch_index]
        var color: Color = branch["color"]
        var curve := _branch_curve(branch_index)
        for i in range(curve.size() - 1):
            var width := lerpf(17.0, 7.0, float(i) / float(curve.size()))
            draw_line(curve[i], curve[i + 1], Color("#8a5a33"),
                width, true)
            draw_line(curve[i] + Vector2(-2, -2),
                curve[i + 1] + Vector2(-2, -2), Color("#a8763f"),
                width * 0.45, true)
        # Folhas ao longo do galho, balancando de leve.
        for i in range(2, curve.size(), 2):
            var sway := sin(_time * 1.4 + float(i) * 1.7
                + float(branch_index) * 2.3) * 3.0
            var leaf_at := curve[i] + Vector2(
                (18.0 if i % 4 == 0 else -18.0) + sway, -8.0)
            draw_circle(leaf_at, 13.0, Color("#7fc95e"))
            draw_circle(leaf_at + Vector2(8, 5), 9.0, Color("#9ede7a"))
            draw_circle(leaf_at + Vector2(-7, 6), 8.0, Color("#68b84d"))
        # Nome do galho no topo.
        var top := node_position({"branch": String(branch["id"]),
            "layer": 4})
        var font := FontService.extrabold()
        var label := "%s %s" % [String(branch["icon"]),
            String(branch["name"]).to_upper()]
        var text_size := font.get_string_size(label,
            HORIZONTAL_ALIGNMENT_CENTER, -1, 19)
        draw_string(font, top + Vector2(-text_size.x * 0.5, -52.0),
            label, HORIZONTAL_ALIGNMENT_CENTER, -1, 19,
            color.darkened(0.25))
    # Nos.
    for entry in Rules.NODES:
        var id := String(entry["id"])
        var at := node_position(entry)
        _positions[id] = at
        var branch: Dictionary = Rules.branch_by_id(
            String(entry["branch"]))
        var color: Color = branch["color"]
        var owned := owned_nodes.has(id)
        var buyable := Rules.node_buyable(id, owned_nodes, balance)
        var radius := 30.0 if int(entry["layer"]) == 4 else 25.0
        # Halo pulsante de compravel / recem-comprado.
        if buyable:
            var pulse := 0.5 + 0.5 * sin(_time * 3.2)
            draw_circle(at, radius + 7.0 + pulse * 5.0,
                Color(color, 0.20 + pulse * 0.16))
        if id == _pulse_id and _pulse_time < 0.9:
            var ring := radius + _pulse_time * 90.0
            draw_arc(at, ring, 0, TAU, 48,
                Color(color, 0.85 * (1.0 - _pulse_time / 0.9)),
                5.0, true)
            draw_circle(at, radius + 10.0 * (1.0 - _pulse_time),
                Color(1, 1, 1, 0.45 * (1.0 - _pulse_time / 0.9)))
        draw_circle(at + Vector2(0, 3), radius, Color(0.1, 0.2, 0.1, 0.25))
        if owned:
            draw_circle(at, radius, color.darkened(0.18))
            draw_circle(at, radius * 0.86, color)
            draw_circle(at + Vector2(-radius * 0.3, -radius * 0.36),
                radius * 0.22, Color(1, 1, 1, 0.55))
        elif buyable:
            draw_circle(at, radius, color.darkened(0.30))
            draw_circle(at, radius * 0.86, Color("#fff8e6"))
        else:
            draw_circle(at, radius, Color("#7d8a7c"))
            draw_circle(at, radius * 0.86, Color("#aeb8ab"))
        if id == selected_id:
            draw_arc(at, radius + 5.0, 0, TAU, 48, Color.WHITE, 3.5, true)
            draw_arc(at, radius + 5.0, 0, TAU, 48,
                Color("#39413a"), 1.6, true)
        # Icone do no.
        var font := FontService.extrabold()
        var glyph := String(entry["icon"])
        var glyph_size := font.get_string_size(glyph,
            HORIZONTAL_ALIGNMENT_CENTER, -1, 24)
        draw_string(font, at + Vector2(-glyph_size.x * 0.5, 8.0), glyph,
            HORIZONTAL_ALIGNMENT_CENTER, -1, 24,
            Color.WHITE if owned else Color("#39413a"))
        # Custo em Estrelas abaixo do no (comprado mostra check).
        var caption := "✓" if owned else "★ %d" % int(entry["cost"])
        var caption_size := font.get_string_size(caption,
            HORIZONTAL_ALIGNMENT_CENTER, -1, 15)
        draw_string(font, at + Vector2(-caption_size.x * 0.5,
            radius + 17.0), caption, HORIZONTAL_ALIGNMENT_CENTER, -1,
            15, Color("#2e7d32") if owned else Color("#8a5a00"))


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed \
            and event.button_index == MOUSE_BUTTON_LEFT:
        var best_id := ""
        var best_distance := 46.0
        for entry in Rules.NODES:
            var at := node_position(entry)
            var distance := at.distance_to(event.position)
            if distance < best_distance:
                best_distance = distance
                best_id = String(entry["id"])
        if not best_id.is_empty():
            select(best_id)
            node_selected.emit(best_id)
            accept_event()
