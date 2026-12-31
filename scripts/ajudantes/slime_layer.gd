extends Node3D
## Pacote Ajudantes: slimes gelatinosos em campo. Caminham pulando
## ate o kubo, devoram (o kubo real fica visivel DENTRO do corpo
## translucido, girando ate montar), brilham quando esta pronto e
## esperam o clique do jogador para estourar a recompensa.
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
const CARRY_OFFSETS := [Vector3(0, 0.52, 0), Vector3(-0.42, 0.46, 0.12),
    Vector3(0.42, 0.46, -0.06)]

const BODY_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(0.25, 0.88, 0.42, 1.0);
uniform float glow = 0.0;
void fragment() {
    float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
    vec3 col = tint.rgb * (0.72 + 0.38 * fresnel);
    ALBEDO = col;
    ALPHA = clamp(0.38 + 0.55 * fresnel + glow * 0.18, 0.0, 0.95);
    ROUGHNESS = 0.12;
    SPECULAR = 0.9;
    EMISSION = tint.rgb * (0.10 + glow * 0.55);
}
"""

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
    var body: MeshInstance3D = visual["body"]
    body.scale = Vector3(radius, radius * 1.02, radius)
    var mat := body.material_override as ShaderMaterial
    mat.set_shader_parameter("tint", Rules.color_of(team.color_index(index)))
    var face: Node3D = visual["face"]
    face.position = Vector3(0, radius * 1.18, radius * 0.74)
    face.scale = Vector3.ONE * (radius / 0.62)
    (visual["bar_bg"] as Sprite3D).position.y = radius * 3.65
    (visual["bar_fill"] as Sprite3D).position.y = radius * 3.65
    (visual["zzz"] as Label3D).position = Vector3(radius * 0.8,
        radius * 3.95, 0)
    (visual["ready_label"] as Label3D).position.y = radius * 4.05
    (visual["pips"] as Label3D).position.y = radius * 3.35

func _build_slime(index: int) -> Dictionary:
    var root := Node3D.new()
    root.name = "Slime_%d" % index
    var home: Vector2 = HOMES[index % HOMES.size()]
    root.position = Vector3(home.x, 0, home.y)
    add_child(root)
    # Sombra de contato.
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
    # Corpo gelatinoso translucido (shader fresnel + brilho).
    var body := MeshInstance3D.new()
    body.name = "Body"
    var sphere := SphereMesh.new()
    sphere.radius = 1.0
    sphere.height = 2.0
    sphere.radial_segments = 40
    sphere.rings = 24
    body.mesh = sphere
    var shader := Shader.new()
    shader.code = BODY_SHADER
    var body_mat := ShaderMaterial.new()
    body_mat.shader = shader
    body_mat.render_priority = 10
    body.material_override = body_mat
    body.position.y = 0.55
    body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(body)
    # Bolhas internas subindo (vida dentro do corpo).
    var bubbles: Array[MeshInstance3D] = []
    for n in range(6):
        var bubble := MeshInstance3D.new()
        var bmesh := SphereMesh.new()
        bmesh.radius = 0.055 + 0.02 * float(n % 3)
        bmesh.height = bmesh.radius * 2.0
        bubble.mesh = bmesh
        var bmat := StandardMaterial3D.new()
        bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        bmat.albedo_color = Color(1, 1, 1, 0.5)
        bmat.no_depth_test = true
        bmat.render_priority = 11
        bubble.material_override = bmat
        bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(bubble)
        bubbles.append(bubble)
    # Carinha: olhos brilhantes, bochechas, boquinha.
    var face := Node3D.new()
    face.name = "Face"
    root.add_child(face)
    for side in [-1.0, 1.0]:
        var eye := MeshInstance3D.new()
        var emesh := SphereMesh.new()
        emesh.radius = 0.085
        emesh.height = 0.17
        eye.mesh = emesh
        var emat := StandardMaterial3D.new()
        emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        emat.albedo_color = Color("#1d2430")
        emat.no_depth_test = true
        emat.render_priority = 12
        eye.material_override = emat
        eye.position = Vector3(0.21 * side, 0.06, 0)
        eye.scale = Vector3(1, 1.25, 0.55)
        eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        face.add_child(eye)
        var spark := MeshInstance3D.new()
        var smesh := SphereMesh.new()
        smesh.radius = 0.028
        smesh.height = 0.056
        spark.mesh = smesh
        var smat := StandardMaterial3D.new()
        smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        smat.albedo_color = Color.WHITE
        smat.no_depth_test = true
        smat.render_priority = 13
        spark.material_override = smat
        spark.position = Vector3(0.21 * side - 0.03, 0.12, 0.045)
        spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        face.add_child(spark)
        var cheek := MeshInstance3D.new()
        var cmesh := SphereMesh.new()
        cmesh.radius = 0.09
        cmesh.height = 0.18
        cheek.mesh = cmesh
        var cmat := StandardMaterial3D.new()
        cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        cmat.albedo_color = Color(1.0, 0.55, 0.65, 0.75)
        cmat.no_depth_test = true
        cmat.render_priority = 12
        cheek.material_override = cmat
        cheek.position = Vector3(0.34 * side, -0.10, -0.02)
        cheek.scale = Vector3(1.15, 0.7, 0.4)
        cheek.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        face.add_child(cheek)
    var mouth := Label3D.new()
    mouth.text = "◡"
    mouth.font_size = 64
    mouth.pixel_size = 0.004
    mouth.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    mouth.modulate = Color("#1d2430")
    mouth.no_depth_test = true
    mouth.render_priority = 13
    mouth.position = Vector3(0, -0.13, 0.03)
    face.add_child(mouth)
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
        "root": root, "body": body, "face": face, "bubbles": bubbles,
        "bar_bg": bar_bg, "bar_fill": bar_fill, "zzz": zzz,
        "ready_label": ready_label, "pips": pips, "radius": 0.62,
        "pos": home, "state": "idle", "target_id": -1,
        "carried": [], "celebrate": 0.0, "spark_clock": 0.0,
        "hop_phase": randf() * TAU, "gulp": 0.0,
    }

func _bar_sprite(color: Color) -> Sprite3D:
    var sprite := Sprite3D.new()
    var image := Image.create(100, 14, false, Image.FORMAT_RGBA8)
    image.fill(color)
    sprite.texture = ImageTexture.create_from_image(image)
    sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sprite.pixel_size = 0.006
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
                    "ready": false})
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
        for n in range(carried.size()):
            var cube_id := int(carried[n]["id"])
            if not actors.has(cube_id):
                continue
            var root: Node3D = actors[cube_id]["root"]
            var offset: Vector3 = CARRY_OFFSETS[n % CARRY_OFFSETS.size()]
            var radius := float(visual["radius"])
            root.position = Vector3(offset.x * radius / 0.95,
                offset.y * radius / 0.95, offset.z)
            root.rotation.y = sin(_clock * 0.9 + float(cube_id)) * 0.35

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

func _animate(index: int, visual: Dictionary, delta: float,
        fever_active: bool, playing: bool) -> void:
    var root: Node3D = visual["root"]
    var body: MeshInstance3D = visual["body"]
    var pos: Vector2 = visual["pos"]
    var state := String(visual["state"])
    var radius := float(visual["radius"])
    var t := _clock * (1.5 if fever_active and playing else 1.0) \
        + float(visual["hop_phase"])
    var hop := 0.0
    var squash := 1.0
    match state:
        "chase":
            var cycle := absf(sin(t * 7.0))
            hop = cycle * 0.30 * radius
            squash = 1.0 + (cycle - 0.5) * 0.28
        "cheer":
            hop = absf(sin(t * 6.0)) * 0.34 * radius
            squash = 1.0 + sin(t * 6.0) * 0.10
        "ready":
            hop = absf(sin(t * 8.0)) * 0.22 * radius
            squash = 1.0 + sin(t * 8.0) * 0.12
        "sleep":
            squash = 1.0 + sin(t * 1.7) * 0.045
        "carrying":
            hop = absf(sin(t * 5.0)) * 0.12 * radius
            squash = 1.0 + sin(t * 5.0) * 0.08
        _:
            squash = 1.0 + sin(t * 2.6) * 0.05
    if float(visual["gulp"]) > 0.0:
        var g := sin(PI * (0.45 - float(visual["gulp"])) / 0.45)
        squash = 1.0 + g * 0.30
    if float(visual["celebrate"]) > 0.0:
        var jump := sin(PI * (0.55 - float(visual["celebrate"])) / 0.55)
        hop += jump * 0.35 * radius
        squash *= 1.0 + jump * 0.10
    root.position = Vector3(pos.x, hop, pos.y)
    body.position.y = radius * 0.92
    body.scale = Vector3(radius * (2.0 - squash) * 0.94,
        radius * 1.02 * squash, radius * (2.0 - squash) * 0.94)
    var has_ready := not ready_ids(index).is_empty()
    var mat := body.material_override as ShaderMaterial
    var glow := 0.0
    if has_ready:
        glow = 0.65 + 0.35 * sin(_clock * 9.0)
    elif fever_active and playing:
        glow = 0.35
    mat.set_shader_parameter("glow", glow)
    # Bolhas internas sobem em loop.
    var bubbles: Array = visual["bubbles"]
    for n in range(bubbles.size()):
        var bubble: MeshInstance3D = bubbles[n]
        var cycle := fmod(_clock * 0.22 + float(n) * 0.17, 1.0)
        var angle := float(n) * 2.4
        bubble.position = Vector3(cos(angle) * radius * 0.45,
            radius * (0.25 + cycle * 1.05), sin(angle) * radius * 0.35)
        bubble.visible = not reduced_particles
    var sleeping_now: bool = team.is_sleeping(index)
    var zzz: Label3D = visual["zzz"]
    zzz.visible = sleeping_now
    if sleeping_now:
        zzz.modulate.a = 0.65 + 0.35 * sin(_clock * 1.7)
    var ready_label: Label3D = visual["ready_label"]
    ready_label.visible = has_ready
    if has_ready:
        var pulse := 1.0 + sin(_clock * 9.0) * 0.18
        ready_label.scale = Vector3.ONE * pulse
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
    var show_bar := energy_ratio < 0.999 and energy_ratio > 0.01 \
        and not sleeping_now
    (visual["bar_bg"] as Sprite3D).visible = show_bar
    var fill: Sprite3D = visual["bar_fill"]
    fill.visible = show_bar
    if show_bar:
        fill.scale.x = maxf(0.02, energy_ratio)
        fill.offset.x = -50.0 * (1.0 - energy_ratio)
        fill.modulate = Color("#ff5a4d") if energy_ratio < 0.25 else Color.WHITE
