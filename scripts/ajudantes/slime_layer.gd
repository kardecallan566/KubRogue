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
## Kubo dentro do corpo (fracoes do raio): 1 kubo grande e contido,
## 2/3 menores lado a lado — nunca vazando da gosma (refino).
const CARRY_LAYOUTS := {
    1: {"size": 0.98, "offsets": [Vector3(0, 0.44, -0.18)]},
    2: {"size": 0.80, "offsets": [Vector3(-0.44, 0.46, 0.04),
        Vector3(0.44, 0.46, -0.04)]},
    3: {"size": 0.70, "offsets": [Vector3(0, 0.62, -0.10),
        Vector3(-0.50, 0.40, 0.10), Vector3(0.50, 0.40, 0.02)]},
}

const BODY_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(0.25, 0.88, 0.42, 1.0);
uniform float glow = 0.0;
void fragment() {
    float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
    float top_light = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
    vec3 deep = tint.rgb * 0.70;
    vec3 lite = mix(tint.rgb, vec3(1.0), 0.16);
    vec3 col = mix(deep, lite, top_light * 0.70 + fresnel * 0.25);
    float rim_dark = smoothstep(0.72, 1.0, fresnel);
    col = mix(col, deep * 0.72, rim_dark * 0.50);
    vec3 light_dir = normalize(vec3(-0.45, 0.85, 0.40));
    float streak = pow(max(dot(reflect(-VIEW, NORMAL), light_dir),
        0.0), 26.0);
    col += vec3(1.0) * streak * 0.38;
    col = mix(vec3(dot(col, vec3(0.333))), col, 1.38) * 0.86;
    ALBEDO = col;
    // Centro mais transparente (kubo legivel dentro), borda de gosma
    // mais presente: e o que separa gosma de bola de vidro.
    ALPHA = clamp(0.55 + 0.42 * fresnel + glow * 0.12, 0.0, 0.97);
    ROUGHNESS = 0.08;
    SPECULAR = 1.0;
    EMISSION = tint.rgb * (0.08 + glow * 0.55)
        + vec3(1.0) * pow(top_light, 3.0) * 0.04;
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
    body.scale = Vector3(radius * 1.18, radius * 0.80, radius * 1.04)
    var mat := body.material_override as ShaderMaterial
    mat.set_shader_parameter("tint", Rules.color_of(team.color_index(index)))
    var skirt: MeshInstance3D = visual["skirt"]
    (skirt.material_override as ShaderMaterial).set_shader_parameter(
        "tint", Rules.color_of(team.color_index(index)).darkened(0.18))
    skirt.scale = Vector3(radius * 1.38, radius * 0.30, radius * 1.22)
    (visual["shadow"] as MeshInstance3D).scale = Vector3(
        radius * 1.55, radius * 1.35, 1.0)
    # Carinha de frente, inclinada para a camera no alto da gosma.
    var face: Node3D = visual["face"]
    face.position = Vector3(0, radius * 1.00, radius * 0.50)
    face.rotation.x = -0.92
    face.scale = Vector3.ONE * (radius / 0.72)
    (visual["bar_bg"] as Sprite3D).position = Vector3(0, radius * 2.55, -radius * 1.02)
    (visual["bar_fill"] as Sprite3D).position = Vector3(0, radius * 2.55, -radius * 1.02)
    (visual["zzz"] as Label3D).position = Vector3(radius * 1.20,
        radius * 2.30, 0)
    (visual["ready_label"] as Label3D).position = Vector3(0, radius * 2.95, -radius * 1.02)
    (visual["pips"] as Label3D).position = Vector3(0, radius * 2.28, -radius * 0.78)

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
    # Saia de gosma achatada no chao (conceito: pudim, nao bola).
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
    body.position.y = 0.50
    body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(body)
    var skirt := MeshInstance3D.new()
    skirt.name = "Skirt"
    skirt.mesh = sphere
    skirt.material_override = body_mat.duplicate()
    skirt.position.y = 0.10
    skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(skirt)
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
        emesh.radius = 0.105
        emesh.height = 0.21
        eye.mesh = emesh
        var emat := StandardMaterial3D.new()
        emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        emat.albedo_color = Color("#1d2430")
        emat.no_depth_test = true
        emat.render_priority = 12
        eye.material_override = emat
        eye.position = Vector3(0.20 * side, 0.07, 0)
        eye.scale = Vector3(1, 1.30, 0.55)
        eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        face.add_child(eye)
        var spark := MeshInstance3D.new()
        var smesh := SphereMesh.new()
        smesh.radius = 0.036
        smesh.height = 0.072
        spark.mesh = smesh
        var smat := StandardMaterial3D.new()
        smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        smat.albedo_color = Color.WHITE
        smat.no_depth_test = true
        smat.render_priority = 13
        spark.material_override = smat
        spark.position = Vector3(0.20 * side - 0.035, 0.14, 0.05)
        spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        face.add_child(spark)
        var cheek := MeshInstance3D.new()
        var cmesh := SphereMesh.new()
        cmesh.radius = 0.105
        cmesh.height = 0.21
        cheek.mesh = cmesh
        var cmat := StandardMaterial3D.new()
        cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        cmat.albedo_color = Color(1.0, 0.55, 0.65, 0.75)
        cmat.no_depth_test = true
        cmat.render_priority = 12
        cheek.material_override = cmat
        cheek.position = Vector3(0.35 * side, -0.09, -0.02)
        cheek.scale = Vector3(1.15, 0.7, 0.4)
        cheek.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        face.add_child(cheek)
    # Boquinha aberta de alegria: elipse escura + linguinha rosa.
    var mouth := MeshInstance3D.new()
    mouth.name = "Mouth"
    var mmesh := SphereMesh.new()
    mmesh.radius = 0.085
    mmesh.height = 0.17
    mouth.mesh = mmesh
    var mmat := StandardMaterial3D.new()
    mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mmat.albedo_color = Color("#7a2436")
    mmat.no_depth_test = true
    mmat.render_priority = 13
    mouth.material_override = mmat
    mouth.position = Vector3(0, -0.14, 0.02)
    mouth.scale = Vector3(1.05, 0.82, 0.45)
    mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    face.add_child(mouth)
    var tongue := MeshInstance3D.new()
    var tmesh := SphereMesh.new()
    tmesh.radius = 0.05
    tmesh.height = 0.10
    tongue.mesh = tmesh
    var tmat := StandardMaterial3D.new()
    tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    tmat.albedo_color = Color("#ff8fab")
    tmat.no_depth_test = true
    tmat.render_priority = 14
    tongue.material_override = tmat
    tongue.position = Vector3(0, -0.185, 0.045)
    tongue.scale = Vector3(1.1, 0.55, 0.4)
    tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    face.add_child(tongue)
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
    var eyes: Array = []
    for child in face.get_children():
        if child is MeshInstance3D and child.position.y > 0.05 \
                and absf(child.position.x) > 0.15:
            eyes.append(child)
    return {
        "root": root, "body": body, "skirt": skirt, "shadow": shadow,
        "face": face, "eyes": eyes, "mouth": mouth,
        "bubbles": bubbles,
        "bar_bg": bar_bg, "bar_fill": bar_fill, "zzz": zzz,
        "ready_label": ready_label, "pips": pips, "radius": 0.62,
        "pos": home, "state": "idle", "target_id": -1,
        "carried": [], "celebrate": 0.0, "spark_clock": 0.0,
        "hop_phase": randf() * TAU, "gulp": 0.0,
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
    sprite.pixel_size = 0.0082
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
    var body: MeshInstance3D = visual["body"]
    var skirt: MeshInstance3D = visual["skirt"]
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
            squash = 0.62 + sin(_clock * 1.6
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
    root.position = Vector3(pos.x, hop, pos.y)
    var wide := 1.0 + (1.0 - squash) * 0.72
    body.position.y = radius * 0.62 * squash
    body.scale = Vector3(radius * 1.18 * wide,
        radius * 0.80 * squash, radius * 1.04 * wide)
    skirt.position.y = radius * 0.10
    skirt.scale = Vector3(radius * 1.38 * wide,
        radius * 0.30 * clampf(squash, 0.7, 1.15),
        radius * 1.22 * wide)
    # Sombra acompanha o pulo: menor e mais leve no alto.
    var shadow: MeshInstance3D = visual["shadow"]
    var shadow_scale := radius * 1.55 * wide \
        * (1.0 - clampf(hop / radius, 0.0, 1.0) * 0.22)
    shadow.scale = Vector3(shadow_scale, shadow_scale * 0.87, 1.0)
    shadow.position.y = 0.02 - hop
    # Carinha acompanha o corpo e fecha os olhos dormindo.
    var face: Node3D = visual["face"]
    face.position.y = radius * 1.00 * squash + hop * 0.0
    face.position.z = radius * 0.50 * wide
    for eye in visual["eyes"]:
        var eye_node := eye as MeshInstance3D
        var base_y := 1.30 if absf(eye_node.position.x) > 0.18 else 1.0
        eye_node.scale.y = base_y * (0.14 if sleeping_now else 1.0)
    var mouth: MeshInstance3D = visual["mouth"]
    var mouth_open := 0.45 if sleeping_now else (
        1.25 if state == "ready" else 1.0)
    mouth.scale = Vector3(1.05, 0.82 * mouth_open, 0.45)
    var has_ready := not ready_ids(index).is_empty()
    var mat := body.material_override as ShaderMaterial
    var glow := 0.0
    if has_ready:
        glow = 0.65 + 0.35 * sin(_clock * 9.0)
    elif fever_active and playing:
        glow = 0.35
    mat.set_shader_parameter("glow", glow)
    # Bolhas internas sobem em loop, discretas.
    var bubbles: Array = visual["bubbles"]
    for n in range(bubbles.size()):
        var bubble: MeshInstance3D = bubbles[n]
        var cycle := fmod(_clock * 0.22 + float(n) * 0.17, 1.0)
        var angle := float(n) * 2.4
        bubble.position = Vector3(cos(angle) * radius * 0.52,
            radius * (0.18 + cycle * 0.85), sin(angle) * radius * 0.40)
        bubble.visible = not reduced_particles and not sleeping_now
    var zzz: Label3D = visual["zzz"]
    zzz.visible = sleeping_now
    if sleeping_now:
        var rise := fmod(_clock * 0.45, 1.0)
        zzz.position.y = radius * (2.05 + rise * 0.60)
        zzz.modulate.a = (1.0 - rise) * 0.95
        var zscale := 0.8 + rise * 0.5
        zzz.scale = Vector3.ONE * zscale
    var ready_label: Label3D = visual["ready_label"]
    ready_label.visible = has_ready
    if has_ready:
        var pulse := 1.0 + sin(_clock * 9.0) * 0.20
        ready_label.scale = Vector3.ONE * pulse
        ready_label.position.y = radius * 2.95 + hop * 0.6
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
