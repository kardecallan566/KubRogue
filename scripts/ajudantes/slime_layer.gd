extends Node3D
## Pacote Ajudantes: slimes em campo. Visual v2 (30/12/2026, o
## K.A.D.E.C julgou o corpo 3D achatado "muito esquisito"): sprite
## ilustrado billboard sempre de frente para a camera, no padrao do
## conceito aprovado — cupula gelatinosa, olhos grandes, bochechas,
## bolhas. Caminham pulando ate o kubo, devoram (o kubo real fica
## visivel na barriga translucida, girando ate montar), brilham
## quando esta pronto e esperam o clique do jogador para estourar.
## A camada move/decide; a cena C12 aplica regra via Callables
## (engolir, girar dentro, eventos) — credito continua num lugar so.
const Rules = preload("res://scripts/ajudantes/slime_rules.gd")
const Mechanics = preload("res://scripts/pacote1/active_mechanics.gd")

var on_eat: Callable        # (slime_index, cube_id) -> bool
var on_assemble_turn: Callable # (cube_id) -> void (async na cena)
var on_event: Callable      # (evento, slime_index, cube_id)
var juice: Node
var camera: Camera3D
var reduced_particles := false
## Pacote 3: mutador Slimes Famintos + carta Fome de Slime.
var assemble_speed_multiplier := 1.0

var team: RefCounted
var _clock := 0.0
var _visuals: Array[Dictionary] = []

const HOMES := [Vector2(-5.0, 0.85), Vector2(5.0, 0.85), Vector2(5.0, -1.85)]
const CHEER_SPOTS := [Vector2(-4.55, 0.70), Vector2(4.55, 0.70),
    Vector2(4.85, -0.55)]
## Kubo dentro do corpo (fracoes do raio): 1 kubo grande e contido,
## 2/3 menores lado a lado — nunca vazando da gosma (refino).
const CARRY_LAYOUTS := {
    1: {"size": 0.50, "offsets": [Vector3(0, 0.33, 0.18)]},
    2: {"size": 0.48, "offsets": [Vector3(-0.40, 0.38, 0.16),
        Vector3(0.40, 0.38, 0.16)]},
    3: {"size": 0.42, "offsets": [Vector3(0, 0.58, 0.12),
        Vector3(-0.46, 0.32, 0.18), Vector3(0.46, 0.32, 0.18)]},
}
## Sprite ilustrado: 10 cores geradas da arte base por rotacao de
## matiz preservando olhos/bochechas/boca (assets/slimes/), acordado
## e dormindo. Largura do sprite em fracoes do raio do corpo.
const SPRITE_WIDTH := 2.35
const SPRITE_PIXEL := 0.006
static var _textures: Dictionary = {}


static func slime_texture(color_index: int, sleeping: bool) -> Texture2D:
    var key := "%s-%d" % ["sleep" if sleeping else "awake",
        wrapi(color_index, 0, Rules.COLORS.size())]
    if _textures.has(key):
        return _textures[key]
    var path := "res://assets/slimes/slime%s-%d.png" % [
        "-sleep" if sleeping else "",
        wrapi(color_index, 0, Rules.COLORS.size())]
    var bytes := FileAccess.get_file_as_bytes(path)
    var texture: Texture2D = null
    if not bytes.is_empty():
        var image := Image.new()
        if image.load_png_from_buffer(bytes) == OK:
            texture = ImageTexture.create_from_image(image)
    _textures[key] = texture
    return texture


func setup(team_ref: RefCounted) -> void:
    team = team_ref
    refresh_team()

## Sincroniza visuais com a equipe (contratar/upar/cor).
func refresh_team() -> void:
    while _visuals.size() < team.count():
        _visuals.append(_build_slime(_visuals.size()))
    for i in range(_visuals.size()):
        var visual: Dictionary = _visuals[i]
        (visual["root"] as Node3D).visible = i < team.count()
        if i < team.count():
            _apply_look(i)

func _apply_look(index: int) -> void:
    var visual: Dictionary = _visuals[index]
    var radius := Rules.body_radius(team.level(index))
    visual["radius"] = radius
    var color_index: int = team.color_index(index)
    visual["tex_awake"] = slime_texture(color_index, false)
    visual["tex_sleep"] = slime_texture(color_index, true)
    var sprite: Sprite3D = visual["sprite"]
    if not team.is_sleeping(index):
        sprite.texture = visual["tex_awake"]
    (visual["shadow"] as MeshInstance3D).scale = Vector3(
        radius * 1.55, radius * 1.35, 1.0)
    var top := radius * SPRITE_WIDTH * 1.02
    (visual["bar_bg"] as Sprite3D).position = Vector3(
        0, top + radius * 0.20, -radius * 0.30)
    (visual["bar_fill"] as Sprite3D).position = Vector3(
        0, top + radius * 0.20, -radius * 0.30)
    (visual["zzz"] as Label3D).position = Vector3(radius * 1.25,
        top * 0.92, 0)
    (visual["ready_label"] as Label3D).position = Vector3(
        0, top + radius * 0.48, -radius * 0.30)
    (visual["pips"] as Label3D).position = Vector3(
        0, top - radius * 0.22, -radius * 0.20)


func _build_slime(index: int) -> Dictionary:
    var root := Node3D.new()
    root.name = "Slime_%d" % index
    var home: Vector2 = HOMES[index % HOMES.size()]
    root.position = Vector3(home.x, 0, home.y)
    add_child(root)
    # Sombra de contato no chao (o sprite flutua no pulo).
    var shadow := MeshInstance3D.new()
    var quad := QuadMesh.new()
    quad.size = Vector2(1.5, 1.5)
    shadow.mesh = quad
    var shadow_mat := StandardMaterial3D.new()
    shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var gradient := Gradient.new()
    gradient.set_color(0, Color(0.05, 0.12, 0.05, 0.40))
    gradient.set_color(1, Color(0.05, 0.12, 0.05, 0.0))
    var gradient_tex := GradientTexture2D.new()
    gradient_tex.gradient = gradient
    gradient_tex.fill = GradientTexture2D.FILL_RADIAL
    gradient_tex.fill_from = Vector2(0.5, 0.5)
    gradient_tex.fill_to = Vector2(1.0, 0.5)
    gradient_tex.width = 128
    gradient_tex.height = 128
    shadow_mat.albedo_texture = gradient_tex
    shadow.material_override = shadow_mat
    shadow.rotation_degrees = Vector3(-90, 0, 0)
    shadow.position.y = 0.02
    shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(shadow)
    # Personagem: sprite ilustrado billboard, sempre de frente.
    # Alpha < 1 para o kubo real aparecer montando na barriga.
    var sprite := Sprite3D.new()
    sprite.name = "Sprite"
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.pixel_size = SPRITE_PIXEL
    sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
    sprite.modulate = Color(1, 1, 1, 0.92)
    sprite.render_priority = 10
    root.add_child(sprite)
    # Barra de energia + Zzz + "!" de pronto + pips de capacidade.
    var bar_bg := _bar_sprite(Color(0.08, 0.14, 0.12, 0.78))
    root.add_child(bar_bg)
    var bar_fill := _bar_sprite(Color("#7dff8a"))
    bar_fill.position.z = 0.01
    root.add_child(bar_fill)
    var zzz := _label("Z z z", 42, Color("#cfe4ff"), Color("#24344d"))
    zzz.visible = false
    root.add_child(zzz)
    var ready_label := _label("!", 96, Color("#ffd93d"), Color("#7a4a08"))
    ready_label.visible = false
    root.add_child(ready_label)
    var pips := _label("", 40, Color.WHITE, Color("#24344d"))
    root.add_child(pips)
    return {
        "root": root, "sprite": sprite, "shadow": shadow,
        "tex_awake": null, "tex_sleep": null,
        "bar_bg": bar_bg, "bar_fill": bar_fill, "zzz": zzz,
        "ready_label": ready_label, "pips": pips, "radius": 0.62,
        "pos": home, "state": "idle", "target_id": -1,
        "carried": [], "celebrate": 0.0, "spark_clock": 0.0,
        "hop_phase": randf() * TAU, "gulp": 0.0, "facing": 1.0,
    }


func _bar_sprite(color: Color) -> Sprite3D:
    var sprite := Sprite3D.new()
    var image := Image.create(120, 20, false, Image.FORMAT_RGBA8)
    for y in range(20):
        for x in range(120):
            var edge := minf(minf(float(x), 119.0 - float(x)),
                minf(float(y), 19.0 - float(y)))
            var corner := Vector2(maxf(0.0, 10.0 - float(x)),
                maxf(0.0, 10.0 - float(y))).length() \
                + Vector2(maxf(0.0, float(x) - 109.0),
                maxf(0.0, 10.0 - float(y))).length() \
                + Vector2(maxf(0.0, 10.0 - float(x)),
                maxf(0.0, float(y) - 9.0)).length() \
                + Vector2(maxf(0.0, float(x) - 109.0),
                maxf(0.0, float(y) - 9.0)).length()
            if corner > 11.0:
                continue
            var px := color
            if edge < 2.0:
                px = Color(1, 1, 1, 0.92)
            elif y < 7:
                px = color.lightened(0.25)
            image.set_pixel(x, y, px)
    sprite.texture = ImageTexture.create_from_image(image)
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.pixel_size = 0.0105
    sprite.no_depth_test = true
    sprite.render_priority = 14
    return sprite

func _label(text: String, size: int, color: Color,
        outline: Color) -> Label3D:
    var label := Label3D.new()
    label.text = text
    label.font_size = size
    label.pixel_size = 0.006
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.modulate = color
    label.outline_modulate = outline
    label.outline_size = 8
    label.no_depth_test = true
    label.render_priority = 14
    return label

static func carried_count(visual: Dictionary) -> int:
    return (visual["carried"] as Array).size()


func celebrate_all() -> void:
    for i in range(mini(_visuals.size(), team.count())):
        if not team.is_sleeping(i):
            _visuals[i]["celebrate"] = 0.55

func slime_screen_pos(index: int) -> Vector2:
    if camera == null or index >= _visuals.size():
        return Vector2(640, 360)
    var root: Node3D = _visuals[index]["root"]
    return camera.unproject_position(root.position + Vector3(0, 1.2, 0))

func state_of(index: int) -> String:
    return String(_visuals[index]["state"]) if index < _visuals.size() else ""

func carried_ids(index: int) -> Array:
    var out: Array = []
    if index < _visuals.size():
        for entry in _visuals[index]["carried"]:
            out.append(int(entry["id"]))
    return out

func ready_ids(index: int) -> Array:
    var out: Array = []
    if index < _visuals.size():
        for entry in _visuals[index]["carried"]:
            if bool(entry["ready"]):
                out.append(int(entry["id"]))
    return out

## Slime com recompensa pronta perto do ponto (clique do jogador).
func ready_slime_at(point: Vector2) -> int:
    for i in range(mini(_visuals.size(), team.count())):
        if ready_ids(i).is_empty():
            continue
        var pos: Vector2 = _visuals[i]["pos"]
        if pos.distance_to(point) < float(_visuals[i]["radius"]) + 0.55:
            return i
    return -1

func remove_carried(cube_id: int) -> void:
    for visual in _visuals:
        var carried: Array = visual["carried"]
        for i in range(carried.size() - 1, -1, -1):
            if int(carried[i]["id"]) == cube_id:
                carried.remove_at(i)

func _emit(event: String, index: int, cube_id: int = -1) -> void:
    if on_event.is_valid():
        on_event.call(event, index, cube_id)

func tick(delta: float, actors: Dictionary, wave_index: int,
        fever_active: bool, playing: bool, clock: float) -> void:
    if team == null:
        return
    _clock = clock
    var claimed: Dictionary = {}
    for visual in _visuals:
        if int(visual["target_id"]) >= 0:
            claimed[int(visual["target_id"])] = true
    for i in range(mini(_visuals.size(), team.count())):
        var visual: Dictionary = _visuals[i]
        visual["celebrate"] = maxf(0.0, float(visual["celebrate"]) - delta)
        visual["gulp"] = maxf(0.0, float(visual["gulp"]) - delta)
        _cleanup_carried(visual, actors)
        var sleeping_now: bool = team.is_sleeping(i)
        if sleeping_now and playing:
            if team.rest(i, delta):
                _emit("wake", i)
                sleeping_now = false
        var carried: Array = visual["carried"]
        var assembling := false
        for entry in carried:
            if not bool(entry["ready"]):
                assembling = true
        var working := false
        if playing and not sleeping_now:
            working = _behave(i, visual, actors, wave_index,
                fever_active, delta, claimed)
        elif sleeping_now:
            visual["state"] = "sleep"
            visual["target_id"] = -1
            _move_toward(visual, HOMES[i % HOMES.size()],
                Rules.speed(team.level(i), carried.size(), false) * 0.5,
                delta)
        else:
            visual["state"] = "idle"
            _move_toward(visual, HOMES[i % HOMES.size()],
                Rules.speed(team.level(i), carried.size(), false) * 0.6,
                delta)
        if playing and (working or assembling) and not sleeping_now:
            if team.work(i, delta, fever_active):
                _emit("sleep", i)
        _assemble(i, visual, actors, fever_active, playing, delta)
        _animate(i, visual, delta, fever_active, playing)
    _place_carried_cubes(actors)

func _cleanup_carried(visual: Dictionary, actors: Dictionary) -> void:
    var carried: Array = visual["carried"]
    for i in range(carried.size() - 1, -1, -1):
        if not actors.has(int(carried[i]["id"])):
            carried.remove_at(i)

## Decide alvo e caminha ate devorar. True se gastou energia.
func _behave(index: int, visual: Dictionary, actors: Dictionary,
        wave_index: int, fever_active: bool, delta: float,
        claimed: Dictionary) -> bool:
    var carried: Array = visual["carried"]
    var has_ready := not ready_ids(index).is_empty()
    var full := carried.size() >= Rules.capacity(team.level(index))
    var target := -1
    if not full and team.can_work(index):
        target = _pick_target(visual, actors, wave_index, claimed)
    if target >= 0:
        visual["target_id"] = target
        claimed[target] = true
        var item: Dictionary = actors[target]
        var root: Node3D = item["root"]
        var point := Vector2(root.position.x, root.position.z)
        var speed := Rules.speed(team.level(index), carried.size(),
            fever_active)
        var arrived := _move_toward(visual, point, speed, delta)
        visual["state"] = "chase"
        _trail(visual, delta, fever_active)
        var reach := float(visual["radius"]) + 0.42
        if arrived or (visual["pos"] as Vector2).distance_to(point) < reach:
            var ate := false
            if on_eat.is_valid():
                ate = bool(on_eat.call(index, target))
            if ate:
                carried.append({"id": target, "channel": 0.0,
                    "ready": false, "age": 0.0})
                visual["gulp"] = 0.45
                visual["celebrate"] = 0.5
                _emit("eat", index, target)
            visual["target_id"] = -1
        return true
    visual["target_id"] = -1
    if has_ready:
        visual["state"] = "ready"
        return false
    if Rules.is_boss_wave(wave_index) and carried.is_empty():
        visual["state"] = "cheer"
        _move_toward(visual, CHEER_SPOTS[index % CHEER_SPOTS.size()],
            Rules.speed(team.level(index), 0, fever_active) * 0.8, delta)
        return false
    visual["state"] = "idle" if carried.is_empty() else "carrying"
    _move_toward(visual, HOMES[index % HOMES.size()],
        Rules.speed(team.level(index), carried.size(), fever_active) * 0.55,
        delta)
    return false

func _pick_target(visual: Dictionary, actors: Dictionary,
        wave_index: int, claimed: Dictionary) -> int:
    var pos: Vector2 = visual["pos"]
    var best := -1
    var best_score := INF
    for cube_id in actors:
        var item: Dictionary = actors[cube_id]
        if bool(item["awarded"]) or bool(item.get("eaten", false)):
            continue
        if claimed.has(int(cube_id)):
            continue
        var cube: Node = item["cube"]
        if cube.is_solved():
            continue
        var shield_broken := true
        if item.has("shield"):
            shield_broken = (item["shield"] as Mechanics.Shield).broken
        if not Rules.edible(String(item["kind"]),
                bool(item.get("boss", false)), shield_broken):
            continue
        var root: Node3D = item["root"]
        var distance := pos.distance_to(
            Vector2(root.position.x, root.position.z))
        # Prefere perto e quase montado; Dourado vale a corrida.
        var score := distance + float(cube.moves_remaining()) * 0.22
        if String(item["kind"]) == "golden":
            score -= 1.2
        if score < best_score:
            best_score = score
            best = int(cube_id)
    return best

## Montagem dentro do corpo: um giro por intervalo ate resolver.
func _assemble(index: int, visual: Dictionary, actors: Dictionary,
        fever_active: bool, playing: bool, delta: float) -> void:
    if not playing or team.is_sleeping(index):
        return
    var interval := Rules.turn_interval(team.level(index), fever_active) \
        / maxf(0.1, assemble_speed_multiplier)
    for entry in visual["carried"]:
        entry["age"] = float(entry.get("age", 0.0)) + delta
        var cube_id := int(entry["id"])
        if not actors.has(cube_id):
            continue
        var cube: Node = actors[cube_id]["cube"]
        if cube.is_solved():
            if not bool(entry["ready"]):
                entry["ready"] = true
                visual["celebrate"] = 0.8
                _emit("ready", index, cube_id)
            continue
        if cube.movement_busy:
            continue
        entry["channel"] = float(entry["channel"]) + delta
        if float(entry["channel"]) >= interval:
            entry["channel"] = 0.0
            if on_assemble_turn.is_valid():
                on_assemble_turn.call(cube_id)
            _emit("assemble", index, cube_id)

func _place_carried_cubes(actors: Dictionary) -> void:
    for visual in _visuals:
        var carried: Array = visual["carried"]
        if carried.is_empty():
            continue
        var layout: Dictionary = CARRY_LAYOUTS[mini(carried.size(), 3)]
        var offsets: Array = layout["offsets"]
        var radius := float(visual["radius"])
        for n in range(carried.size()):
            var entry: Dictionary = carried[n]
            var cube_id := int(entry["id"])
            if not actors.has(cube_id):
                continue
            var item: Dictionary = actors[cube_id]
            var root: Node3D = item["root"]
            var offset: Vector3 = offsets[n % offsets.size()]
            root.position = Vector3(offset.x * radius,
                offset.y * radius, offset.z * radius)
            root.rotation.y = sin(_clock * 0.9 + float(cube_id)) * 0.18
            root.rotation.z = sin(_clock * 1.3 + float(cube_id)) * 0.05
            # Escala imposta aqui todo tick: o tween elastico do spawn
            # nao pode mais restaurar o kubo comido ao tamanho do campo
            # (era o vazamento visto nos prints). Entrada com pop.
            var base := float(item.get("base_scale", 1.65))
            var pop := clampf(float(entry.get("age", 1.0)) / 0.30,
                0.0, 1.0)
            var pop_scale := 0.55 + 0.45 * (1.0 + 2.2 * pow(pop - 1.0, 3.0)
                + 1.2 * pow(pop - 1.0, 2.0))
            var ready_pulse := 1.0
            if bool(entry["ready"]):
                ready_pulse = 1.0 + sin(_clock * 7.0) * 0.045
            var target := float(layout["size"]) * radius / base \
                * pop_scale * ready_pulse
            root.scale = Vector3.ONE * target

func _move_toward(visual: Dictionary, point: Vector2, speed: float,
        delta: float) -> bool:
    var pos: Vector2 = visual["pos"]
    var to := point - pos
    var distance := to.length()
    if distance < 0.05:
        visual["pos"] = point
        return true
    var step := minf(distance, speed * delta)
    visual["pos"] = pos + to.normalized() * step
    return distance - step < 0.05

func _trail(visual: Dictionary, delta: float, fever_active: bool) -> void:
    if reduced_particles or juice == null or camera == null:
        return
    visual["spark_clock"] = float(visual["spark_clock"]) + delta
    var every := 0.07 if fever_active else 0.15
    if float(visual["spark_clock"]) < every:
        return
    visual["spark_clock"] = 0.0
    var root: Node3D = visual["root"]
    juice.trail_spark(camera.unproject_position(
        root.position + Vector3(0, 0.35, 0)))

## Curva de pulo com antecipacao: agacha, estica na saida, voa,
## achata na aterrissagem e recupera elastico. Retorna
## [altura 0..1, squash] para a fase 0..1 do ciclo.
static func hop_curve(phase: float) -> Vector2:
    if phase < 0.20: # antecipacao: agacha
        var t := phase / 0.20
        return Vector2(0.0, 1.0 - 0.24 * sin(t * PI * 0.5))
    if phase < 0.62: # voo com esticada
        var t := (phase - 0.20) / 0.42
        return Vector2(sin(t * PI), 1.0 + 0.26 * sin(t * PI))
    if phase < 0.80: # aterrissagem achatada
        var t := (phase - 0.62) / 0.18
        return Vector2(0.0, 1.0 - 0.30 * sin(t * PI))
    var t := (phase - 0.80) / 0.20 # recuperacao elastica
    return Vector2(0.0, 1.0 + 0.10 * sin(t * PI * 2.0) * (1.0 - t))


func _animate(index: int, visual: Dictionary, delta: float,
        fever_active: bool, playing: bool) -> void:
    var root: Node3D = visual["root"]
    var sprite: Sprite3D = visual["sprite"]
    var pos: Vector2 = visual["pos"]
    var state := String(visual["state"])
    var radius := float(visual["radius"])
    var sleeping_now: bool = team.is_sleeping(index)
    var speed_mul := 1.45 if (fever_active and playing) else 1.0
    var t := _clock * speed_mul + float(visual["hop_phase"])
    var hop := 0.0
    var squash := 1.0
    match state:
        "chase":
            var curve := hop_curve(fmod(t * 1.9, 1.0))
            hop = curve.x * 0.42 * radius
            squash = curve.y
        "cheer":
            var curve := hop_curve(fmod(t * 1.6, 1.0))
            hop = curve.x * 0.46 * radius
            squash = curve.y
        "ready":
            # Pulinho chamando o clique, mais rapido e insistente.
            var curve := hop_curve(fmod(t * 2.3, 1.0))
            hop = curve.x * 0.30 * radius
            squash = curve.y
        "sleep":
            # Textura dormindo ja e achatada; so respira.
            squash = 0.96 + sin(_clock * 1.6
                + float(visual["hop_phase"])) * 0.035
        "carrying":
            var curve := hop_curve(fmod(t * 1.35, 1.0))
            hop = curve.x * 0.20 * radius
            squash = curve.y
        _:
            squash = 1.0 + sin(t * 2.6) * 0.045
    if float(visual["gulp"]) > 0.0:
        # Engolida comica: estica alto e balanca ate assentar.
        var g := 1.0 - float(visual["gulp"]) / 0.45
        squash = 1.0 + sin(g * PI) * 0.38 \
            + sin(g * PI * 3.0) * 0.10 * (1.0 - g)
        hop += sin(g * PI) * 0.10 * radius
    if float(visual["celebrate"]) > 0.0:
        var jump := sin(PI * (0.55 - float(visual["celebrate"])) / 0.55)
        hop += jump * 0.38 * radius
        squash *= 1.0 + jump * 0.10
    # Vira para o lado do movimento (personagem, nao disco).
    var dx := pos.x - root.position.x
    if absf(dx) > 0.002:
        visual["facing"] = signf(dx)
    root.position = Vector3(pos.x, hop, pos.y)
    var wide := 1.0 + (1.0 - squash) * 0.72
    var wanted: Texture2D = visual["tex_sleep"] if sleeping_now \
        else visual["tex_awake"]
    if wanted != null and sprite.texture != wanted:
        sprite.texture = wanted
    sprite.flip_h = float(visual["facing"]) < 0.0
    var base_scale := radius * SPRITE_WIDTH / (384.0 * SPRITE_PIXEL)
    sprite.scale = Vector3(base_scale * wide, base_scale * squash, 1.0)
    var tex_h := 293.0 if sleeping_now else 380.0
    sprite.position.y = tex_h * SPRITE_PIXEL * sprite.scale.y * 0.5 \
        - radius * 0.04
    # Sombra acompanha o pulo: menor e mais leve no alto.
    var shadow: MeshInstance3D = visual["shadow"]
    var shadow_scale := radius * 1.55 * wide \
        * (1.0 - clampf(hop / radius, 0.0, 1.0) * 0.22)
    shadow.scale = Vector3(shadow_scale, shadow_scale * 0.87, 1.0)
    shadow.position.y = 0.02 - hop
    var has_ready := not ready_ids(index).is_empty()
    var glow := 0.0
    if has_ready:
        glow = 0.65 + 0.35 * sin(_clock * 9.0)
    elif fever_active and playing:
        glow = 0.35
    var boost := 1.0 + glow * 0.30
    sprite.modulate = Color(boost, boost, boost,
        0.92 if carried_count(visual) > 0 else 0.97)
    var zzz: Label3D = visual["zzz"]
    zzz.visible = sleeping_now
    if sleeping_now:
        var rise := fmod(_clock * 0.45, 1.0)
        zzz.position.y = radius * (1.95 + rise * 0.60)
        zzz.modulate.a = (1.0 - rise) * 0.95
        var zscale := 0.8 + rise * 0.5
        zzz.scale = Vector3.ONE * zscale
    var ready_label: Label3D = visual["ready_label"]
    ready_label.visible = has_ready
    if has_ready:
        var pulse := 1.0 + sin(_clock * 9.0) * 0.20
        ready_label.scale = Vector3.ONE * pulse
        ready_label.position.y = radius * 2.88 + hop * 0.6
    var carried: Array = visual["carried"]
    var pips: Label3D = visual["pips"]
    var capacity := Rules.capacity(team.level(index))
    var pip_text := ""
    for n in range(capacity):
        if n < carried.size():
            pip_text += "●" if bool(carried[n]["ready"]) else "◐"
        else:
            pip_text += "○"
    pips.text = pip_text
    pips.visible = not carried.is_empty()
    var energy_ratio := clampf(float(team.slimes[index]["energy"])
        / Rules.ENERGY_MAX, 0.0, 1.0)
    var show_bar := energy_ratio < 0.999 or sleeping_now \
        or not carried.is_empty()
    (visual["bar_bg"] as Sprite3D).visible = show_bar
    var fill: Sprite3D = visual["bar_fill"]
    fill.visible = show_bar
    if show_bar:
        fill.scale.x = maxf(0.03, energy_ratio)
        fill.offset.x = -60.0 * (1.0 - energy_ratio)
        fill.modulate = Color("#7ec8ff") if sleeping_now else (
            Color("#ff5a4d") if energy_ratio < 0.25 else Color.WHITE)
