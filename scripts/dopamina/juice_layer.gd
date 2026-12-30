extends Control
## Pacote Dopamina: camada de festa da partida (tela, nao mundo).
##
## Resolver um cubo vira explosao de pecas coloridas com gravidade,
## anel de choque, flash, texto "+N" gigante dourado e moedas em
## arco ate a pilula de moedas. O combo pega fogo no medidor, o
## Fever acende as bordas da tela e os ultimos 10 s apertam uma
## vinheta quente. Chefe entra com nome gigante, carta escolhida
## voa para o HUD e vitoria chove confete/moedas.
##
## Tudo desenhado com primitivas 2D (sem textura nova, sem no por
## particula): pecas/faíscas/moedas sao dicionarios num array com
## teto duro (DopamineRules.MAX_*); spawn alem do teto descarta o
## mais antigo. Textos flutuantes reusam um pool de Labels.
## Particulas reduzidas corta as contagens para 40% e apaga as
## chamas animadas (a borda estatica antiga assume no Fever).
## Nunca captura clique.

signal coin_arrived(index: int, total: int)
signal card_arrived()

const Rules = preload("res://scripts/dopamina/dopamine_rules.gd")
const FontService = preload("res://scripts/fases/font_service.gd")

const GRAVITY := 1500.0
const PIECE_LIFE := 0.95
const SPARK_LIFE := 0.55
const RING_LIFE := 0.42
const FLASH_LIFE := 0.22
const TEXT_LIFE := 1.1
const COIN_TIME := 0.78

var rng := RandomNumberGenerator.new()
var clock := 0.0
var pieces: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var flashes: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var flying_cards: Array[Dictionary] = []
var texts: Array[Dictionary] = []
var text_pool: Array[Label] = []
var boss_label: Label
var boss_sub_label: Label
var boss_age := -1.0
var boss_life := 2.0
# Estado continuo vindo da partida (combo/Fever/urgencia).
var combo_rect := Rect2()
var flame_level := 0
var fever_on := false
var urgency := 0.0
var reduced_override := -1 # -1 = ler configuracao, 0/1 = forcado (testes/prints)
# Picos simultaneos, para medir/reportar o teto em simulacao.
var peak_pieces := 0
var peak_sparks := 0
var peak_coins := 0
var total_explosions := 0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    rng.seed = 987654321
    boss_label = _make_big_label(88, Color("#ffd21f"))
    boss_sub_label = _make_big_label(26, Color("#fff6d8"))
    add_child(boss_label)
    add_child(boss_sub_label)

func _make_big_label(size_px: int, color: Color) -> Label:
    var label := Label.new()
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_override("font", FontService.extrabold())
    label.add_theme_font_size_override("font_size", size_px)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_outline_color", Color("#4a2405"))
    label.add_theme_constant_override("outline_size", maxi(6, size_px / 7))
    label.add_theme_color_override("font_shadow_color", Color(0.2, 0.05, 0.0, 0.55))
    label.add_theme_constant_override("shadow_offset_x", 0)
    label.add_theme_constant_override("shadow_offset_y", 5)
    label.visible = false
    return label

func reduced() -> bool:
    if reduced_override >= 0:
        return reduced_override == 1
    var progress := get_node_or_null("/root/KubeSession")
    if progress == null or progress.data.is_empty():
        return false
    return bool(progress.data["settings"].get("reduced_particles", false))

func set_reduced_override(value: int) -> void:
    reduced_override = value

func set_combo_state(rect: Rect2, level: int, fever: bool, urgent: float) -> void:
    combo_rect = rect
    flame_level = level
    fever_on = fever
    urgency = urgent

func clear_all() -> void:
    pieces.clear()
    sparks.clear()
    rings.clear()
    flashes.clear()
    coins.clear()
    flying_cards.clear()
    for entry in texts:
        (entry["label"] as Label).visible = false
    texts.clear()
    boss_age = -1.0
    if boss_label != null:
        boss_label.visible = false
        boss_sub_label.visible = false
    queue_redraw()

func active_counts() -> Dictionary:
    return {
        "pieces": pieces.size(), "sparks": sparks.size(),
        "coins": coins.size(), "texts": texts.size(),
        "rings": rings.size(), "cards": flying_cards.size(),
    }

func peak_counts() -> Dictionary:
    return {"pieces": peak_pieces, "sparks": peak_sparks, "coins": peak_coins}

# ---------------------------------------------------------------- festa

## Explosao de resolucao no ponto de tela: pecas coloridas com
## gravidade, faiscas-estrela, anel de choque e flash. Retorna as
## contagens reais (depois dos tetos) para teste/relatorio.
func explode(at: Vector2, value: int, combo: int) -> Dictionary:
    var counts := Rules.explosion_counts(value, combo, reduced())
    var tier := int(counts["tier"])
    total_explosions += 1
    var spawned_pieces := 0
    for n in int(counts["pieces"]):
        if pieces.size() >= Rules.MAX_PIECES:
            pieces.pop_front()
        var angle := rng.randf_range(-PI, 0.0) if n % 3 != 0 \
            else rng.randf_range(0.0, TAU)
        var speed := rng.randf_range(190.0, 520.0) * (1.0 + float(tier) * 0.16)
        pieces.append({
            "pos": at + Vector2(rng.randf_range(-26, 26), rng.randf_range(-18, 18)),
            "vel": Vector2(cos(angle), sin(angle)) * speed
                + Vector2(0, -190.0),
            "rot": rng.randf_range(0.0, TAU),
            "spin": rng.randf_range(-11.0, 11.0),
            "size": rng.randf_range(11.0, 26.0) * (1.0 + float(tier) * 0.14),
            "color": Rules.PIECE_COLORS[n % Rules.PIECE_COLORS.size()],
            "age": -float(n % 7) * 0.014, "life": PIECE_LIFE * rng.randf_range(0.75, 1.15),
            "flutter": 0.0,
        })
        spawned_pieces += 1
    var spawned_sparks := 0
    for n in int(counts["sparks"]):
        if sparks.size() >= Rules.MAX_SPARKS:
            sparks.pop_front()
        var angle := rng.randf_range(0.0, TAU)
        var speed := rng.randf_range(120.0, 460.0)
        sparks.append({
            "pos": at, "vel": Vector2(cos(angle), sin(angle)) * speed,
            "size": rng.randf_range(5.0, 13.0),
            "age": -float(n % 5) * 0.010, "life": SPARK_LIFE * rng.randf_range(0.7, 1.2),
        })
        spawned_sparks += 1
    if rings.size() >= Rules.MAX_RINGS:
        rings.pop_front()
    rings.append({"pos": at, "age": 0.0, "tier": tier})
    flashes.append({"pos": at, "age": 0.0, "tier": tier})
    peak_pieces = maxi(peak_pieces, pieces.size())
    peak_sparks = maxi(peak_sparks, sparks.size())
    queue_redraw()
    return {"tier": tier, "pieces": spawned_pieces,
        "sparks": spawned_sparks, "coins": int(counts["coins"])}

## "+N" gigante dourado com contorno: nasce pequeno, estoura com
## overshoot elastico, sobe e some. Pool de Labels com teto.
func floating_text(at: Vector2, message: String, size_px: int,
        color: Color = Color("#ffd21f")) -> Label:
    var label: Label
    if texts.size() >= Rules.MAX_TEXTS:
        var oldest: Dictionary = texts.pop_front()
        label = oldest["label"]
    elif not text_pool.is_empty():
        label = text_pool.pop_back()
    else:
        label = _make_big_label(size_px, color)
        add_child(label)
    label.text = message
    label.add_theme_font_size_override("font_size", size_px)
    label.add_theme_color_override("font_color", color)
    label.add_theme_constant_override("outline_size", maxi(6, size_px / 7))
    label.size = Vector2(420, size_px * 1.5)
    label.pivot_offset = label.size * 0.5
    label.position = at - label.size * 0.5 + Vector2(0, -34)
    label.scale = Vector2.ONE * 0.35
    label.modulate.a = 1.0
    label.visible = true
    move_child(label, get_child_count() - 1)
    texts.append({"label": label, "age": 0.0, "base_y": label.position.y})
    return label

## Moedas em arco (Bezier) do cubo ate a pilula; cada chegada emite
## coin_arrived para a partida pulsar a pilula e tilintar subindo.
func fly_coins(from: Vector2, to: Vector2, count: int) -> int:
    var spawned := 0
    for n in count:
        if coins.size() >= Rules.MAX_COINS:
            break
        var start := from + Vector2(rng.randf_range(-34, 34),
            rng.randf_range(-22, 10))
        var control := (start + to) * 0.5 + Vector2(
            rng.randf_range(-70, 70), -rng.randf_range(120.0, 230.0))
        coins.append({
            "from": start, "control": control, "to": to,
            "age": -float(n) * 0.055, "time": COIN_TIME * rng.randf_range(0.85, 1.1),
            "index": n, "total": count, "phase": rng.randf_range(0.0, TAU),
        })
        spawned += 1
    peak_coins = maxi(peak_coins, coins.size())
    queue_redraw()
    return spawned

## Chuva de vitoria: confete colorido caindo com balanco + moedas.
func confetti_rain(count: int) -> int:
    var view := get_viewport_rect().size
    var want := Rules.scaled_count(count, reduced(), 18)
    var spawned := 0
    for n in want:
        if pieces.size() >= Rules.MAX_PIECES:
            pieces.pop_front()
        pieces.append({
            "pos": Vector2(rng.randf_range(0.0, view.x), rng.randf_range(-190.0, -10.0)),
            "vel": Vector2(rng.randf_range(-36, 36), rng.randf_range(90.0, 210.0)),
            "rot": rng.randf_range(0.0, TAU),
            "spin": rng.randf_range(-7.0, 7.0),
            "size": rng.randf_range(10.0, 22.0),
            "color": Rules.PIECE_COLORS[n % Rules.PIECE_COLORS.size()],
            "age": 0.0, "life": rng.randf_range(2.2, 3.4),
            "flutter": rng.randf_range(2.0, 5.0),
        })
        spawned += 1
    peak_pieces = maxi(peak_pieces, pieces.size())
    queue_redraw()
    return spawned

## Nome gigante do chefe/mini-chefe: entra com overshoot elastico,
## segura e some. Subtitulo explica a obrigacao da onda.
func boss_title(title: String, subtitle: String, seconds: float = 2.1) -> void:
    var view := get_viewport_rect().size
    boss_label.text = title
    boss_label.size = Vector2(view.x, 130)
    boss_label.pivot_offset = boss_label.size * 0.5
    boss_label.position = Vector2(0, view.y * 0.30)
    boss_label.scale = Vector2.ONE * 0.3
    boss_label.modulate.a = 1.0
    boss_label.visible = true
    boss_sub_label.text = subtitle
    boss_sub_label.size = Vector2(view.x, 44)
    boss_sub_label.pivot_offset = boss_sub_label.size * 0.5
    boss_sub_label.position = Vector2(0, view.y * 0.30 + 118)
    boss_sub_label.scale = Vector2.ONE * 0.6
    boss_sub_label.modulate.a = 1.0
    boss_sub_label.visible = true
    move_child(boss_label, get_child_count() - 1)
    move_child(boss_sub_label, get_child_count() - 1)
    boss_age = 0.0
    boss_life = seconds

## Carta escolhida voa da oferta ate o HUD com rastro de faiscas.
func fly_card(from: Vector2, to: Vector2, color: Color, glyph: String) -> void:
    if flying_cards.size() >= Rules.MAX_CARDS:
        flying_cards.pop_front()
    flying_cards.append({
        "from": from, "to": to,
        "control": (from + to) * 0.5 + Vector2(0, -170),
        "age": 0.0, "time": 0.68, "color": color, "glyph": glyph,
    })
    queue_redraw()

## Rastro do Dourado fugitivo em tela: faiscas douradas curtas.
func trail_spark(at: Vector2) -> void:
    if reduced() or sparks.size() >= Rules.MAX_SPARKS:
        return
    sparks.append({
        "pos": at + Vector2(rng.randf_range(-12, 12), rng.randf_range(-8, 8)),
        "vel": Vector2(rng.randf_range(-30, 30), rng.randf_range(-70, -20)),
        "size": rng.randf_range(6.0, 11.0), "age": 0.0, "life": 0.5,
    })
    queue_redraw()

# ---------------------------------------------------------------- tempo

func _process(delta: float) -> void:
    step(delta)

## Avanco da festa separado do _process para teste/simulacao com
## tempo congelado no frame certo (prints e teto de particulas).
func step(delta: float) -> void:
    clock += delta
    for i in range(pieces.size() - 1, -1, -1):
        var piece := pieces[i]
        piece["age"] = float(piece["age"]) + delta
        if float(piece["age"]) >= float(piece["life"]):
            pieces.remove_at(i)
            continue
        if float(piece["age"]) < 0.0:
            continue
        var vel: Vector2 = piece["vel"]
        if float(piece["flutter"]) > 0.0:
            vel.x += sin(clock * float(piece["flutter"]) + float(i)) * 130.0 * delta
            vel.y = minf(vel.y + 260.0 * delta, 300.0)
        else:
            vel.y += GRAVITY * delta
            vel *= pow(0.32, delta) # arrasto do ar
        piece["vel"] = vel
        piece["pos"] = (piece["pos"] as Vector2) + vel * delta
        piece["rot"] = float(piece["rot"]) + float(piece["spin"]) * delta
    for i in range(sparks.size() - 1, -1, -1):
        var spark := sparks[i]
        spark["age"] = float(spark["age"]) + delta
        if float(spark["age"]) >= float(spark["life"]):
            sparks.remove_at(i)
            continue
        if float(spark["age"]) < 0.0:
            continue
        spark["vel"] = (spark["vel"] as Vector2) * pow(0.08, delta) \
            + Vector2(0, 320.0 * delta)
        spark["pos"] = (spark["pos"] as Vector2) + (spark["vel"] as Vector2) * delta
    for i in range(rings.size() - 1, -1, -1):
        rings[i]["age"] = float(rings[i]["age"]) + delta
        if float(rings[i]["age"]) >= RING_LIFE:
            rings.remove_at(i)
    for i in range(flashes.size() - 1, -1, -1):
        flashes[i]["age"] = float(flashes[i]["age"]) + delta
        if float(flashes[i]["age"]) >= FLASH_LIFE:
            flashes.remove_at(i)
    for i in range(coins.size() - 1, -1, -1):
        var coin := coins[i]
        coin["age"] = float(coin["age"]) + delta
        if float(coin["age"]) >= float(coin["time"]):
            var index := int(coin["index"])
            var total := int(coin["total"])
            coins.remove_at(i)
            coin_arrived.emit(index, total)
    for i in range(flying_cards.size() - 1, -1, -1):
        var card := flying_cards[i]
        card["age"] = float(card["age"]) + delta
        if float(card["age"]) >= float(card["time"]):
            flying_cards.remove_at(i)
            card_arrived.emit()
        elif not reduced() and sparks.size() < Rules.MAX_SPARKS:
            sparks.append({
                "pos": _bezier(card["from"], card["control"], card["to"],
                    clampf(float(card["age"]) / float(card["time"]), 0.0, 1.0)),
                "vel": Vector2(rng.randf_range(-24, 24), rng.randf_range(-40, 0)),
                "size": 7.0, "age": 0.0, "life": 0.4,
            })
    for i in range(texts.size() - 1, -1, -1):
        var entry := texts[i]
        entry["age"] = float(entry["age"]) + delta
        var age := float(entry["age"])
        var label: Label = entry["label"]
        if age >= TEXT_LIFE:
            label.visible = false
            text_pool.append(label)
            texts.remove_at(i)
            continue
        var pop_t := clampf(age / 0.30, 0.0, 1.0)
        var overshoot := 1.0 + 3.4 * pow(pop_t - 1.0, 3.0) \
            + 2.2 * pow(pop_t - 1.0, 2.0) # easeOutBack vivo
        var settle := sin(clampf((age - 0.30) / 0.45, 0.0, 1.0) * PI)
        label.scale = Vector2.ONE * maxf(0.35, overshoot)
        label.rotation = sin(age * 9.0) * 0.035 * (1.0 - pop_t) \
            + settle * 0.012
        var rise := pow(clampf(age / TEXT_LIFE, 0.0, 1.0), 0.72)
        label.position.y = float(entry["base_y"]) - 78.0 * rise
        label.modulate.a = 1.0 - clampf((age - TEXT_LIFE * 0.62)
            / (TEXT_LIFE * 0.38), 0.0, 1.0)
    if boss_age >= 0.0:
        boss_age += delta
        if boss_age >= boss_life:
            boss_age = -1.0
            boss_label.visible = false
            boss_sub_label.visible = false
        else:
            var in_t := clampf(boss_age / 0.46, 0.0, 1.0)
            var back := 1.0 + 3.0 * pow(in_t - 1.0, 3.0) \
                + 1.9 * pow(in_t - 1.0, 2.0)
            boss_label.scale = Vector2.ONE * maxf(0.3, back)
            boss_sub_label.scale = Vector2.ONE * clampf(back, 0.6, 1.0)
            var out_t := clampf((boss_age - boss_life * 0.74)
                / (boss_life * 0.26), 0.0, 1.0)
            var view := get_viewport_rect().size
            boss_label.position.y = view.y * 0.30 \
                + (1.0 - in_t) * 26.0 - out_t * out_t * 34.0
            boss_sub_label.position.y = view.y * 0.30 + 118 \
                + (1.0 - in_t) * 18.0 - out_t * out_t * 26.0
            boss_label.rotation = (1.0 - in_t) * -0.03
            var fade := (1.0 - out_t * out_t) \
                * clampf(boss_age / 0.10, 0.0, 1.0)
            boss_label.modulate.a = fade
            boss_sub_label.modulate.a = fade
    # Sem festa nem fogo na tela, nao redesenha: custo zero ocioso.
    if not pieces.is_empty() or not sparks.is_empty() or not coins.is_empty() \
            or not rings.is_empty() or not flashes.is_empty() \
            or not flying_cards.is_empty() or not texts.is_empty() \
            or boss_age >= 0.0 or fever_on or flame_level > 0 or urgency > 0.0:
        queue_redraw()

func _bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
    var u := 1.0 - t
    return a * u * u + b * 2.0 * u * t + c * t * t

# ---------------------------------------------------------------- desenho

func _draw() -> void:
    var view := get_viewport_rect().size
    if fever_on and not reduced():
        _draw_vignette(view, Color(1.0, 0.42, 0.08),
            0.20 + 0.07 * sin(clock * 7.0))
        _draw_edge_flames(view)
    if urgency > 0.0:
        var pulse := 0.55 + 0.45 * sin(clock * (6.0 + urgency * 7.0))
        _draw_vignette(view, Color(0.95, 0.16, 0.05),
            urgency * 0.30 * pulse)
    if flame_level > 0 and combo_rect.size.x > 0.0 and not reduced():
        _draw_combo_flames(combo_rect, flame_level)
    for flash in flashes:
        var t := float(flash["age"]) / FLASH_LIFE
        var radius := lerpf(46.0, 150.0 + float(flash["tier"]) * 42.0, t)
        draw_circle(flash["pos"], radius,
            Color(1.0, 0.92, 0.55, 0.34 * (1.0 - t)))
        draw_circle(flash["pos"], radius * 0.45,
            Color(1.0, 1.0, 1.0, 0.50 * (1.0 - t)))
    for ring in rings:
        var t := float(ring["age"]) / RING_LIFE
        var radius := lerpf(30.0, 128.0 + float(ring["tier"]) * 34.0, pow(t, 0.6))
        draw_arc(ring["pos"], radius, 0.0, TAU, 48,
            Color(1.0, 0.84, 0.25, 0.85 * (1.0 - t)),
            lerpf(11.0, 2.0, t), true)
        draw_arc(ring["pos"], radius * 0.72, 0.0, TAU, 40,
            Color(1.0, 1.0, 1.0, 0.55 * (1.0 - t)),
            lerpf(6.0, 1.5, t), true)
    for piece in pieces:
        if float(piece["age"]) < 0.0:
            continue
        var life_t := float(piece["age"]) / float(piece["life"])
        var alpha := 1.0 - clampf((life_t - 0.68) / 0.32, 0.0, 1.0)
        var size := float(piece["size"])
        var color: Color = piece["color"]
        color.a = alpha
        draw_set_transform(piece["pos"], float(piece["rot"]), Vector2.ONE)
        var rect := Rect2(-size * 0.5, -size * 0.38, size, size * 0.76)
        draw_rect(rect, color)
        draw_rect(Rect2(rect.position + Vector2(2, 2),
            Vector2(size * 0.42, size * 0.26)),
            Color(1, 1, 1, 0.55 * alpha)) # brilho glossy da peca
        draw_rect(rect, Color(0.08, 0.08, 0.16, 0.65 * alpha), false, 2.0)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    for spark in sparks:
        if float(spark["age"]) < 0.0:
            continue
        var t := float(spark["age"]) / float(spark["life"])
        _draw_star(spark["pos"], float(spark["size"]) * (1.0 - t * 0.6),
            Color(1.0, 0.86, 0.30, 0.95 * (1.0 - t)))
    for coin in coins:
        var age := float(coin["age"])
        if age < 0.0:
            continue
        var t := clampf(age / float(coin["time"]), 0.0, 1.0)
        var eased := t * t * (3.0 - 2.0 * t)
        var pos := _bezier(coin["from"], coin["control"], coin["to"], eased)
        for ghost in range(1, 4):
            var gt := clampf(eased - float(ghost) * 0.035, 0.0, 1.0)
            var gpos := _bezier(coin["from"], coin["control"], coin["to"], gt)
            draw_circle(gpos, 11.0 - float(ghost) * 2.4,
                Color(1.0, 0.78, 0.20, 0.20 - float(ghost) * 0.05))
        var squash := absf(cos(clock * 11.0 + float(coin["phase"]))) * 0.75 + 0.25
        draw_set_transform(pos, 0.0, Vector2(squash, 1.0))
        draw_circle(Vector2.ZERO, 17.5, Color("#b97a08"))
        draw_circle(Vector2.ZERO, 15.5, Color("#ffc93f"))
        draw_circle(Vector2(-3, -3), 9.5, Color("#ffe27a"))
        _draw_star(Vector2.ZERO, 8.5, Color("#fff3b0"))
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    for card in flying_cards:
        var t := clampf(float(card["age"]) / float(card["time"]), 0.0, 1.0)
        var eased := t * t * (3.0 - 2.0 * t)
        var pos := _bezier(card["from"], card["control"], card["to"], eased)
        var scale_now := lerpf(1.0, 0.32, eased)
        var w := 92.0 * scale_now
        var h := 124.0 * scale_now
        draw_set_transform(pos, sin(t * PI) * 0.35, Vector2.ONE)
        var rect := Rect2(-w * 0.5, -h * 0.5, w, h)
        draw_rect(rect, Color(1, 1, 1, 0.96))
        draw_rect(rect, card["color"], false, 5.0 * scale_now + 1.0)
        draw_circle(Vector2(0, -h * 0.16), w * 0.30, card["color"])
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_star(at: Vector2, radius: float, color: Color) -> void:
    var points := PackedVector2Array()
    for n in range(8):
        var angle := TAU * float(n) / 8.0 - PI * 0.5
        var r := radius if n % 2 == 0 else radius * 0.38
        points.append(at + Vector2(cos(angle), sin(angle)) * r)
    draw_colored_polygon(points, color)

func _draw_vignette(view: Vector2, color: Color, strength: float) -> void:
    for i in range(5):
        var inset := float(i) * 18.0
        var band := color
        band.a = strength * (1.0 - float(i) / 5.0)
        draw_rect(Rect2(inset, inset, view.x - inset * 2.0,
            view.y - inset * 2.0), band, false, 18.0)

## Linguas de fogo procedurais: poligono em gota com balanco,
## camada externa laranja e nucleo amarelo/branco.
func _flame_tongue(base: Vector2, direction: Vector2, height: float,
        width: float, phase: float) -> void:
    # Lingua curva em camadas (refino): lados em curva de Bezier com
    # balanco duplo, ponta afilada e nucleo deslocado — fogo organico,
    # nao triangulo geometrico.
    var side := Vector2(-direction.y, direction.x)
    var sway := sin(clock * 9.0 + phase) * height * 0.20 \
        + sin(clock * 15.7 + phase * 2.3) * height * 0.06
    var flicker := 0.84 + 0.24 * sin(clock * 12.0 + phase * 1.7) \
        + 0.08 * sin(clock * 23.0 + phase * 3.1)
    var layers := [
        [1.18, 1.00, Color(0.92, 0.30, 0.04, 0.42)],
        [0.92, 0.94, Color(1.0, 0.45, 0.06, 0.78)],
        [0.60, 0.72, Color(1.0, 0.72, 0.14, 0.92)],
        [0.32, 0.44, Color(1.0, 0.95, 0.68, 0.95)],
    ]
    for layer in layers:
        var w := width * float(layer[0])
        var h := height * flicker * float(layer[1])
        var tip := base + direction * h + side * sway * float(layer[1])
        var points := PackedVector2Array()
        var steps := 7
        for i in range(steps + 1):
            var t := float(i) / float(steps)
            var bulge := sin(t * PI) * 0.34 + (1.0 - t) * 0.66
            var center := base.lerp(tip, pow(t, 0.82)) \
                + side * sin(clock * 11.0 + phase + t * 4.2) \
                * height * 0.045 * t
            points.append(center - side * w * bulge)
        for i in range(steps, -1, -1):
            var t := float(i) / float(steps)
            var bulge := sin(t * PI) * 0.34 + (1.0 - t) * 0.66
            var center := base.lerp(tip, pow(t, 0.82)) \
                + side * sin(clock * 11.0 + phase + t * 4.2) \
                * height * 0.045 * t
            points.append(center + side * w * bulge)
        draw_colored_polygon(points, layer[2])


func _draw_edge_flames(view: Vector2) -> void:
    var spacing := 64.0
    var height := 58.0 + 14.0 * sin(clock * 6.0)
    var x := 20.0
    var n := 0
    while x < view.x:
        _flame_tongue(Vector2(x, view.y + 4), Vector2.UP,
            height * (0.8 + 0.35 * sin(float(n) * 2.3)), 25.0, float(n) * 1.31)
        _flame_tongue(Vector2(x + 24, -4), Vector2.DOWN,
            height * 0.52 * (0.8 + 0.35 * cos(float(n) * 1.9)), 21.0,
            float(n) * 1.73 + 2.0)
        x += spacing
        n += 1
    var y := 30.0
    n = 0
    while y < view.y:
        _flame_tongue(Vector2(-4, y), Vector2.RIGHT,
            height * 0.85 * (0.8 + 0.35 * sin(float(n) * 2.1)), 24.0,
            float(n) * 1.47 + 4.0)
        _flame_tongue(Vector2(view.x + 4, y + 22), Vector2.LEFT,
            height * 0.85 * (0.8 + 0.35 * cos(float(n) * 2.6)), 24.0,
            float(n) * 1.19 + 1.0)
        y += spacing
        n += 1

func _draw_combo_flames(rect: Rect2, level: int) -> void:
    var height := 24.0 + float(level) * 15.0
    var spacing := 34.0 - float(level) * 4.0
    var x := rect.position.x + 12.0
    var n := 0
    while x < rect.position.x + rect.size.x - 6.0:
        _flame_tongue(Vector2(x, rect.position.y + 3), Vector2.UP,
            height * (0.8 + 0.4 * sin(float(n) * 2.4)), 15.0, float(n) * 1.4)
        _flame_tongue(Vector2(x + 14, rect.position.y + rect.size.y - 3),
            Vector2.DOWN, height * 0.92, 14.0, float(n) * 1.8 + 3.0)
        x += spacing
        n += 1
    _flame_tongue(Vector2(rect.position.x + 2, rect.get_center().y),
        Vector2.LEFT, height * 0.9, 15.0, 5.0)
    _flame_tongue(Vector2(rect.position.x + rect.size.x - 2,
        rect.get_center().y), Vector2.RIGHT, height * 0.9, 15.0, 7.0)
