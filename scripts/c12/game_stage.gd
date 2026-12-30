extends Node3D
class_name KubRogueC12Stage
const HistoryScript = preload("res://scripts/c12/history_service.gd")
const FeverEngine = preload("res://scripts/c10/fever_engine.gd")
const RouteService = preload("res://scripts/c9/route_service.gd")
const JournalScript = preload("res://scripts/c8/journal_service.gd")
const SpecialVisuals = preload("res://scripts/c7/special_visuals.gd")
const ChallengeScript = preload("res://scripts/c6/challenge_service.gd")
const Feedback = preload("res://scripts/c5/feedback_layer.gd")
const VisualTheme = preload("res://scripts/c5/ui_skin.gd")
const SkillCard = preload("res://scripts/c8/skill_card.gd")
const SkillBadge = preload("res://scripts/c8/skill_badge.gd")
const Workshop = preload("res://scripts/c8/workshop.gd")
const PhaseCatalog = preload("res://scripts/fases/phase_catalog.gd")
## Explicit script dependency so 'godot .' works with a fresh .godot/ cache.
## The autoload is still registered as /root/KubeSession in project.godot.
const ProgressScript = preload("res://scripts/c4/progress_service.gd")
## Checkpoint C2: multi-cube wave gameplay, with in-memory currency and XP.
## Final 5 waves, 3x3 boss, abilities, persistent shop belong to C3/C4.
const WaveRules = preload("res://scripts/c7/special_director.gd")
const Build = preload("res://scripts/c6/run_build.gd")
const BossVisual = preload("res://scripts/visual/cube_3x3.gd")
const CubeBase = preload("res://scripts/visual/cube_3x3.gd")
const CubeVisual = preload("res://scripts/visual/cube_2x2.gd")
const LargeCubeVisual = preload("res://scripts/visual/cube_nxn.gd")
const HandCursor = preload("res://scripts/c5/hand_cursor_sprite.gd")
const Mechanics = preload("res://scripts/pacote1/active_mechanics.gd")
## Pacote Dopamina: festa visual/sonora (explosao, moedas, fogo).
const Juice = preload("res://scripts/dopamina/juice_layer.gd")
const DopamineRules = preload("res://scripts/dopamina/dopamine_rules.gd")
## Pacote Ajudantes: bichinhos de automacao que assistem sem substituir.
const SlimeRules = preload("res://scripts/ajudantes/slime_rules.gd")
const SlimeTeam = preload("res://scripts/ajudantes/slime_team.gd")
const SlimeLayer = preload("res://scripts/ajudantes/slime_layer.gd")
const MetaRules = preload("res://scripts/pacote3/meta_rules.gd")
const MetaScript = preload("res://scripts/pacote3/meta_service.gd")
## Pacote 3.5: conquistas + arvore de progressao.
const ProgressRules = preload("res://scripts/pacote35/progress_rules.gd")
const ProgressWidgets = preload("res://scripts/pacote35/progress_widgets.gd")
const ACTION_INTERVAL := 0.34
const ROTATION_DURATION := 0.26
const TARGET_RADIUS := 0.95
const MAX_CUBES := 4

var effects: Control
var juice: Juice
var camera_home := Vector3.ZERO
var camera_size_home := 8.3
var shake_timer := 0.0
var shake_duration := 0.24
var shake_strength := 1.0
## Hit-stop micro da resolucao: congela relogio da onda, Fever e
## mecanicas pelo mesmo tempo (22-87 ms), entao nao rouba tempo do
## jogador — e freeze de tela, nao de regra. Ver DopamineRules.
var hit_stop_timer := 0.0
var coins_panel: PanelContainer
var result_dim: ColorRect
var displayed_coins := -1.0 # contador animado da pilula de moedas
var coin_pulse := 0.0
var _urgent_styled := false
var _zoom_tween: Tween
var director: WaveRules
var progress: ProgressScript
var challenge: ChallengeScript
var journal: JournalScript
var history: HistoryScript
var medal_panel: PanelContainer
var medal_label: Label
var medal_details: Label
var final_record: Dictionary = {}
var contract_label: Label
var pending_kinds: Dictionary = {}
var run_seed := 2026
var mode_label: Label
var reroll_button: Button
var save_ready := false
var pending_credits: Dictionary = {}
var best_combo_in_run := 0
var bank_label: Label
var exit_dialog: ConfirmationDialog
var retry_button: Button
var build: Build
var offers_open := false
var advance_after_offers := false
var combo_streak := 0
var last_solve_time := -999.0
var card_overlay: ColorRect
var card_center: CenterContainer
var card_header: Label
var card_widgets: Array = []
var card_grid: GridContainer
var card_scroll: ScrollContainer
var card_panel: PanelContainer
var card_subtitle: Label
var camera: Camera3D
var hand: HandCursor
var actors: Dictionary = {} # cube_id -> {root, cube, ring, kind, home}
var focused_id := -1
var action_locked := false
var action_cooldown := 0.0
var spawn_attempt := 0
var animation_clock := 0.0
var paused := false

var time_bar: ProgressBar
var stability_bar: ProgressBar
var wave_bar: ProgressBar
var hud_panel: HBoxContainer
var title_label: Label
var wave_label: Label
var time_label: Label
var stability_label: Label
var stats_label: Label
var target_label: Label
var message_label: Label
var summary_panel: PanelContainer
var summary_title: Label
var summary_body: Label
var summary_button: Button
var pause_button: Button
var skill_slots: GridContainer
var skill_info_label: Label
var _skill_signature := ""
var _inspected_skill := ""
var workshop: Workshop
var routes: RouteService
var fever: FeverEngine
var fever_frame: PanelContainer
var fever_label: Label
var fever_bar: ProgressBar
var fever_hint: Label
var _fever_styled := false
var route_button: Button
var route_overlay: ColorRect
var route_center: CenterContainer
var route_cards: HBoxContainer
var route_note: Label
var route_status: Label
var route_open := false
var workshop_button: Button
var workshop_overlay: ColorRect
var workshop_center: CenterContainer
var workshop_balance: Label
var workshop_message: Label
var workshop_rows: Dictionary = {}
var slime_team: SlimeTeam
var slime_layer: SlimeLayer
var workshop_team_rows: Dictionary = {}
var _slime_heart_clock := 0.0
var workshop_open := false
var phase: Dictionary = {}
var phase_name_label: Label
var phase_sub_label: Label
var xp_bar: ProgressBar
var coins_sub_label: Label
var details_panel: PanelContainer
var details_label: Label
var details_button: Button
var skills_panel: PanelContainer
var message_panel: PanelContainer
var target_panel: PanelContainer
var route_panel: PanelContainer
var hud_pills: Array = []
var hud_buttons: Array = []
# Pacote 1: mecanicas ativas, eventos e juice.
var banner_panel: PanelContainer
var banner_title: Label
var banner_detail: Label
var banner_tween: Tween
var eclipse_dim: ColorRect
var fever_border: PanelContainer
var event_scheduler: Mechanics.EventScheduler
var current_event := ""
var giant_timer := -1.0
var gust_clock := 0.0
var gust_direction := 1.0
var rain_clock := 0.0
var rain_coins: Array[Dictionary] = []
var bonus_seq := 0
## Pacote 3: meta-progressao e mutadores ativos desta run.
var meta: MetaScript
var active_mutators: Array[String] = []
var mutator_panel: PanelContainer
var mutator_label: Label
var _meta_run_recorded := false
var _meta_partial_recorded := false
var new_unlocks_run: Array[String] = []
## Pacote 3.5: bonus da arvore, conquistas da run e toast.
var tree_bonus: Dictionary = ProgressRules.bonuses_for([])
var new_achievements_run: Array[String] = []
var achievement_toast: PanelContainer
var achievement_toast_title: Label
var achievement_toast_detail: Label
var achievement_medal: Control
var _toast_queue: Array[String] = []
var _toast_busy := false
var weak_timer := 0.0
var weak_target_id := -1
var weak_until := 0.0
var weak_marker: MeshInstance3D
var seen_hints: Dictionary = {}
var mouse_was_pressed := false
var trail_ghosts: Array[Dictionary] = []
var mechanics_rng := RandomNumberGenerator.new()
# Pacote 2: cartas novas (regras em run_build, efeitos aqui).
var freeze_timer := 0.0 # Congelar o tempo: relogio da onda parado
var _music_intensity := -1.0 # Pacote 2: camada percussiva da musica
var magnet_sound_clock := 0.0
const FREE_TURN_DURATION := 0.14 # giro gratis (Mao dupla/Bomba) mais rapido
const BOMB_MAX_CHAIN := 3 # guarda anti-loop da cadeia de explosoes
const RAIN_COIN_CAP := 9 # teto de moedas no campo (evento + carta)

const SPAWN_POINTS := [
    Vector2(-4.4, -2.0), Vector2(-3.1, 1.7),
    Vector2(-1.7, -2.3), Vector2(1.2, 1.9),
    Vector2(3.1, -2.1), Vector2(4.45, 1.5),
    Vector2(-4.2, 0.0), Vector2(3.4, 0.2),
    Vector2(-0.8, 0.75), Vector2(1.15, -0.75),
    Vector2(-2.35, -0.55), Vector2(2.0, 0.9)
]

func _ready() -> void:
    progress = get_node("/root/KubeSession") as ProgressScript
    challenge = get_node("/root/KubeChallenge") as ChallengeScript
    journal = get_node("/root/KubeJournal") as JournalScript
    history = get_node("/root/KubeHistory") as HistoryScript
    meta = get_node_or_null("/root/KubeMeta") as MetaScript
    active_mutators = challenge.active_mutators.duplicate()
    phase = PhaseCatalog.selected()
    var audio := get_node("/root/KubeAudio")
    audio.set_theme(String(phase.get("id", "jardim")))
    audio.set_intensity(0.0)
    _build_light_and_camera()
    _build_hud()
    build = Build.new()
    director = WaveRules.new(build)
    workshop = Workshop.new()
    routes = RouteService.new()
    fever = FeverEngine.new()
    slime_team = SlimeTeam.new()
    var saved_colors: Variant = progress.data["settings"].get("slime_colors", [0, 1, 2])
    if saved_colors is Array:
        slime_team.saved_colors = saved_colors.duplicate()
    slime_layer = SlimeLayer.new()
    slime_layer.name = "SlimeLayer"
    add_child(slime_layer)
    slime_layer.juice = juice
    slime_layer.camera = camera
    slime_layer.on_eat = _slime_eat
    slime_layer.on_assemble_turn = _slime_assemble_turn
    slime_layer.on_event = _slime_event
    slime_layer.setup(slime_team)
    camera_home = camera.position
    restart_run()

func _sound(kind: String) -> void:
    get_node("/root/KubeAudio").play_sfx(kind)

func _screen_pos(world: Vector3) -> Vector2:
    return camera.unproject_position(world) if camera != null else Vector2(640, 360)

func _coin_pill_center() -> Vector2:
    if bank_label != null:
        return bank_label.get_global_rect().get_center()
    return Vector2(560, 36)

## Moeda chegou na pilula: tilintar subindo + pilula pulando.
func _on_coin_arrived(index: int, _total: int) -> void:
    get_node("/root/KubeAudio").play_coin_tink(index)
    coin_pulse = 1.0

func _on_card_arrived() -> void:
    coin_pulse = maxf(coin_pulse, 0.7)
    if skills_panel != null and skills_panel.visible:
        skills_panel.pivot_offset = skills_panel.size * 0.5
        var tween := create_tween()
        tween.tween_property(skills_panel, "scale", Vector2.ONE * 1.12, 0.09)
        tween.tween_property(skills_panel, "scale", Vector2.ONE, 0.22) \
            .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _spark(world: Vector3, kind: String, caption: String = "") -> void:
    if camera != null and effects != null:
        effects.burst(camera.unproject_position(world), kind, caption)

func _shake(strength: float = 1.0) -> void:
    if bool(progress.data["settings"].get("screen_shake", false)):
        shake_timer = shake_duration
        shake_strength = strength

func _shake_enabled() -> bool:
    return bool(progress.data["settings"].get("screen_shake", false))

func _reduced_particles() -> bool:
    return effects != null and effects.reduced()

func _show_banner(title: String, detail: String = "", seconds: float = 2.4) -> void:
    if banner_panel == null:
        return
    banner_title.text = title
    banner_detail.text = detail
    banner_detail.visible = not detail.is_empty()
    banner_panel.visible = true
    banner_panel.modulate.a = 1.0
    banner_panel.pivot_offset = Vector2(255, 36)
    if banner_tween != null and banner_tween.is_valid():
        banner_tween.kill()
    banner_panel.scale = Vector2(0.58, 0.58)
    banner_panel.rotation = -0.035
    banner_tween = create_tween().set_parallel(true)
    banner_tween.tween_property(banner_panel, "scale", Vector2.ONE, 0.46) \
        .set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    banner_tween.tween_property(banner_panel, "rotation", 0.0, 0.46) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    banner_tween.chain()
    banner_tween.tween_interval(seconds)
    banner_tween.tween_property(banner_panel, "modulate:a", 0.0, 0.45)
    banner_tween.tween_callback(func() -> void: banner_panel.visible = false)

func _hint(key: String, text: String) -> void:
    if seen_hints.has(key):
        return
    seen_hints[key] = true
    message_label.text = "💡 " + text
    _sound("tap")

func _wave_banner() -> void:
    var wave_number := director.wave_index + 1
    if wave_number == 5:
        _show_banner("⚔ MINI-CHEFE!", "Onda 5/10 · Resolva a Elite 3×3 para abrir o Ato 2.")
    elif wave_number == 10:
        _show_banner("⚔ CHEFE FINAL!", "Onda 10/10 · Titã 5×5 e Elite 3×3: resolva os dois!")
    elif not current_event.is_empty():
        var info: Dictionary = Mechanics.EVENT_INFO[current_event]
        _show_banner("✦ " + String(info["title"]),
            "Onda %d/10 · %s" % [wave_number, String(info["detail"])])
    elif wave_number == 6:
        _show_banner("ATO 2 — ONDA 6/10", "Pressão total: cubos grandes se dividem ao resolver!")
    else:
        _show_banner("ONDA %d/10" % wave_number,
            "Ato 1 · Conheça os cubos do Jardim." if wave_number <= 4 else "Ato 2 · Segure a estabilidade!")

func _start_wave_effects() -> void:
    current_event = event_scheduler.event_for(director.wave_index) \
        if event_scheduler != null else ""
    if eclipse_dim != null:
        eclipse_dim.visible = current_event == "eclipse"
    gust_clock = 0.0
    gust_direction = 1.0 if mechanics_rng.randf() < 0.5 else -1.0
    rain_clock = 0.0
    giant_timer = 2.5 if current_event == "gigante" else -1.0
    weak_timer = 6.0
    freeze_timer = 0.0
    if build != null:
        build.refill_mirror_charges() # Espelho: cargas renovam a cada onda
    _clear_weak_point()
    _wave_banner()
    if not current_event.is_empty():
        _sound("event")

func _clear_weak_point() -> void:
    weak_target_id = -1
    if weak_marker != null and is_instance_valid(weak_marker):
        weak_marker.queue_free()
    weak_marker = null

func _credit_bonus(amount: int, id_base: int) -> bool:
    bonus_seq += 1
    var bonus_id := id_base + bonus_seq
    if progress.credit_cube(bonus_id, amount):
        director.wallet.coins += amount
        return true
    pending_credits[bonus_id] = amount
    message_label.text = "Falha ao salvar +%d moedas. Use 'Tentar salvar'." % amount
    return false

func _weak_coins() -> int:
    return Mechanics.WEAK_POINT_COINS \
        + int(tree_bonus.get("weak_coins_bonus", 0))


func _collect_weak_point() -> void:
    if weak_target_id < 0 or not actors.has(weak_target_id):
        return
    var item: Dictionary = actors[weak_target_id]
    var root: Node3D = item["root"]
    _clear_weak_point()
    weak_timer = 0.0
    if _credit_bonus(_weak_coins(), 6000):
        _slime_gain(slime_team.on_weak_point())
        _sound("weak_point")
        _spark(root.position + Vector3(0, 1.2, 0), "coins")
        if juice != null:
            juice.floating_text(_screen_pos(root.position + Vector3(0, 1.2, 0)),
                "+%d" % _weak_coins(), 58)
        message_label.text = "Ponto fraco atingido! +%d moedas." % _weak_coins()
        _fly_coins(root.position, DopamineRules.scaled_count(6, _reduced_particles(), 2))
    _update_hud()

## Moedas em arco ate a pilula (juice): cada chegada tilinta e faz
## a pilula pular; o contador persegue o saldo salvo animado.
func _fly_coins(world: Vector3, count: int = 6) -> void:
    if juice == null or camera == null:
        return
    juice.fly_coins(_screen_pos(world + Vector3(0, 0.8, 0)),
        _coin_pill_center(), count)

## Moeda coletavel (+5). Sem origem: posicao aleatoria (evento Chuva).
## Com origem: nasce ao redor do cubo resolvido (carta Chuva de moedas).
func _spawn_rain_coin(origin: Variant = null) -> void:
    var root := Node3D.new()
    root.name = "RainCoin"
    var point := Vector2(mechanics_rng.randf_range(-4.2, 4.2),
        mechanics_rng.randf_range(-2.1, 2.1))
    if origin is Vector3:
        point = Mechanics.clamp_field(Vector2(
            origin.x + mechanics_rng.randf_range(-0.85, 0.85),
            origin.z + mechanics_rng.randf_range(-0.6, 0.6)))
    root.position = Vector3(point.x, 2.4, point.y)
    add_child(root)
    var disc := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.27
    mesh.height = 0.54
    disc.mesh = mesh
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color("#ffc93f")
    material.emission_enabled = true
    material.emission = Color("#ff9d2e")
    material.emission_energy_multiplier = 0.7
    disc.material_override = material
    disc.rotation_degrees = Vector3(-38, 0, 0)
    var coin_ring := MeshInstance3D.new()
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 0.30
    ring_mesh.outer_radius = 0.37
    coin_ring.mesh = ring_mesh
    coin_ring.rotation_degrees = Vector3(52, 0, 0)
    coin_ring.material_override = material
    root.add_child(coin_ring)
    root.add_child(disc)
    var sign := Label3D.new()
    sign.text = "+%d" % Mechanics.RAIN_COIN_VALUE
    sign.font_size = 30
    sign.pixel_size = 0.007
    sign.position = Vector3(0, 0.42, 0)
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sign.modulate = Color("#ffe9a8")
    sign.outline_modulate = Color("#5a3a08")
    sign.outline_size = 7
    root.add_child(sign)
    rain_coins.append({"root": root, "age": 0.0})

func _clear_rain_coins() -> void:
    for coin in rain_coins:
        var root: Node3D = coin["root"]
        if is_instance_valid(root):
            root.queue_free()
    rain_coins.clear()

func _tick_mechanics(delta: float, ground: Variant) -> void:
    var cursor := Vector2(999, 999)
    if ground is Vector3:
        cursor = Vector2(ground.x, ground.z)
    # Fugitivo + escudo + rastro.
    for id in actors.keys():
        var item: Dictionary = actors[id]
        if bool(item.get("eaten", false)):
            continue
        var root: Node3D = item["root"]
        var kind: String = String(item["kind"])
        if item.has("shield"):
            var shield: Mechanics.Shield = item["shield"]
            if shield.tick(delta):
                _refresh_shield_visual(item)
                message_label.text = "O escudo do Blindado regenerou!"
        if Mechanics.fugitive_active(kind, director.wave_index) \
                and not bool(item["awarded"]):
            var locked: bool = animation_clock < float(item.get("locked_until", 0.0))
            if not locked:
                var pos := Vector2(root.position.x, root.position.z)
                var next := Mechanics.fugitive_step(pos, cursor, delta)
                root.position.x = next.x
                root.position.z = next.y
                item["home"] = next
                root.rotation.y = sin(animation_clock * 9.0 + float(id)) * 0.16
                item["trail_clock"] = float(item.get("trail_clock", 0.0)) + delta
                if float(item["trail_clock"]) >= 0.055 and not _reduced_particles():
                    item["trail_clock"] = 0.0
                    _spawn_trail_ghost(root.position)
            else:
                root.rotation.y = 0.0
    # Ima de cubos (Pacote 2): cubos proximos deslizam ate o cursor.
    # Nao arrasta resolvido/premiado, cubo girando nem o Dourado travado;
    # para a 0.55 do cursor (sem orbitar) e nunca sai do campo. Contra o
    # Fugitivo o puxao disputa com a fuga: rank 3 quase cancela, sem travar.
    magnet_sound_clock = maxf(0.0, magnet_sound_clock - delta)
    if build != null and build.magnet_strength() > 0.0 and ground is Vector3:
        var pulled := false
        for id in actors.keys():
            var item: Dictionary = actors[id]
            var cube: CubeBase = item["cube"]
            if bool(item["awarded"]) or bool(item.get("eaten", false)) \
                    or cube.is_solved() or cube.movement_busy:
                continue
            if animation_clock < float(item.get("locked_until", 0.0)):
                continue
            var root: Node3D = item["root"]
            var pos := Vector2(root.position.x, root.position.z)
            var distance := pos.distance_to(cursor)
            if distance <= 0.55 or distance > build.magnet_radius():
                continue
            var step := minf(build.magnet_strength() * delta, distance - 0.55)
            pos = Mechanics.clamp_field(pos + (cursor - pos).normalized() * step)
            root.position.x = pos.x
            root.position.z = pos.y
            item["home"] = pos
            pulled = true
        if pulled and magnet_sound_clock <= 0.0:
            magnet_sound_clock = 1.5
            _sound("magnet")
            if not _reduced_particles():
                _spark(Vector3(cursor.x, 0.6, cursor.y), "turn")
    for i in range(trail_ghosts.size() - 1, -1, -1):
        var ghost: Dictionary = trail_ghosts[i]
        ghost["age"] = float(ghost["age"]) + delta
        var node: MeshInstance3D = ghost["node"]
        if float(ghost["age"]) >= 0.85 or not is_instance_valid(node):
            if is_instance_valid(node):
                node.queue_free()
            trail_ghosts.remove_at(i)
        else:
            var fade := 1.0 - float(ghost["age"]) / 0.85
            node.scale = Vector3.ONE * (0.55 + 0.3 * (1.0 - fade))
            var mat := node.material_override as StandardMaterial3D
            if mat != null:
                mat.albedo_color.a = 0.58 * fade
    # Eventos de onda.
    if current_event == "ventania":
        gust_clock += delta
        var cycle := fmod(gust_clock, Mechanics.GUST_INTERVAL)
        if cycle < Mechanics.GUST_SECONDS:
            for id in actors.keys():
                var item: Dictionary = actors[id]
                if bool(item.get("eaten", false)):
                    continue
                var root: Node3D = item["root"]
                var pos := Vector2(root.position.x, root.position.z)
                pos.x += gust_direction * Mechanics.GUST_SPEED * delta
                pos = Mechanics.clamp_field(pos)
                root.position.x = pos.x
                root.position.z = pos.y
                item["home"] = pos
            if not _reduced_particles() and randf() < delta * 7.0:
                _spark(Vector3(randf_range(-4, 4), 0.7, randf_range(-2, 2)), "turn")
        elif cycle < Mechanics.GUST_SECONDS + delta:
            gust_direction = -gust_direction
            message_label.text = "💨 A ventania mudou de direção!"
    elif current_event == "chuva_moedas":
        rain_clock += delta
        if rain_clock >= 2.2 and rain_coins.size() < 6:
            rain_clock = 0.0
            _spawn_rain_coin()
    if giant_timer > 0.0:
        giant_timer -= delta
        if giant_timer <= 0.0:
            giant_timer = -1.0
            var ticket: Dictionary = director.add_dynamic_actor("master4")
            if not ticket.is_empty():
                _spawn_actor(ticket, Vector2(0, 0), {"giant": true})
                _shake()
    for i in range(rain_coins.size() - 1, -1, -1):
        var coin: Dictionary = rain_coins[i]
        coin["age"] = float(coin["age"]) + delta
        var root: Node3D = coin["root"]
        var age := float(coin["age"])
        if age >= 6.0:
            root.queue_free()
            rain_coins.remove_at(i)
        else:
            root.position.y = maxf(0.38, 2.4 - age * 2.6) \
                + (sin(age * 7.0) * 0.05 if age > 0.8 else 0.0)
            root.rotation.y = sin(age * 3.2) * 0.35
    # Ponto fraco periodico a partir da onda 4.
    if director.wave_index >= Mechanics.WEAK_POINT_FROM_WAVE:
        if weak_target_id >= 0:
            if animation_clock >= weak_until or not actors.has(weak_target_id):
                _clear_weak_point()
                weak_timer = 0.0
            elif weak_marker != null and is_instance_valid(weak_marker):
                var pulse := 1.0 + sin(animation_clock * 10.0) * 0.28
                weak_marker.scale = Vector3.ONE * pulse
        else:
            weak_timer += delta
            if weak_timer >= Mechanics.WEAK_POINT_INTERVAL and not actors.is_empty():
                var ids: Array = actors.keys()
                weak_target_id = int(ids[mechanics_rng.randi_range(0, ids.size() - 1)])
                weak_until = animation_clock + Mechanics.WEAK_POINT_WINDOW
                var item: Dictionary = actors[weak_target_id]
                var cube: CubeBase = item["cube"]
                weak_marker = MeshInstance3D.new()
                weak_marker.name = "WeakPoint"
                var mesh := SphereMesh.new()
                mesh.radius = 0.21
                mesh.height = 0.42
                weak_marker.mesh = mesh
                var material := StandardMaterial3D.new()
                material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
                material.albedo_color = Color("#ffdf4d")
                material.emission_enabled = true
                material.emission = Color("#ffb52e")
                material.emission_energy_multiplier = 1.4
                weak_marker.material_override = material
                weak_marker.position = Vector3(0.55, cube.position.y + 0.72, 0.35)
                (item["root"] as Node3D).add_child(weak_marker)
                _hint("ponto_fraco",
                    "Ponto fraco brilhando! Clique no cubo marcado: +%d moedas." \
                    % _weak_coins())

func _spawn_trail_ghost(at: Vector3) -> void:
    if trail_ghosts.size() >= 30:
        var oldest: Dictionary = trail_ghosts.pop_front()
        if is_instance_valid(oldest["node"]):
            (oldest["node"] as Node).queue_free()
    if juice != null:
        juice.trail_spark(_screen_pos(at + Vector3(0, 0.7, 0)))
    var ghost := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.70
    mesh.height = 1.40
    ghost.mesh = mesh
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(1.0, 0.78, 0.18, 0.58)
    ghost.material_override = material
    ghost.position = at + Vector3(0, 0.62, 0)
    ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(ghost)
    trail_ghosts.append({"node": ghost, "age": 0.0})

func _refresh_shield_visual(item: Dictionary) -> void:
    if not item.has("shield"):
        return
    var shield: Mechanics.Shield = item["shield"]
    var dome: MeshInstance3D = item.get("shield_node")
    if dome != null and is_instance_valid(dome):
        dome.visible = not shield.broken
    var rim: MeshInstance3D = item.get("shield_rim")
    if rim != null and is_instance_valid(rim):
        rim.visible = not shield.broken
        var mat := dome.material_override as StandardMaterial3D
        if mat != null:
            mat.albedo_color.a = 0.36 - 0.06 * shield.cracks
    var cracks: Array = item.get("crack_nodes", [])
    for i in range(cracks.size()):
        var crack: MeshInstance3D = cracks[i]
        if is_instance_valid(crack):
            crack.visible = not shield.broken and i < shield.cracks
    # Pips do escudo: 3 esferas acesas = cliques que faltam.
    var pips: Array = item.get("shield_pips", [])
    for i in range(pips.size()):
        var pip: MeshInstance3D = pips[i]
        if is_instance_valid(pip):
            pip.visible = not shield.broken and i >= shield.cracks

func _needs_click_action(id: int) -> bool:
    if not actors.has(id):
        return false
    var item: Dictionary = actors[id]
    var kind: String = String(item["kind"])
    if Mechanics.shield_active(kind, director.wave_index) and item.has("shield"):
        return not (item["shield"] as Mechanics.Shield).broken
    if Mechanics.fugitive_active(kind, director.wave_index):
        return animation_clock >= float(item.get("locked_until", 0.0))
    return false

func _build_phase_backdrop() -> void:
    var backdrop := MeshInstance3D.new()
    backdrop.name = "PhaseBackground_" + String(phase.get("id", "jardim"))
    var view := get_viewport().get_visible_rect().size
    var aspect := view.x / view.y if view.y > 0.0 else 16.0 / 9.0
    var quad := QuadMesh.new()
    # Leve overscan para o tremor de câmera nunca revelar a borda.
    quad.size = Vector2(camera.size * aspect * 1.04, camera.size * 1.04)
    backdrop.mesh = quad
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_texture = PhaseCatalog.texture_for(String(phase.get("id", "jardim")))
    var dim := float(phase.get("dim", 1.0))
    material.albedo_color = Color(dim, dim, dim)
    backdrop.material_override = material
    backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(backdrop)
    var basis := camera.global_transform.basis
    backdrop.global_transform = Transform3D(basis,
        camera.position - basis.z * 18.0)

func _build_light_and_camera() -> void:
    var world := WorldEnvironment.new()
    world.name = "SoftDaylight"
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(String(phase.get("bg_color", "#a4cd8c")))
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(String(phase.get("ambient_color", "#eef5e8")))
    env.ambient_light_energy = float(phase.get("ambient_energy", 0.85))
    world.environment = env
    add_child(world)
    var light := DirectionalLight3D.new()
    light.name = "SunnySoftLight"
    light.rotation_degrees = Vector3(-61, -32, 0)
    light.light_color = Color(String(phase.get("light_color", "#ffffff")))
    light.light_energy = float(phase.get("light_energy", 1.05))
    light.shadow_enabled = true
    add_child(light)
    camera = Camera3D.new()
    camera.name = "FixedTopDown"
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 8.3
    camera.position = Vector3(2.6, 11.5, 3.5)
    add_child(camera)
    camera.look_at(Vector3(0.0, 0.15, 0.0), Vector3.UP)
    camera.current = true
    _build_phase_backdrop()


func _add_label(parent: Node, value: String, size: int = 18) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", size)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(label)
    return label

func _pill(parent: Node, min_width: float) -> VBoxContainer:
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(min_width, 56)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(panel)
    hud_pills.append(panel)
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 3)
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(box)
    return box

func _hud_button(parent: Node, icon: String, tip: String, variant: String) -> Button:
    var btn := Button.new()
    btn.text = icon
    btn.tooltip_text = tip
    btn.set_meta("arcade_variant", variant)
    btn.set_meta("compact", true)
    btn.custom_minimum_size = Vector2(46, 46)
    parent.add_child(btn)
    hud_buttons.append(btn)
    return btn

func _thin_bar(parent: Node, bar_name: String, height: float) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.name = bar_name
    bar.custom_minimum_size.y = height
    bar.show_percentage = false
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(bar)
    return bar

func _build_hud() -> void:
    var overlay := CanvasLayer.new()
    overlay.name = "C5Overlay"
    add_child(overlay)
    # HUD enxuta no topo: pílulas ícone+número, campo inteiro livre pros cubos.
    hud_panel = HBoxContainer.new()
    hud_panel.name = "WaveHUD"
    hud_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
    hud_panel.offset_left = 10
    hud_panel.offset_top = 8
    hud_panel.offset_right = -10
    hud_panel.offset_bottom = 68
    hud_panel.add_theme_constant_override("separation", 8)
    hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(hud_panel)

    var wave_box := _pill(hud_panel, 172)
    var wave_head := HBoxContainer.new()
    wave_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
    wave_box.add_child(wave_head)
    wave_label = _add_label(wave_head, "⚑ ONDA 1/10", 16)
    wave_label.name = "Counter"
    wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    time_label = _add_label(wave_head, "⏱ 45s", 16)
    time_label.name = "HudTime"
    time_bar = _thin_bar(wave_box, "TimeBar", 6)
    wave_bar = _thin_bar(wave_box, "WaveBar", 4)

    var stability_box := _pill(hud_panel, 150)
    stability_label = _add_label(stability_box, "♥ 100/100", 16)
    stability_label.name = "Counter"
    stability_bar = _thin_bar(stability_box, "StabilityBar", 7)

    fever_frame = PanelContainer.new()
    fever_frame.name = "ComboFever"
    fever_frame.custom_minimum_size = Vector2(178, 56)
    fever_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_panel.add_child(fever_frame)
    var fever_content := VBoxContainer.new()
    fever_content.add_theme_constant_override("separation", 3)
    fever_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fever_frame.add_child(fever_content)
    var fever_top := HBoxContainer.new()
    fever_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fever_content.add_child(fever_top)
    fever_label = _add_label(fever_top, "◆ COMBO x0", 16)
    fever_label.name = "Counter"
    fever_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    fever_hint = _add_label(fever_top, "0/4 FEVER", 12)
    fever_hint.name = "Muted"
    fever_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    fever_bar = _thin_bar(fever_content, "FeverMeter", 7)
    fever_bar.min_value = 0
    fever_bar.max_value = 4

    var coins_box := _pill(hud_panel, 168)
    coins_panel = coins_box.get_parent() as PanelContainer
    bank_label = _add_label(coins_box, "✦ 0 MOEDAS", 16)
    bank_label.name = "Counter"
    coins_sub_label = _add_label(coins_box, "0 livres p/ oficina", 12)
    coins_sub_label.name = "Muted"

    var xp_box := _pill(hud_panel, 138)
    stats_label = _add_label(xp_box, "◆ NV 1 · XP 0", 16)
    stats_label.name = "Counter"
    xp_bar = _thin_bar(xp_box, "XpBar", 7)

    var phase_box := _pill(hud_panel, 164)
    var short_names := {"jardim": "JARDIM", "oficina": "OFICINA", "crepusculo": "CREPÚSCULO"}
    phase_name_label = _add_label(phase_box, "◆ FASE %d · %s" % [
        int(phase.get("number", 1)),
        String(short_names.get(String(phase.get("id", "jardim")), "JARDIM"))], 15)
    phase_name_label.name = "Title"
    phase_sub_label = _add_label(phase_box, String(phase.get("name", "Jardim Vivo")), 12)
    phase_sub_label.name = "Muted"

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_panel.add_child(spacer)

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 6)
    actions.alignment = BoxContainer.ALIGNMENT_CENTER
    hud_panel.add_child(actions)
    details_button = _hud_button(actions, "ⓘ", "Detalhes da partida", "gold")
    details_button.name = "DetailsAction"
    details_button.pressed.connect(_toggle_details)
    pause_button = _hud_button(actions, "⏸", "Pausar", "blue")
    pause_button.name = "PauseAction"
    pause_button.pressed.connect(_toggle_pause)
    var reset_button := _hud_button(actions, "↻", "Reiniciar partida", "red")
    reset_button.name = "RestartAction"
    reset_button.pressed.connect(restart_run)
    var back_button := _hud_button(actions, "⌂", "Voltar ao menu", "teal")
    back_button.name = "MenuAction"
    back_button.pressed.connect(_request_exit)

    # Detalhe atrás do ⓘ: nada some do jogo, só sai da tela principal.
    details_panel = PanelContainer.new()
    details_panel.name = "DetailsPanel"
    details_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    details_panel.offset_left = -432
    details_panel.offset_top = 74
    details_panel.offset_right = -10
    details_panel.offset_bottom = 74
    details_panel.visible = false
    overlay.add_child(details_panel)
    var details_box := VBoxContainer.new()
    details_box.add_theme_constant_override("separation", 6)
    details_panel.add_child(details_box)
    title_label = _add_label(details_box, "◈ KUBROGUE — DETALHES", 18)
    title_label.name = "Title"
    mode_label = _add_label(details_box, "MODO NORMAL", 13)
    mode_label.name = "Muted"
    mode_label.autowrap_mode = TextServer.AUTOWRAP_WORD
    contract_label = _add_label(details_box, "◆ CONTRATOS 0/3", 14)
    contract_label.name = "Counter"
    contract_label.autowrap_mode = TextServer.AUTOWRAP_WORD
    details_label = _add_label(details_box, "", 13)
    details_label.autowrap_mode = TextServer.AUTOWRAP_WORD

    # Rota ativa: chip discreto logo abaixo da HUD.
    route_panel = PanelContainer.new()
    route_panel.name = "RouteChip"
    route_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
    route_panel.offset_left = -190
    route_panel.offset_top = 74
    route_panel.offset_right = 190
    route_panel.offset_bottom = 74
    route_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    route_panel.visible = false
    overlay.add_child(route_panel)
    hud_pills.append(route_panel)
    route_status = _add_label(route_panel, "", 13)
    route_status.name = "Counter"
    route_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    # Pacote 3: mutadores ativos visiveis o tempo todo.
    mutator_panel = PanelContainer.new()
    mutator_panel.name = "MutatorChip"
    mutator_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
    mutator_panel.offset_left = 10
    mutator_panel.offset_top = 74
    mutator_panel.offset_right = 10
    mutator_panel.offset_bottom = 74
    mutator_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    mutator_panel.visible = false
    overlay.add_child(mutator_panel)
    hud_pills.append(mutator_panel)
    mutator_label = _add_label(mutator_panel, "", 14)
    mutator_label.name = "Counter"

    # Habilidades ativas: ícones compactos no canto inferior esquerdo.
    skills_panel = PanelContainer.new()
    skills_panel.name = "SkillsPanel"
    skills_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    skills_panel.offset_left = 10
    skills_panel.offset_top = -92
    skills_panel.offset_right = 10
    skills_panel.offset_bottom = -10
    skills_panel.visible = false
    overlay.add_child(skills_panel)
    hud_pills.append(skills_panel)
    skill_slots = GridContainer.new()
    skill_slots.name = "ActiveSkillIcons"
    skill_slots.columns = 10 # ate 10 escolhas/run = 10 cartas ativas (Pacote 2)
    skill_slots.add_theme_constant_override("h_separation", 6)
    skill_slots.add_theme_constant_override("v_separation", 6)
    skills_panel.add_child(skill_slots)
    skill_info_label = _add_label(overlay, "", 13)
    skill_info_label.name = "SkillInfo"
    skill_info_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    skill_info_label.offset_left = 14
    skill_info_label.offset_top = -126
    skill_info_label.offset_right = 430
    skill_info_label.offset_bottom = -96
    skill_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
    skill_info_label.visible = false

    # Alvo em foco e mensagens: chips discretos embaixo, sem painel lateral.
    target_panel = PanelContainer.new()
    target_panel.name = "TargetChip"
    target_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    target_panel.offset_left = -170
    target_panel.offset_top = -96
    target_panel.offset_right = 170
    target_panel.offset_bottom = -96
    target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    target_panel.visible = false
    overlay.add_child(target_panel)
    hud_pills.append(target_panel)
    target_label = _add_label(target_panel, "", 14)
    target_label.name = "Counter"
    target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    message_panel = PanelContainer.new()
    message_panel.name = "MessageToast"
    message_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    message_panel.offset_left = -300
    message_panel.offset_top = -54
    message_panel.offset_right = 300
    message_panel.offset_bottom = -10
    message_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(message_panel)
    hud_pills.append(message_panel)
    message_label = _add_label(message_panel, "Resolva os cubos antes do tempo!", 14)
    message_label.name = "Muted"
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD

    retry_button = Button.new()
    retry_button.text = "TENTAR SALVAR MOEDAS"
    retry_button.name = "RetrySave"
    retry_button.set_meta("arcade_variant", "gold")
    retry_button.set_meta("compact", true)
    retry_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    retry_button.offset_left = -250
    retry_button.offset_top = -58
    retry_button.offset_right = -10
    retry_button.offset_bottom = -10
    retry_button.visible = false
    retry_button.pressed.connect(_retry_credits)
    overlay.add_child(retry_button)

    exit_dialog = ConfirmationDialog.new()
    exit_dialog.title = "Sair da partida"
    exit_dialog.dialog_text = "Voltar à hub? Moedas confirmadas já foram salvas; XP e cartas são temporários."
    exit_dialog.confirmed.connect(_return_hub)
    exit_dialog.canceled.connect(_cancel_exit)
    add_child(exit_dialog)

    var dim := ColorRect.new()
    result_dim = dim
    dim.name = "ResultDim"
    dim.color = Color(0.08, 0.14, 0.16, 0.55)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    overlay.add_child(dim)
    var center := CenterContainer.new()
    center.name = "WaveSummaryCenter"
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(center)
    summary_panel = PanelContainer.new()
    summary_panel.custom_minimum_size = Vector2(430, 0)
    summary_panel.mouse_filter = Control.MOUSE_FILTER_STOP
    center.add_child(summary_panel)
    var text_box := VBoxContainer.new()
    text_box.add_theme_constant_override("separation", 12)
    summary_panel.add_child(text_box)
    summary_title = _add_label(text_box, "", 24)
    medal_panel = PanelContainer.new()
    medal_panel.name = "FinalMedal"
    medal_panel.visible = false
    text_box.add_child(medal_panel)
    var trophy := VBoxContainer.new()
    trophy.add_theme_constant_override("separation",6)
    medal_panel.add_child(trophy)
    medal_label = _add_label(trophy,"",21)
    medal_label.name = "Title"
    medal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    medal_details = _add_label(trophy,"",14)
    medal_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    summary_body = _add_label(text_box, "", 16)
    summary_body.autowrap_mode = TextServer.AUTOWRAP_WORD
    summary_button = Button.new()
    summary_button.custom_minimum_size = Vector2(220, 44)
    summary_button.pressed.connect(_continue_from_summary)
    summary_button.set_meta("arcade_variant", "teal")
    text_box.add_child(summary_button)
    workshop_button = Button.new()
    workshop_button.name = "OpenWorkshop"
    workshop_button.text = "◈  OFICINA DO CUBISTA  ·  GASTAR MOEDAS"
    workshop_button.set_meta("arcade_variant","gold")
    workshop_button.custom_minimum_size = Vector2(300,45)
    workshop_button.pressed.connect(_open_workshop)
    workshop_button.visible = false
    text_box.add_child(workshop_button)
    route_button = Button.new()
    route_button.name = "OpenRoutes"
    route_button.text = "◈  ESCOLHER ROTA"
    route_button.set_meta("arcade_variant","blue")
    route_button.custom_minimum_size = Vector2(300,44)
    route_button.pressed.connect(_open_route_offer)
    route_button.visible = false
    text_box.add_child(route_button)
    dim.visible = false
    center.visible = false
    dim.set_meta("result_center", center)
    summary_panel.set_meta("dimmer", dim)

    eclipse_dim = ColorRect.new()
    eclipse_dim.name = "EclipseDim"
    eclipse_dim.color = Color(0.05, 0.07, 0.18, 0.48)
    eclipse_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    eclipse_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    eclipse_dim.visible = false
    overlay.add_child(eclipse_dim)
    overlay.move_child(eclipse_dim, 0)
    fever_border = PanelContainer.new()
    fever_border.name = "FeverBorder"
    fever_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fever_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var border_style := StyleBoxFlat.new()
    border_style.bg_color = Color(1, 0.75, 0.2, 0.0)
    border_style.border_color = Color("#ffbe42")
    border_style.set_border_width_all(6)
    fever_border.add_theme_stylebox_override("panel", border_style)
    fever_border.visible = false
    overlay.add_child(fever_border)
    banner_panel = PanelContainer.new()
    banner_panel.name = "WaveBanner"
    banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
    banner_panel.offset_left = -255
    banner_panel.offset_top = 86
    banner_panel.offset_right = 255
    banner_panel.offset_bottom = 86
    banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    banner_panel.visible = false
    overlay.add_child(banner_panel)
    hud_pills.append(banner_panel)
    var banner_box := VBoxContainer.new()
    banner_box.add_theme_constant_override("separation", 2)
    banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    banner_panel.add_child(banner_box)
    banner_title = _add_label(banner_box, "", 25)
    banner_title.name = "Title"
    banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    banner_detail = _add_label(banner_box, "", 14)
    banner_detail.name = "Muted"
    banner_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _build_workshop_overlay(overlay)
    _build_route_overlay(overlay)
    _build_card_overlay(overlay)
    hand = HandCursor.new()
    hand.name = "HandCursor2D"
    overlay.add_child(hand)
    effects = Feedback.new()
    effects.name = "GameFeelOverlay"
    overlay.add_child(effects)
    VisualTheme.apply(overlay)
    # Pacote Dopamina por cima de tudo (sem capturar clique): a
    # explosao, as moedas e o fogo do Fever sao a camada da festa.
    # Depois do VisualTheme para o tema nao repintar os textos dela.
    juice = Juice.new()
    juice.name = "DopamineJuice"
    overlay.add_child(juice)
    # Pacote 3.5: toast de conquista (canto superior direito, entra
    # elastico, nao captura clique nem trava a partida).
    achievement_toast = PanelContainer.new()
    achievement_toast.name = "AchievementToast"
    achievement_toast.custom_minimum_size = Vector2(330, 84)
    achievement_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var toast_style := StyleBoxFlat.new()
    toast_style.bg_color = Color(1.0, 0.98, 0.90, 0.97)
    toast_style.border_color = Color("#ffb703")
    toast_style.set_border_width_all(3)
    toast_style.border_width_bottom = 6
    toast_style.set_corner_radius_all(20)
    toast_style.content_margin_left = 14
    toast_style.content_margin_right = 16
    toast_style.content_margin_top = 10
    toast_style.content_margin_bottom = 10
    toast_style.shadow_color = Color(0.2, 0.14, 0.02, 0.35)
    toast_style.shadow_size = 8
    toast_style.shadow_offset = Vector2(0, 4)
    achievement_toast.add_theme_stylebox_override("panel", toast_style)
    var toast_row := HBoxContainer.new()
    toast_row.add_theme_constant_override("separation", 10)
    toast_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    achievement_toast.add_child(toast_row)
    achievement_medal = ProgressWidgets.MedalIcon.new()
    achievement_medal.name = "AchievementMedal"
    achievement_medal.custom_minimum_size = Vector2(56, 64)
    toast_row.add_child(achievement_medal)
    var toast_column := VBoxContainer.new()
    toast_column.add_theme_constant_override("separation", 1)
    toast_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast_row.add_child(toast_column)
    achievement_toast_title = _add_label(toast_column, "", 15)
    achievement_toast_title.name = "AchievementToastTitle"
    achievement_toast_title.add_theme_color_override(
        "font_color", Color("#b97a12"))
    achievement_toast_detail = _add_label(toast_column, "", 17)
    achievement_toast_detail.name = "AchievementToastDetail"
    achievement_toast_detail.add_theme_color_override(
        "font_color", Color("#39413a"))
    achievement_toast.visible = false
    overlay.add_child(achievement_toast)
    juice.coin_arrived.connect(_on_coin_arrived)
    juice.card_arrived.connect(_on_card_arrived)
    _apply_hud_styles()
    _style_fever_panel(false)
    get_viewport().size_changed.connect(_layout_cards)

func _pill_style() -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.985, 0.98, 0.94, 0.92)
    box.border_color = Color(0.36, 0.64, 0.55, 0.85)
    box.set_border_width_all(2)
    box.set_corner_radius_all(16)
    box.content_margin_left = 12
    box.content_margin_right = 12
    box.content_margin_top = 7
    box.content_margin_bottom = 8
    box.shadow_color = Color(0.08, 0.16, 0.13, 0.28)
    box.shadow_size = 5
    box.shadow_offset = Vector2(0, 3)
    return box

func _apply_hud_styles() -> void:
    for panel in hud_pills:
        (panel as PanelContainer).add_theme_stylebox_override("panel", _pill_style())
    if details_panel != null:
        var box := _pill_style()
        box.bg_color = Color(0.985, 0.98, 0.94, 0.97)
        box.content_margin_left = 16
        box.content_margin_right = 16
        box.content_margin_top = 12
        box.content_margin_bottom = 13
        details_panel.add_theme_stylebox_override("panel", box)
    for bar in [time_bar, wave_bar, stability_bar, xp_bar, fever_bar]:
        if bar != null:
            bar.custom_minimum_size.y = 6.0 if bar != wave_bar else 4.0
    for btn in hud_buttons:
        (btn as Button).add_theme_font_size_override("font_size", 22)
    for bar in [time_bar, wave_bar, stability_bar, xp_bar]:
        if bar != null:
            var track := StyleBoxFlat.new()
            track.bg_color = Color(0.16, 0.28, 0.22, 0.20)
            track.set_corner_radius_all(4)
            bar.add_theme_stylebox_override("background", track)
    if skill_info_label != null:
        skill_info_label.add_theme_color_override("font_color", Color("#ffffff"))
        skill_info_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
        skill_info_label.add_theme_constant_override("shadow_offset_x", 1)
        skill_info_label.add_theme_constant_override("shadow_offset_y", 1)

func _toggle_details() -> void:
    if details_panel == null:
        return
    details_panel.visible = not details_panel.visible
    _sound("tap")
    _update_hud()

func _style_fever_panel(active_now: bool) -> void:
    if fever_frame == null:
        return
    var box := StyleBoxFlat.new()
    box.bg_color = Color(1.0, 0.94, 0.75, 0.95) if active_now else Color(0.93, 0.96, 0.91, 0.92)
    box.border_color = Color("#ecb948") if active_now else Color("#8ebcad")
    box.set_border_width_all(2)
    box.set_corner_radius_all(16)
    box.content_margin_left = 12
    box.content_margin_right = 12
    box.content_margin_top = 7
    box.content_margin_bottom = 7
    box.shadow_size = 3 if active_now else 1
    box.shadow_color = Color("#a57921",0.23) if active_now else Color("#275344",0.08)
    box.shadow_offset = Vector2(0,2)
    fever_frame.add_theme_stylebox_override("panel",box)
    var bar_bg := StyleBoxFlat.new()
    bar_bg.bg_color = Color("#5c685a") if active_now else Color("#cddbd1")
    bar_bg.set_corner_radius_all(6)
    fever_bar.add_theme_stylebox_override("background",bar_bg)
    var bar_fill := StyleBoxFlat.new()
    bar_fill.bg_color = Color("#ffbe42") if active_now else Color("#64c4a3")
    bar_fill.set_corner_radius_all(6)
    fever_bar.add_theme_stylebox_override("fill",bar_fill)
    fever_label.add_theme_color_override("font_color",
        Color("#965522") if active_now else Color("#376756"))
    _fever_styled = active_now


# --- Pacote 3: mutadores e meta-progressao ---

func _has_mutator(id: String) -> bool:
    return active_mutators.has(id)

func _mutator_time_scale() -> float:
    return 0.8 if _has_mutator("relogio_apertado") else 1.0

func _refresh_slime_multipliers() -> void:
    if slime_layer != null:
        slime_layer.assemble_speed_multiplier = \
            (1.5 if _has_mutator("slimes_famintos") else 1.0) \
            * build.slime_speed_multiplier() \
            * float(tree_bonus.get("slime_assemble_mult", 1.0))
    if slime_team != null:
        slime_team.drain_multiplier = \
            (2.0 if _has_mutator("slimes_famintos") else 1.0) \
            * float(tree_bonus.get("slime_drain_mult", 1.0))
        slime_team.price_discount = \
            float(tree_bonus.get("slime_price_discount", 0.0))

func _refresh_workshop_discount() -> void:
    workshop.discount_rate = PhaseCatalog.workshop_discount(
        String(phase.get("id", "jardim"))) \
        + build.workshop_discount_bonus() \
        + float(tree_bonus.get("workshop_discount", 0.0))

## Aplica os mutadores nos sistemas da run recem-criada.
func _apply_mutators() -> void:
    # Pacote 3.5: bonus permanentes da arvore valem em toda run.
    tree_bonus = meta.tree_bonuses() if meta != null \
        else ProgressRules.bonuses_for([])
    build.offer_size = int(tree_bonus.get("offer_size", 3))
    build.rerolls_remaining += int(tree_bonus.get("extra_rerolls", 0))
    fever.duration_bonus = float(tree_bonus.get("fever_duration_bonus", 0.0))
    fever.coin_bonus_extra = float(tree_bonus.get("fever_coin_bonus", 0.0))
    # Cartas da trilha so entram no pool desbloqueadas.
    build.allowed_cards.clear()
    for card in build.CARDS:
        var card_id := String(card["id"])
        if meta == null or MetaRules.card_unlocked(card_id, meta.unlocked):
            build.allowed_cards.append(card_id)
    if meta != null and slime_team != null:
        slime_team.allowed_colors = \
            MetaRules.allowed_slime_colors(meta.unlocked)
    fever.start_at = 3 if _has_mutator("combo_selvagem") \
        else FeverEngine.START_AT
    fever.combo_window = FeverEngine.COMBO_WINDOW \
        + build.combo_window_bonus() \
        + float(tree_bonus.get("combo_window_bonus", 0.0))
    director.missed_penalty = 40 \
        if _has_mutator("estabilidade_fragil") else 25
    if _has_mutator("chuva_dourados"):
        # +2 Dourados por onda da onda 2 em diante, trocando comuns.
        for wave_index in range(1, director.waves.size()):
            var types: Array = director.waves[wave_index]["types"]
            var swapped := 0
            for slot in range(types.size()):
                if swapped >= 2:
                    break
                if String(types[slot]) in ["apprentice", "reinforced"]:
                    types[slot] = "golden"
                    swapped += 1
    _refresh_slime_multipliers()
    _refresh_workshop_discount()

func _record_meta_finish(victory: bool) -> void:
    if meta == null or _meta_run_recorded:
        return
    _meta_run_recorded = true
    _meta_partial_recorded = true
    var fresh := meta.record_run({
        "victory": victory,
        "wave": director.wave_index + 1,
        "cubes": director.wallet.solved,
        "coins": director.wallet.coins,
        "combo": best_combo_in_run,
        "fevers": fever.activations,
        "mutators": active_mutators.size(),
        "phase": String(phase.get("id", "")),
        "daily_date": challenge.active_date \
            if challenge.active_mode == "daily" else "",
    })
    for id in fresh:
        if not new_unlocks_run.has(id):
            new_unlocks_run.append(id)

func _record_meta_partial() -> void:
    if meta == null or _meta_partial_recorded or director == null:
        return
    _meta_partial_recorded = true
    var fresh := meta.record_partial(director.wallet.solved,
        director.wallet.coins, director.wave_index + 1,
        best_combo_in_run)
    for id in fresh:
        if not new_unlocks_run.has(id):
            new_unlocks_run.append(id)

## Pacote 3.5: conquistas novas viram toast elastico sem travar a
## partida (mouse ignorado, fila com temporizacao) e entram no resumo.
func _drain_achievement_toasts() -> void:
    if meta == null:
        return
    for id in meta.drain_fresh_achievements():
        if not new_achievements_run.has(id):
            new_achievements_run.append(id)
        _toast_queue.append(id)
    _next_achievement_toast()


func _next_achievement_toast() -> void:
    if _toast_busy or _toast_queue.is_empty() \
            or achievement_toast == null:
        return
    _toast_busy = true
    var id: String = _toast_queue.pop_front()
    var entry := ProgressRules.achievement_by_id(id)
    if entry.is_empty():
        _toast_busy = false
        _next_achievement_toast()
        return
    achievement_medal.setup(String(entry["tier"]), true,
        String(entry["icon"]))
    achievement_toast_title.text = "★ CONQUISTA %s" % \
        String(ProgressRules.TIER_NAMES[String(entry["tier"])]).to_upper()
    achievement_toast_detail.text = "%s  ·  +%d Estrela(s)" % [
        String(entry["name"]), ProgressRules.stars_of(entry)]
    achievement_toast.visible = true
    achievement_toast.modulate.a = 1.0
    achievement_toast.position = Vector2(1280.0, 92.0)
    _sound("achievement")
    if juice != null and not _reduced_particles():
        juice.confetti_rain(36)
        juice.explode(Vector2(1080, 140), 40, 2)
    var target_x := 1280.0 - achievement_toast.size.x - 22.0
    var tween := create_tween()
    tween.tween_property(achievement_toast, "position:x", target_x,
        0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    tween.tween_callback(func() -> void: _sound("star"))
    tween.tween_interval(2.6)
    tween.set_parallel(true)
    tween.tween_property(achievement_toast, "modulate:a", 0.0, 0.42) \
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tween.tween_property(achievement_toast, "position:x",
        target_x + 46.0, 0.42) \
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
    tween.chain()
    tween.tween_callback(func() -> void:
        achievement_toast.visible = false
        _toast_busy = false
        _next_achievement_toast())


# --- Pacote Ajudantes: slimes (regra fica aqui) ---

## Recarga de energia acordou algum slime.
func _slime_gain(woke: Array) -> void:
    for index in woke:
        _sound("slime_ready")
        _slime_heart(int(index))
        message_label.text = "O slime %s acordou! A equipe esta ativa." % \
            SlimeRules.color_name(slime_team.color_index(int(index)))

func _slime_heart(index: int) -> void:
    if juice == null or slime_layer == null:
        return
    if animation_clock - _slime_heart_clock < 0.8:
        return
    _slime_heart_clock = animation_clock
    juice.floating_text(slime_layer.slime_screen_pos(index), "♥", 40,
        Color("#ff7aa8"))

## Slime alcancou o kubo: engole. O kubo real sai do campo e fica
## dentro do corpo translucido montando; a onda so fecha quando a
## recompensa for coletada pelo clique do jogador (ou auto-coletada
## se ja estiver pronta quando o relogio zerar).
func _slime_eat(index: int, id: int) -> bool:
    if not actors.has(id):
        return false
    var item: Dictionary = actors[id]
    if bool(item["awarded"]) or bool(item.get("eaten", false)):
        return false
    var shield_broken := true
    if item.has("shield"):
        shield_broken = (item["shield"] as Mechanics.Shield).broken
    if not SlimeRules.edible(String(item["kind"]),
            bool(item.get("boss", false)), shield_broken):
        return false
    var cube: CubeBase = item["cube"]
    if cube.is_solved() or cube.movement_busy:
        return false
    item["eaten"] = true
    item["eaten_by"] = index
    var root: Node3D = item["root"]
    var slime_root: Node3D = slime_layer._visuals[index]["root"]
    root.reparent(slime_root, false)
    root.scale = Vector3.ONE * (0.22 if String(item["kind"]) == "elite" else 0.28)
    root.rotation = Vector3.ZERO
    if item.has("ring"):
        (item["ring"] as MeshInstance3D).visible = false
    if item.has("accent") and is_instance_valid(item["accent"]):
        (item["accent"] as Node3D).visible = false
    if focused_id == id:
        focused_id = -1
    if weak_target_id == id:
        _clear_weak_point()
    _sound("slime_gulp")
    _spark(slime_root.position + Vector3(0, 0.9, 0), "coins", "GLUP!")
    message_label.text = "O slime devorou o %s! Montando dentro dele..." % \
        String(director.variant_info(item["kind"])["label"])
    _update_hud()
    return true

## Um giro de montagem dentro do slime.
func _slime_assemble_turn(id: int) -> void:
    if not actors.has(id) or director.phase != WaveRules.Phase.RUNNING:
        return
    var item: Dictionary = actors[id]
    if not bool(item.get("eaten", false)):
        return
    var cube: CubeBase = item["cube"]
    if cube.movement_busy or cube.is_solved():
        return
    await cube.solve_next_move(0.22)

## Clique do jogador no slime pronto: estoura a recompensa com a
## festa completa (mesma resolucao do giro do jogador, credito unico).
func _slime_collect(index: int) -> void:
    if action_locked or slime_layer == null:
        return
    var ready := slime_layer.ready_ids(index)
    if ready.is_empty():
        return
    var id := int(ready[0])
    if not actors.has(id):
        slime_layer.remove_carried(id)
        return
    action_locked = true
    slime_layer.remove_carried(id)
    _sound("slime_gulp")
    if meta != null:
        for unlock_id in meta.record_slime_collect():
            if not new_unlocks_run.has(unlock_id):
                new_unlocks_run.append(unlock_id)
        _drain_achievement_toasts()
    await _resolve_solved_actor(id, 0)
    action_locked = false
    if pending_credits.is_empty() and director.ready_to_finish():
        _finish_wave()
    elif pending_credits.is_empty() and build.pending > 0:
        _show_cards()
    _update_hud()

func _slime_event(event: String, index: int, _cube_id: int) -> void:
    match event:
        "sleep":
            _sound("slime_sleep")
            message_label.text = "O slime %s cansou e dormiu. Resolva kubos para recarregar!" % \
                SlimeRules.color_name(slime_team.color_index(index))
        "wake":
            _sound("slime_ready")
            _slime_heart(index)
        "ready":
            _sound("slime_ready")
            _slime_heart(index)
            message_label.text = "Kubo montado dentro do slime %s! Clique nele para estourar a recompensa!" % \
                SlimeRules.color_name(slime_team.color_index(index))
        "eat":
            _slime_heart(index)


func _build_workshop_overlay(overlay: CanvasLayer) -> void:
    workshop_overlay = ColorRect.new()
    workshop_overlay.name = "WorkshopBackdrop"
    workshop_overlay.color = Color(0.07,0.14,0.16,0.72)
    workshop_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    workshop_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.add_child(workshop_overlay)
    workshop_center = CenterContainer.new()
    workshop_center.name = "WorkshopCenter"
    workshop_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    workshop_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(workshop_center)
    var panel := PanelContainer.new()
    panel.name = "WorkshopPanel"
    panel.custom_minimum_size = Vector2(726,0)
    workshop_center.add_child(panel)
    var scroll := ScrollContainer.new()
    scroll.name = "WorkshopScroll"
    scroll.custom_minimum_size = Vector2(706,628)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroll)
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation",10)
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(body)
    var heading := _add_label(body,"◈  OFICINA DO CUBISTA",24)
    heading.name = "Title"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    workshop_balance = _add_label(body,"",16)
    workshop_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var hint := _add_label(body,
        "Gaste moedas GANHAS NESTA PARTIDA. Melhorias duram até o fim da run.",13)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var cards := GridContainer.new()
    cards.name = "WorkshopUpgradeCards"
    cards.columns = 2
    cards.add_theme_constant_override("h_separation",12)
    cards.add_theme_constant_override("v_separation",12)
    body.add_child(cards)
    for data in Workshop.CATALOG:
        var id: String = String(data["id"])
        var card := PanelContainer.new()
        card.name = "Upgrade_%s" % id
        card.custom_minimum_size = Vector2(310,136)
        card.set_meta("skill_category",
            "Tempo" if id == "tempo" else ("Moedas" if id == "lucro" else "Velocidade"))
        cards.add_child(card)
        var section := VBoxContainer.new()
        section.add_theme_constant_override("separation",5)
        card.add_child(section)
        var label := _add_label(section,"%s  %s" % [String(data["icon"]),String(data["name"])],17)
        label.name = "Title"
        var effect := _add_label(section,String(data["detail"]),13)
        effect.autowrap_mode = TextServer.AUTOWRAP_WORD
        var button := Button.new()
        button.name = "Buy_%s" % id
        button.set_meta("arcade_variant","teal")
        button.custom_minimum_size = Vector2(242,39)
        button.pressed.connect(_buy_workshop_upgrade.bind(id))
        section.add_child(button)
        workshop_rows[id] = {"button":button,"card":card}
    # Pacote Ajudantes: equipe de slimes (contratar/upar/cor).
    var team_heading := _add_label(body,
        "●  EQUIPE DE SLIMES — devoram kubos e montam dentro do corpo",18)
    team_heading.name = "TeamTitle"
    team_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var team_hint := _add_label(body,
        "Kubo montado dentro do slime: clique nele para estourar a recompensa. Upar cresce o slime e a capacidade (1 → 2 → 3 kubos). Montar drena energia; resolver recarrega. Chefes nunca sao comidos.",12)
    team_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    team_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
    var team_cards := HBoxContainer.new()
    team_cards.name = "WorkshopTeamCards"
    team_cards.add_theme_constant_override("separation",10)
    body.add_child(team_cards)
    for slot in range(SlimeRules.MAX_SLIMES):
        var card := PanelContainer.new()
        card.name = "Slime_%d" % slot
        card.custom_minimum_size = Vector2(222,210)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        team_cards.add_child(card)
        var section := VBoxContainer.new()
        section.add_theme_constant_override("separation",4)
        card.add_child(section)
        var portrait := _add_label(section,"●",54)
        portrait.name = "Portrait"
        portrait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var label := _add_label(section,"Slime",16)
        label.name = "Title"
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var role := _add_label(section,"",12)
        role.name = "Role"
        role.autowrap_mode = TextServer.AUTOWRAP_WORD
        role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        var color_button := Button.new()
        color_button.name = "Color_%d" % slot
        color_button.set_meta("arcade_variant","blue")
        color_button.custom_minimum_size = Vector2(190,34)
        color_button.text = "COR: Verde"
        color_button.pressed.connect(_cycle_slime_color.bind(slot))
        section.add_child(color_button)
        var button := Button.new()
        button.name = "Hire_%d" % slot
        button.set_meta("arcade_variant","teal")
        button.custom_minimum_size = Vector2(190,38)
        button.pressed.connect(_buy_slime.bind(slot))
        section.add_child(button)
        workshop_team_rows[slot] = {"button":button,"card":card,
            "title":label,"role":role,"portrait":portrait,
            "color_button":color_button}

    workshop_message = _add_label(body,"",13)
    workshop_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var back := Button.new()
    back.name = "CloseWorkshop"
    back.text = "VOLTAR AO RESUMO"
    back.set_meta("arcade_variant","blue")
    back.custom_minimum_size = Vector2(230,42)
    back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    back.pressed.connect(_close_workshop)
    body.add_child(back)
    workshop_overlay.visible = false
    workshop_center.visible = false

func _refresh_workshop() -> void:
    var available: int = workshop.available(director.wallet.coins,progress.balance())
    workshop_balance.text = "✦  %d MOEDAS DISPONÍVEIS   ·   %d NO SALDO" % [
        available,progress.balance()]
    for item in Workshop.CATALOG:
        var id: String = String(item["id"])
        var cost: int = workshop.price(id)
        var btn: Button = workshop_rows[id]["button"]
        btn.text = "NV MÁXIMO" if cost < 0 else "NV %d → %d  ·  %d MOEDAS" % [
            workshop.rank(id),workshop.rank(id)+1,cost]
        btn.disabled = cost < 0 or cost > available
    for slot in range(SlimeRules.MAX_SLIMES):
        var row: Dictionary = workshop_team_rows[slot]
        var btn: Button = row["button"]
        var title: Label = row["title"]
        var role: Label = row["role"]
        var portrait: Label = row["portrait"]
        var color_button: Button = row["color_button"]
        if slot < slime_team.count():
            var lvl: int = slime_team.level(slot)
            var color_idx: int = slime_team.color_index(slot)
            title.text = "Slime %s · NV %d" % [
                SlimeRules.color_name(color_idx), lvl]
            role.text = "Capacidade: %d kubo(s) dentro · monta a cada %.1fs" % [
                SlimeRules.capacity(lvl), SlimeRules.turn_interval(lvl, false)]
            portrait.add_theme_color_override("font_color",
                SlimeRules.color_of(color_idx))
            color_button.text = "COR: %s" % SlimeRules.color_name(color_idx)
            color_button.disabled = false
            var ucost: int = SlimeRules.upgrade_price(lvl,
                workshop.discount_rate)
            if ucost < 0:
                btn.text = "NV %d · MAXIMO" % lvl
                btn.disabled = true
            else:
                btn.text = "CRESCER NV %d → %d · %d MOEDAS" % [
                    lvl, lvl + 1, ucost]
                btn.disabled = ucost > available
        elif slot == slime_team.count():
            var hcost: int = SlimeRules.hire_price(slot,
                workshop.discount_rate)
            var color_idx2: int = int(slime_team.saved_colors[slot]) \
                if slot < slime_team.saved_colors.size() else slot
            title.text = "Novo slime"
            role.text = "Devora kubos e monta dentro do corpo (capacidade 1)"
            portrait.add_theme_color_override("font_color",
                SlimeRules.color_of(color_idx2))
            color_button.text = "COR: %s" % SlimeRules.color_name(color_idx2)
            color_button.disabled = true
            btn.text = "CONTRATAR · %d MOEDAS" % hcost
            btn.disabled = hcost > available
        else:
            title.text = "Vaga %d" % (slot + 1)
            role.text = "Contrate o slime anterior primeiro"
            portrait.add_theme_color_override("font_color",
                Color(0.6, 0.65, 0.6))
            color_button.text = "COR: —"
            color_button.disabled = true
            btn.text = "BLOQUEADO"
            btn.disabled = true

func _buy_slime(slot: int) -> void:
    if not workshop_open or director.phase != WaveRules.Phase.BETWEEN:
        return
    var ok := false
    if slot < slime_team.count():
        ok = slime_team.upgrade(slot, progress, director.wallet.coins,
            workshop)
        if ok:
            workshop_message.text = "O slime %s cresceu para o NV %d! Capacidade: %d kubos dentro." % [
                SlimeRules.color_name(slime_team.color_index(slot)),
                slime_team.level(slot),
                SlimeRules.capacity(slime_team.level(slot))]
    elif slot == slime_team.count():
        ok = slime_team.hire(progress, director.wallet.coins, workshop)
        if ok:
            workshop_message.text = "Slime %s entrou para a equipe! Ele devora kubos e monta dentro do corpo." % \
                SlimeRules.color_name(slime_team.color_index(slot))
    if not ok:
        workshop_message.text = slime_team.last_error
        _sound("error")
        return
    if meta != null and slot == slime_team.count() - 1 \
            and slime_team.level(slot) == 1:
        for unlock_id in meta.record_slime_hire():
            if not new_unlocks_run.has(unlock_id):
                new_unlocks_run.append(unlock_id)
    if meta != null:
        var max_level := 0
        for i in range(slime_team.count()):
            max_level = maxi(max_level, slime_team.level(i))
        meta.record_slime_team(slime_team.count(), max_level)
        _drain_achievement_toasts()
    _sound("slime_hire")
    _sound("slime_gulp")
    if slime_layer != null:
        slime_layer.refresh_team()
    _refresh_workshop()
    _update_hud()

func _cycle_slime_color(slot: int) -> void:
    if not workshop_open or slot >= slime_team.count():
        return
    var next := slime_team.cycle_color(slot)
    progress.set_setting("slime_colors", slime_team.saved_colors.duplicate())
    workshop_message.text = "Cor do slime: %s (fica salva para as proximas runs)." % \
        SlimeRules.color_name(next)
    _sound("tap")
    if slime_layer != null:
        slime_layer.refresh_team()
    _refresh_workshop()

func _open_workshop() -> void:
    if director == null or director.phase != WaveRules.Phase.BETWEEN \
            or action_locked or not pending_credits.is_empty():
        return
    _set_summary_visible(false)
    workshop_open = true
    workshop_message.text = "Escolha uma melhoria para as próximas ondas."
    _refresh_workshop()
    VisualTheme.apply(workshop_center)
    workshop_overlay.visible = true
    workshop_center.visible = true
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
    hand.visible = false
    _sound("tap")

func _buy_workshop_upgrade(id: String) -> void:
    if not workshop_open or director.phase != WaveRules.Phase.BETWEEN:
        return
    if not workshop.buy(id,progress,director.wallet.coins):
        workshop_message.text = workshop.last_error
        _sound("error")
        return
    if id == "escudo":
        director.stability = mini(director.stability_cap,
            director.stability + workshop.heal_amount())
    workshop_message.text = "%s MELHORADO!  ·  NV %d" % [
        String(workshop.definition(id)["name"]),workshop.rank(id)]
    _sound("coins")
    _refresh_workshop()
    _update_hud()

func _hide_workshop() -> void:
    workshop_open = false
    if workshop_overlay != null:
        workshop_overlay.visible = false
    if workshop_center != null:
        workshop_center.visible = false

func _close_workshop() -> void:
    if not workshop_open:
        return
    _hide_workshop()
    _set_summary_visible(true)
    _sound("tap")

func _build_route_overlay(overlay: CanvasLayer) -> void:
    route_overlay = ColorRect.new()
    route_overlay.name = "RoutesBackdrop"
    route_overlay.color = Color(0.06,0.12,0.17,0.78)
    route_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    route_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.add_child(route_overlay)
    route_center = CenterContainer.new()
    route_center.name = "RoutesCenter"
    route_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    route_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(route_center)
    var panel := PanelContainer.new()
    panel.name = "GardenRoutesPanel"
    panel.custom_minimum_size = Vector2(730,0)
    route_center.add_child(panel)
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation",11)
    panel.add_child(body)
    var title := _add_label(body,"◈  ESCOLHA SUA ROTA",25)
    title.name = "Title"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var subtitle := _add_label(body,
        "Uma vantagem, um risco. O efeito vale somente para a próxima onda.",14)
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    route_cards = HBoxContainer.new()
    route_cards.name = "GardenRouteCards"
    route_cards.add_theme_constant_override("separation",14)
    body.add_child(route_cards)
    route_note = _add_label(body,"",13)
    route_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var skip := Button.new()
    skip.name = "SkipRoutes"
    skip.text = "SEGUIR SEM EVENTO"
    skip.set_meta("arcade_variant","blue")
    skip.custom_minimum_size = Vector2(225,43)
    skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    skip.pressed.connect(_skip_route)
    body.add_child(skip)
    route_overlay.visible = false
    route_center.visible = false

func _route_card(id: String) -> void:
    var option: Dictionary = routes.definition(id)
    var frame := PanelContainer.new()
    frame.name = "Route_%s" % id
    frame.custom_minimum_size = Vector2(318,226)
    frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    frame.set_meta("skill_category","Moedas" if id in ["blitz","gilded"] else "Controle")
    route_cards.add_child(frame)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation",7)
    frame.add_child(content)
    var symbol := _add_label(content,String(option["glyph"]),30)
    symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var title := _add_label(content,String(option["title"]),18)
    title.name = "Title"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var reward := _add_label(content,String(option["benefit"]),14)
    reward.autowrap_mode = TextServer.AUTOWRAP_WORD
    var danger := _add_label(content,"RISCO  ·  "+String(option["risk"]),13)
    danger.autowrap_mode = TextServer.AUTOWRAP_WORD
    danger.name = "Muted"
    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(spacer)
    var btn := Button.new()
    btn.name = "Choose_%s" % id
    btn.text = "SEGUIR ESTA ROTA"
    btn.set_meta("arcade_variant","gold" if id in ["blitz","gilded"] else "teal")
    btn.custom_minimum_size = Vector2(254,42)
    btn.pressed.connect(_select_route.bind(id))
    content.add_child(btn)

func _open_route_offer() -> void:
    if director == null or director.phase != WaveRules.Phase.BETWEEN \
            or not routes.is_pending() or action_locked:
        return
    for child in route_cards.get_children():
        route_cards.remove_child(child)
        child.queue_free()
    for id in routes.available:
        _route_card(id)
    route_note.text = "ONDA %d → %d  ·  Escolha uma rota ou siga sem evento." % [
        director.wave_index+1,director.wave_index+2]
    _set_summary_visible(false)
    route_open = true
    VisualTheme.apply(route_center)
    route_overlay.visible = true
    route_center.visible = true
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
    hand.visible = false
    _sound("tap")

func _hide_routes() -> void:
    route_open = false
    if route_overlay != null:
        route_overlay.visible = false
    if route_center != null:
        route_center.visible = false

func _finish_route_choice() -> void:
    _hide_routes()
    route_button.visible = false
    if routes.choice.is_empty():
        summary_button.text = "PRÓXIMA ONDA"
        summary_title.text = "ROTA LIVRE  ·  ONDA CONCLUÍDA"
    else:
        var info: Dictionary = routes.definition(routes.choice)
        summary_button.text = "PRÓXIMA ONDA"
        summary_title.text = "ROTA  ·  " + String(info["title"])
    _set_summary_visible(true)
    _update_hud()

func _select_route(id: String) -> void:
    if not route_open or not routes.choose(id):
        return
    _sound("tap")
    _finish_route_choice()

func _skip_route() -> void:
    if not route_open or not routes.skip():
        return
    _sound("tap")
    _finish_route_choice()

func _build_card_overlay(overlay: CanvasLayer) -> void:
    card_overlay = ColorRect.new()
    card_overlay.name = "CardOfferDim"
    card_overlay.color = Color(0.08, 0.16, 0.15, 0.75)
    card_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    card_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    overlay.add_child(card_overlay)

    card_center = CenterContainer.new()
    card_center.name = "CardOfferCenter"
    card_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    card_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.add_child(card_center)

    card_panel = PanelContainer.new()
    card_panel.name = "SkillSelectionPanel"
    card_center.add_child(card_panel)
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation", 12)
    card_panel.add_child(body)
    card_header = _add_label(body, "ESCOLHA UMA HABILIDADE", 24)
    card_header.name = "Title"
    card_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    card_subtitle = _add_label(body, "UMA MELHORIA PARA ESTA PARTIDA  ·  ÍCONES DE CADA PODER", 13)
    card_subtitle.name = "Muted"
    card_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    card_scroll = ScrollContainer.new()
    card_scroll.name = "CardScroll"
    card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    card_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    body.add_child(card_scroll)
    card_grid = GridContainer.new()
    card_grid.name = "SkillCards"
    card_grid.add_theme_constant_override("h_separation", 12)
    card_grid.add_theme_constant_override("v_separation", 12)
    card_scroll.add_child(card_grid)
    for index in range(3):
        var widget := SkillCard.new()
        widget.name = "SkillChoice_%d" % index
        widget.chosen.connect(_choose_card)
        card_grid.add_child(widget)
        card_widgets.append(widget)
    reroll_button = Button.new()
    reroll_button.name = "RerollSkills"
    reroll_button.text = "TROCAR AS 3 CARTAS  ·  1 DISPONÍVEL"
    reroll_button.set_meta("arcade_variant", "blue")
    reroll_button.custom_minimum_size = Vector2(240, 42)
    reroll_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    reroll_button.pressed.connect(_reroll_cards)
    body.add_child(reroll_button)

    _layout_cards()
    card_overlay.visible = false
    card_center.visible = false

func _layout_cards() -> void:
    if card_panel == null or card_scroll == null or card_grid == null:
        return
    var screen: Vector2 = get_viewport().get_visible_rect().size
    var wide := screen.x >= 1050.0
    var available := maxf(350.0, screen.x - 48.0)
    var max_width := minf(990.0 if wide else 575.0, available)
    card_panel.custom_minimum_size = Vector2(max_width, 0)
    card_grid.columns = 3 if wide else 1
    var inner_width := max_width - 52.0
    card_grid.custom_minimum_size.x = inner_width
    var each_width := (inner_width - 24.0) / 3.0 if wide else inner_width
    for widget in card_widgets:
        widget.custom_minimum_size = Vector2(each_width, 268.0 if wide else 210.0)
    card_scroll.custom_minimum_size = Vector2(inner_width, 295.0 if wide else minf(390.0, maxf(170.0, screen.y - 185.0)))

func _show_cards() -> void:
    if director.is_finished() or build.pending <= 0:
        return
    var ids: Array[String] = build.roll_offer()
    if ids.is_empty():
        return
    offers_open = true
    _sound("level")
    _spark(Vector3.ZERO, "level")
    card_header.text = "NÍVEL %d  ·  SUA PRÓXIMA HABILIDADE" % build.xp_level
    for index in range(card_widgets.size()):
        var widget = card_widgets[index]
        widget.visible = index < ids.size()
        if index < ids.size():
            var card: Dictionary = build.card_data(ids[index])
            widget.configure_skill(index, card, build.rank(ids[index]))
    if reroll_button != null:
        reroll_button.disabled = build.rerolls_remaining <= 0
        reroll_button.text = "TROCAR AS 3 CARTAS  ·  1 DISPONÍVEL" if build.rerolls_remaining > 0 else "TROCA JÁ UTILIZADA"
    _layout_cards()
    card_overlay.visible = true
    card_center.visible = true
    if card_panel.size.x > 0.0 and not _reduced_particles():
        card_panel.pivot_offset = card_panel.size * 0.5
        card_panel.scale = Vector2.ONE * 0.82
        var entrance := create_tween()
        entrance.tween_property(card_panel, "scale", Vector2.ONE, 0.42) \
            .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    if not card_widgets.is_empty():
        card_widgets[0].set_selected_focus()
    if is_instance_valid(hand):
        hand.visible = false
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _reroll_cards() -> void:
    if not offers_open or director.is_finished() or not build.reroll_offer():
        return
    _sound("tap")
    for index in range(card_widgets.size()):
        var widget = card_widgets[index]
        widget.visible = index < build.current_offer.size()
        if widget.visible:
            var id: String = build.current_offer[index]
            widget.configure_skill(index, build.card_data(id), build.rank(id))
    reroll_button.disabled = true
    reroll_button.text = "TROCA JÁ UTILIZADA"
    if not card_widgets.is_empty():
        card_widgets[0].set_selected_focus()

func _choose_card(index: int) -> void:
    if not offers_open or index < 0 or index >= build.current_offer.size():
        return
    var chosen_id: String = build.current_offer[index]
    var card_from := Vector2(640, 360)
    var card_color := Color("#2f9e7e")
    if index < card_widgets.size():
        var widget = card_widgets[index]
        card_from = widget.get_global_rect().get_center()
        card_color = Color("#e8a81c") if widget.category in ["Moedas", "Combo"] \
            else (Color("#3a7bd5") if widget.category in ["Controle", "Tempo"]
            else Color("#2f9e7e"))
    if not build.select_card(chosen_id):
        return
    _sound("tap")
    if juice != null:
        var view := get_viewport().get_visible_rect().size
        var card_to := skills_panel.get_global_rect().get_center() \
            if skills_panel != null and skills_panel.visible \
            else Vector2(96, view.y - 52)
        juice.fly_card(card_from, card_to, card_color, "◆")
    fever.combo_window = FeverEngine.COMBO_WINDOW \
        + build.combo_window_bonus() \
        + float(tree_bonus.get("combo_window_bonus", 0.0))
    _refresh_workshop_discount()
    _refresh_slime_multipliers()
    if chosen_id == "fome_slime":
        message_label.text = "◉ Fome de Slime: a equipe monta %d%% mais rápido!" % \
            int(round((build.slime_speed_multiplier() - 1.0) * 100.0))
    elif chosen_id == "combo_eterno":
        message_label.text = "◆ Combo Eterno: janela do combo +%ds!" % \
            int(build.combo_window_bonus())
    elif chosen_id == "bolso_fundo":
        message_label.text = "◆ Bolso Fundo: oficina %d%% mais barata!" % \
            int(round(build.workshop_discount_bonus() * 100.0))
    elif chosen_id == "espelho_magico":
        _sound("mirror")
        message_label.text = "🪞 Espelho mágico: %d carga(s) — o próximo cubo resolvido paga o dobro!" \
            % build.mirror_charges
    elif chosen_id == "ima_cubos":
        _sound("magnet")
        message_label.text = "🧲 Ímã de cubos ativo: cubos próximos deslizam até o cursor!"
    _spark(Vector3.ZERO, "level", "HABILIDADE MELHORADA")
    card_overlay.visible = false
    card_center.visible = false
    offers_open = false
    if build.pending > 0:
        _show_cards()
    elif advance_after_offers:
        advance_after_offers = false
        _start_next_wave()
    _update_hud()

func _show_skill_details(id: String) -> void:
    var data: Dictionary = build.card_data(id)
    if data.is_empty():
        return
    skill_info_label.visible = true
    if _inspected_skill == id:
        _inspected_skill = ""
        skill_info_label.text = "ⓘ Clique no ícone de uma habilidade para ver o efeito."
    else:
        _inspected_skill = id
        skill_info_label.text = "%s (NV %d)  ·  %s" % [
            String(data["name"]),build.rank(id),String(data["description"])
        ]
    _sound("tap")

func _refresh_skill_icons() -> void:
    if skill_slots == null or build == null:
        return
    var active: Array[String] = []
    var signature := ""
    for entry in build.CARDS:
        var id: String = entry["id"]
        var rank: int = build.rank(id)
        if rank > 0:
            active.append(id)
            signature += "%s:%d;" % [id,rank]
    if signature == _skill_signature:
        return
    _skill_signature = signature
    for child in skill_slots.get_children():
        skill_slots.remove_child(child)
        child.queue_free()
    for id in active:
        var badge = SkillBadge.new()
        badge.name = "ActiveSkill_%s" % id
        skill_slots.add_child(badge)
        badge.configure(build.card_data(id),build.rank(id))
        badge.inspect.connect(_show_skill_details)
    if skills_panel != null:
        skills_panel.visible = not active.is_empty()
    if active.is_empty():
        skill_info_label.text = "Ganhe XP para desbloquear habilidades."
        skill_info_label.visible = false
        _inspected_skill = ""
    elif _inspected_skill.is_empty():
        skill_info_label.text = "ⓘ Clique no ícone para ver o efeito."
        skill_info_label.visible = true
    else:
        var latest: Dictionary = build.card_data(_inspected_skill)
        if not latest.is_empty():
            skill_info_label.text = "%s (NV %d)  ·  %s" % [
                String(latest["name"]),build.rank(_inspected_skill),
                String(latest["description"])
            ]
            skill_info_label.visible = true

func _request_exit() -> void:
    if action_locked:
        return
    if not pending_credits.is_empty():
        paused = true
        message_label.text = "Existem moedas não salvas. Tente salvar antes de sair."
        _update_hud()
        return
    paused_before_exit = paused
    paused = true
    exit_dialog.popup_centered()
    _update_hud()

var paused_before_exit := false

func _cancel_exit() -> void:
    paused = paused_before_exit
    _update_hud()

func _return_hub() -> void:
    if not pending_credits.is_empty():
        message_label.text = "Existem pagamentos pendentes. Use Tentar salvar."
        return
    progress.update_record(director.wave_index + 1, director.wallet.solved, best_combo_in_run)
    _record_challenge_if_needed()
    if director.is_finished():
        _record_meta_finish(
            director.phase == WaveRules.Phase.VICTORY)
        _drain_achievement_toasts()
    else:
        _record_meta_partial()
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
    get_tree().change_scene_to_file("res://scenes/c12/hub_stage.tscn")

func _record_challenge_if_needed() -> void:
    if challenge == null or not challenge.run_started or challenge.recorded_serial == challenge.serial:
        return
    var wave_number := maxi(1, director.wave_index + 1)
    var won: bool = director.phase == WaveRules.Phase.VICTORY
    if not challenge.record_result(wave_number, director.wallet.solved, won):
        if challenge.active_mode == "daily":
            message_label.text = challenge.last_error

func _retry_credits() -> void:
    if pending_credits.is_empty():
        return
    for id in pending_credits.keys():
        if progress.credit_cube(int(id), int(pending_credits[id])):
            if pending_kinds.has(id):
                journal.record_cube(String(pending_kinds[id]),
                    int(progress.data["run_number"]), int(id))
                pending_kinds.erase(id)
            pending_credits.erase(id)
        else:
            break
    if pending_credits.is_empty():
        paused = false
        message_label.text = "Moedas recuperadas e salvas no saldo permanente!"
        if director.ready_to_finish():
            _finish_wave()
    else:
        paused = true
        message_label.text = "Falha de gravação: verifique espaço/permissões e tente novamente."
    _update_hud()

func _set_summary_visible(show: bool) -> void:
    summary_panel.get_meta("dimmer").visible = show
    summary_panel.get_parent().visible = show
    if show:
        Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
        hand.visible = false

func _clear_actors() -> void:
    for id in actors.keys():
        var data: Dictionary = actors[id]
        var root: Node3D = data["root"]
        if is_instance_valid(root):
            root.queue_free()
    actors.clear()
    focused_id = -1

func restart_run() -> void:
    if action_locked or not pending_credits.is_empty():
        return
    if challenge != null and challenge.run_started:
        _record_challenge_if_needed()
    # A fresh run resets only ephemeral contract progress. Permanent discoveries
    # stay in KubeJournal's independent transactional file.
    save_ready = progress.begin_run()
    run_seed = challenge.begin_run() if save_ready else 2026
    pending_kinds.clear()
    if save_ready:
        journal.begin_run(int(progress.data["run_number"]))
    else:
        journal.reset_run()
    _clear_actors()
    if effects != null:
        effects.pulses.clear()
    if juice != null:
        juice.clear_all()
    shake_timer = 0.0
    hit_stop_timer = 0.0
    coin_pulse = 0.0
    if _zoom_tween != null and _zoom_tween.is_valid():
        _zoom_tween.kill()
    camera.position = camera_home
    camera.size = camera_size_home
    displayed_coins = float(progress.balance()) if progress != null else -1.0
    if result_dim != null:
        result_dim.color = Color(0.08, 0.14, 0.16, 0.55)
    # Recreate the director so temporary Golden Route substitutions cannot
    # leak into the next run; then seed the build AFTER the C3 constructor.
    director = WaveRules.new(build)
    build.reset(run_seed)
    workshop.begin_run()
    if slime_team != null:
        slime_team.begin_run()
        slime_layer.refresh_team()
    _meta_run_recorded = false
    _meta_partial_recorded = false
    new_unlocks_run.clear()
    new_achievements_run.clear()
    _toast_queue.clear()
    _apply_mutators()
    routes.begin_run(run_seed)
    fever.begin_run()
    # Pacote 3.5: nos grandes do topo da arvore.
    if bool(tree_bonus.get("free_start_slime", false)) \
            and slime_team != null and slime_team.add_free():
        slime_layer.refresh_team()
        if meta != null:
            meta.record_slime_team(slime_team.count(), 1)
            _drain_achievement_toasts()
    if bool(tree_bonus.get("fever_head_start", false)):
        fever.streak = maxi(1, fever.start_at / 2)
        fever.last_solve_at = fever.clock
        combo_streak = fever.streak
    event_scheduler = Mechanics.EventScheduler.new(run_seed)
    mechanics_rng.seed = run_seed * 31 + 7
    seen_hints.clear()
    bonus_seq = 0
    _clear_rain_coins()
    _clear_weak_point()
    for ghost in trail_ghosts:
        var ghost_node: Node = ghost["node"]
        if is_instance_valid(ghost_node):
            ghost_node.queue_free()
    trail_ghosts.clear()
    final_record.clear()
    if medal_panel != null:
        medal_panel.visible = false
    if summary_panel != null:
        summary_panel.custom_minimum_size.x = 430
    _hide_routes()
    _hide_workshop()
    director.stability_cap = progress.stability_max()
    if _has_mutator("combo_selvagem"):
        director.stability_cap = maxi(40, director.stability_cap - 20)
    director.start_run()
    var phase_time := PhaseCatalog.wave_time_delta(String(phase.get("id", "jardim")))
    director.time_left = maxf(8.0,
        (director.time_left + phase_time) * _mutator_time_scale())
    director.wave_start_duration = director.time_left
    best_combo_in_run = 0
    offers_open = false
    advance_after_offers = false
    card_overlay.visible = false
    card_center.visible = false
    combo_streak = 0
    last_solve_time = -999.0
    spawn_attempt = 0
    animation_clock = 0.0
    action_cooldown = 0.0
    paused = not save_ready
    message_label.text = "Resolva os cubos antes do tempo!" if save_ready else (
        "Salvamento indisponível: não é seguro começar a partida.")
    _set_summary_visible(false)
    _start_wave_effects()
    if not active_mutators.is_empty():
        _sound("mutator")
        message_label.text = "MUTADORES: %s · +%d%% moedas" % [
            MetaRules.mutator_summary(active_mutators),
            int(round(MetaRules.reward_bonus(active_mutators) * 100.0))]
        if _has_mutator("slimes_famintos") and slime_layer != null:
            slime_layer.celebrate_all()
    _spawn_one_if_possible()
    _update_hud()

func _pick_spawn() -> Variant:
    if camera == null:
        return null
    var screen := get_viewport().get_visible_rect()
    var inset := screen.grow(-40)
    for offset in range(SPAWN_POINTS.size()):
        var i := (spawn_attempt + offset) % SPAWN_POINTS.size()
        var point: Vector2 = SPAWN_POINTS[i]
        var world := Vector3(point.x, 0.65, point.y)
        var projection := camera.unproject_position(world)
        if camera.is_position_behind(world) or not inset.has_point(projection):
            continue
        if hud_panel.get_global_rect().grow_individual(24.0, 24.0, 24.0, 76.0).has_point(projection):
            continue
        if details_panel != null and details_panel.visible \
                and details_panel.get_global_rect().grow(16.0).has_point(projection):
            continue
        var clear := true
        for id in actors:
            var existing: Dictionary = actors[id]
            var root: Node3D = existing["root"]
            if Vector2(root.position.x, root.position.z).distance_to(point) < 1.65:
                clear = false
                break
        if not clear:
            continue
        spawn_attempt = i + 1
        return point
    return null

func _spawn_one_if_possible() -> void:
    if director == null or not director.can_spawn():
        return
    var proposed: Variant = _pick_spawn()
    if not (proposed is Vector2):
        return
    var ticket: Dictionary = director.spawn_next()
    if ticket.is_empty():
        return
    _spawn_actor(ticket, proposed)

func _spawn_actor(ticket: Dictionary, p: Vector2, opts: Dictionary = {}) -> void:
    var id: int = int(ticket["id"])
    var kind: String = String(ticket["kind"])
    var root := Node3D.new()
    root.name = "CubeActor_%d_%s" % [id, kind]
    root.position = Vector3(p.x, 0.0, p.y)
    add_child(root)
    var cube: CubeBase
    if kind == "master4":
        cube = LargeCubeVisual.new(4)
    elif kind == "master5":
        cube = LargeCubeVisual.new(5)
    elif kind == "elite":
        cube = BossVisual.new()
    else:
        cube = CubeVisual.new()
    cube.name = "Cube%d" % (5 if kind == "master5" else (4 if kind == "master4" else (3 if kind == "elite" else 2)))
    var scale_size := 1.85 if kind == "master5" else (1.72 if kind == "master4" else (
        1.49 if kind == "elite" else (1.78 if kind == "reinforced" else 1.65)))
    if bool(opts.get("giant", false)):
        scale_size *= 1.42
    if bool(opts.get("child", false)):
        scale_size = 1.28
    if _has_mutator("kubos_gigantes") and not bool(opts.get("child", false)):
        scale_size *= 1.25
    cube.scale = Vector3.ONE * scale_size
    if kind == "master4" or kind == "master5":
        cube.position.y = float(cube.call("visual_height")) * scale_size * 0.5
    else:
        cube.position.y = (cube.CELL + cube.STEP * (2.0 if kind == "elite" else 1.0)) * scale_size * 0.5
    root.add_child(cube)
    # Two distinct challenges, no HP: 2-4 legal inverses vs 5-8.
    var depth := director.scramble_depth(kind, id, build.reinforced_reduction())
    if _has_mutator("kubos_gigantes"):
        depth += 2
    if bool(opts.get("child", false)):
        depth = 2 + (id % 2)
    cube.scramble_now(depth, run_seed + 1000 + id * 73 + director.wave_index * 109)
    # Avoid a trivially solved cube yielding free money.
    var attempts := 0
    while cube.is_solved() and attempts < 10:
        cube.scramble_now(depth + 1, run_seed + 9000 + id * 97 + attempts)
        attempts += 1
    if kind == "reinforced":
        var dark := CubeBase.gloss_material(Color("#2c2c52"), 0.8, 0.5, 0.28)
        for body in cube.body_nodes:
            body.material_override = dark
    var shadow := MeshInstance3D.new()
    shadow.name = "ContactShadow"
    var shadow_quad := QuadMesh.new()
    var shadow_size := 2.15 if kind in ["elite", "master4", "master5"] else 1.75
    if bool(opts.get("giant", false)):
        shadow_size *= 1.35
    shadow_quad.size = Vector2(shadow_size, shadow_size * 0.82)
    shadow.mesh = shadow_quad
    var shadow_material := StandardMaterial3D.new()
    shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shadow_material.albedo_texture = _contact_shadow_texture()
    shadow_material.albedo_color = Color(0.03, 0.07, 0.04, 0.66)
    shadow.material_override = shadow_material
    shadow.rotation_degrees = Vector3(-90, 0, 0)
    shadow.position = Vector3(0.14, 0.02, 0.14)
    shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(shadow)
    var ring := MeshInstance3D.new()
    ring.name = "TargetRing"
    var mesh := TorusMesh.new()
    mesh.inner_radius = 0.90 if kind in ["elite", "master4", "master5"] else 0.66
    mesh.outer_radius = mesh.inner_radius + 0.13
    mesh.rings = 40
    mesh.ring_segments = 10
    ring.mesh = mesh
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color("#e8b5ff") if kind == "elite" else (
        Color("#ffd23f") if kind == "golden" else (
        Color("#b79cff") if kind == "armored" else (
        Color("#f4d36f") if kind == "reinforced" else Color("#ffffff"))))
    material.emission_enabled = true
    material.emission = material.albedo_color
    material.emission_energy_multiplier = 0.75
    ring.material_override = material
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ring.position = Vector3(0, 0.055, 0)
    ring.visible = false
    root.add_child(ring)
    var accent = SpecialVisuals.apply(root, cube, kind)
    var actor_data := {
        "root": root, "cube": cube, "ring": ring,
        "kind": kind, "home": Vector2(p.x, p.y),
        "awarded": false, "accent": accent, "eaten": false,
        "locked_until": 0.0, "trail_clock": 0.0,
        "giant": bool(opts.get("giant", false)),
        "child": bool(opts.get("child", false)),
        "boss": bool(ticket.get("boss", false)),
        # Pacote Dopamina: vida do cubo (respira/hover/squash).
        "base_scale": scale_size, "base_y": cube.position.y,
        "hover": 0.0, "squash_age": 99.0,
    }
    if Mechanics.shield_active(kind, director.wave_index):
        var shield := Mechanics.Shield.new()
        shield.clicks_required = maxi(2, (5 \
            if _has_mutator("escudos_reforcados") \
            else Mechanics.SHIELD_CLICKS) \
            + int(tree_bonus.get("shield_clicks_delta", 0)))
        var dome := MeshInstance3D.new()
        dome.name = "ShieldDome"
        var dome_mesh := SphereMesh.new()
        dome_mesh.radius = 0.98
        dome_mesh.height = 1.96
        dome.mesh = dome_mesh
        var dome_material := StandardMaterial3D.new()
        dome_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        dome_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        dome_material.albedo_color = Color(0.62, 0.50, 1.0, 0.30)
        dome_material.emission_enabled = true
        dome_material.emission = Color("#8f6bff")
        dome_material.emission_energy_multiplier = 0.8
        dome.material_override = dome_material
        dome.position = Vector3(0, cube.position.y, 0)
        dome.scale = Vector3(1.0, 0.82, 1.0)
        dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(dome)
        # Aro do escudo + 3 pips acesos = cliques que faltam.
        var shield_rim := MeshInstance3D.new()
        shield_rim.name = "ShieldRim"
        var rim_mesh := TorusMesh.new()
        rim_mesh.inner_radius = 0.94
        rim_mesh.outer_radius = 1.04
        rim_mesh.rings = 40
        rim_mesh.ring_segments = 8
        shield_rim.mesh = rim_mesh
        var rim_material := StandardMaterial3D.new()
        rim_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        rim_material.albedo_color = Color("#cdb8ff")
        rim_material.emission_enabled = true
        rim_material.emission = Color("#8f6bff")
        rim_material.emission_energy_multiplier = 0.9
        shield_rim.material_override = rim_material
        shield_rim.position = Vector3(0, 0.10, 0)
        shield_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(shield_rim)
        actor_data["shield_rim"] = shield_rim
        var shield_pips: Array = []
        for n in range(shield.clicks_required):
            var pip := MeshInstance3D.new()
            pip.name = "ShieldPip%d" % n
            var pip_mesh := SphereMesh.new()
            pip_mesh.radius = 0.11
            pip_mesh.height = 0.22
            pip.mesh = pip_mesh
            pip.material_override = rim_material
            pip.position = Vector3(
                -0.17 * float(shield.clicks_required - 1) + 0.34 * n,
                cube.position.y + 1.28, -0.42)
            pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            root.add_child(pip)
            shield_pips.append(pip)
        actor_data["shield_pips"] = shield_pips
        var crack_nodes: Array = []
        for n in range(shield.clicks_required):
            var crack := MeshInstance3D.new()
            crack.name = "ShieldCrack%d" % n
            var crack_mesh := BoxMesh.new()
            crack_mesh.size = Vector3(0.055, 0.78 - 0.14 * n, 0.03)
            crack.mesh = crack_mesh
            var crack_material := StandardMaterial3D.new()
            crack_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            crack_material.albedo_color = Color("#241a3d")
            crack.material_override = crack_material
            crack.position = Vector3(-0.30 + 0.30 * n, cube.position.y + 0.58, 0.30)
            crack.rotation_degrees = Vector3(-52, 0, -38 + 34 * n)
            crack.visible = false
            root.add_child(crack)
            crack_nodes.append(crack)
        actor_data["shield"] = shield
        actor_data["shield_node"] = dome
        actor_data["crack_nodes"] = crack_nodes
    actors[id] = actor_data
    if not _reduced_particles():
        root.scale = Vector3.ONE * 0.45
        var bounce := create_tween()
        bounce.tween_property(root, "scale", Vector3.ONE, 0.48) \
            .set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    if bool(ticket.get("boss", false)):
        _boss_entrance(kind)
    if Mechanics.fugitive_active(kind, director.wave_index):
        _hint("fugitivo", "Dourado fugitivo! Clique nele para travar por 4s e resolver.")
    if Mechanics.shield_active(kind, director.wave_index):
        _hint("escudo", "Blindado com escudo! %d cliques rápidos quebram a proteção." % \
            (5 if _has_mutator("escudos_reforcados") else 3))
    if Mechanics.splits(kind, director.wave_index):
        _hint("divisao", "Mestre/Titã do Ato 2 se divide em 2 cubinhos ao resolver!")
    _sound("elite" if kind in ["elite", "armored", "master4", "master5"] else ("coins" if kind == "golden" else "spawn"))
    var spawn_title := ""
    if kind == "elite":
        spawn_title = "ELITE 3×3!"
    elif kind == "golden":
        spawn_title = "✦ CUBO DOURADO!"
    elif kind == "armored":
        spawn_title = "◆ CUBO BLINDADO!"
    elif kind == "master4":
        spawn_title = "✦ MESTRE 4×4!"
    elif kind == "master5":
        spawn_title = "✧ TITÃ 5×5!"
    if bool(opts.get("giant", false)):
        spawn_title = "✦ CUBO GIGANTE!"
    elif bool(opts.get("child", false)):
        spawn_title = "Cubinho!" 
    _spark(root.position + Vector3(0, cube.position.y, 0),
        "elite" if kind in ["elite", "armored", "master4", "master5"] else ("coins" if kind == "golden" else "turn"),
        spawn_title)
    _update_hud()

## Textura radial da sombra de contato, gerada uma vez e reusada.
static var _shadow_texture: GradientTexture2D
static func _contact_shadow_texture() -> GradientTexture2D:
    if _shadow_texture != null:
        return _shadow_texture
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
    gradient.colors = PackedColorArray([
        Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
    var texture := GradientTexture2D.new()
    texture.gradient = gradient
    texture.fill = GradientTexture2D.FILL_RADIAL
    texture.fill_from = Vector2(0.5, 0.5)
    texture.fill_to = Vector2(1.0, 0.5)
    texture.width = 128
    texture.height = 128
    _shadow_texture = texture
    return texture

## Entrada do chefe/mini-chefe: zoom leve da camera, tremor (se
## ligado nas configuracoes) e nome gigante elastico na tela.
func _boss_entrance(kind: String) -> void:
    _shake(1.5)
    if juice != null:
        juice.boss_title(
            "⚔ TITÃ 5×5 ⚔" if kind == "master5" else "⚔ ELITE 3×3 ⚔",
            "Chefe obrigatório: resolva antes do tempo acabar!")
    if camera != null and not _reduced_particles():
        if _zoom_tween != null and _zoom_tween.is_valid():
            _zoom_tween.kill()
        camera.size = camera_size_home
        _zoom_tween = create_tween()
        _zoom_tween.tween_property(camera, "size",
            camera_size_home * 0.905, 0.30) \
            .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        _zoom_tween.tween_property(camera, "size",
            camera_size_home, 0.75) \
            .set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func _remove_actor(id: int) -> void:
    if not actors.has(id):
        return
    var root: Node3D = actors[id]["root"]
    actors.erase(id)
    if is_instance_valid(root):
        root.queue_free()
    if focused_id == id:
        focused_id = -1
    if weak_target_id == id:
        _clear_weak_point()
        weak_timer = 0.0

func _cursor_ground_point() -> Variant:
    if camera == null:
        return null
    var mouse := get_viewport().get_mouse_position()
    var origin := camera.project_ray_origin(mouse)
    var direction := camera.project_ray_normal(mouse)
    if absf(direction.y) < 0.00001:
        return null
    var dist := -origin.y / direction.y
    if dist < 0.0:
        return null
    return origin + direction * dist

func _pointer_on_ui() -> bool:
    return get_viewport().gui_get_hovered_control() != null

func _find_target(point: Vector3) -> int:
    var best_id := -1
    var min_distance := build.reach(TARGET_RADIUS)
    for id in actors:
        var item: Dictionary = actors[id]
        var cubie: CubeBase = item["cube"]
        if cubie.movement_busy or cubie.is_solved() or bool(item["awarded"]) \
                or bool(item.get("eaten", false)):
            continue
        var actor_root: Node3D = item["root"]
        var distance := Vector2(point.x, point.z).distance_to(
            Vector2(actor_root.position.x, actor_root.position.z)
        )
        if distance < min_distance:
            min_distance = distance
            best_id = int(id)
    return best_id

func _process(delta: float) -> void:
    if director == null:
        return
    if not save_ready:
        _update_hud()
        return
    action_cooldown = maxf(0.0, action_cooldown - delta)
    # Hit-stop micro: congela os relogios do jogo (onda/Fever/
    # mecanicas) pelo mesmo tempo da tela — nao rouba tempo do
    # jogador. A camada de festa segue animando por cima.
    var frozen := hit_stop_timer > 0.0
    if frozen:
        hit_stop_timer = maxf(0.0, hit_stop_timer - delta)
    if shake_timer > 0.0:
        shake_timer = maxf(0.0, shake_timer - delta)
        var damp := shake_timer / shake_duration
        var drift := Vector3(sin(animation_clock * 73.0), 0.0,
            cos(animation_clock * 58.0)) * (0.072 * damp * shake_strength)
        camera.position = camera_home + drift
    elif camera.position.distance_to(camera_home) > 0.0001:
        camera.position = camera_home
    var mouse := get_viewport().get_mouse_position()
    var inside := get_viewport().get_visible_rect().has_point(mouse)
    var on_ui := _pointer_on_ui()
    var playing := director.phase == WaveRules.Phase.RUNNING and not paused and not offers_open
    if playing and not frozen:
        animation_clock += delta
        var just_ended: bool = fever.tick(delta)
        combo_streak = fever.streak
        if just_ended:
            message_label.text = "FEVER encerrado. Encadeie mais cubos!"
            _sound("tap")
    # Pacote 2: intensidade musical — Fever ou ultimos 10s = total;
    # mini-chefe/chefe = tensao media; resto = tema limpo.
    var target_intensity := 0.0
    if playing and (fever.active() or director.time_left <= 10.0):
        target_intensity = 1.0
    elif playing and (director.wave_index + 1) in [5, 10]:
        target_intensity = 0.55
    if absf(target_intensity - _music_intensity) > 0.01:
        _music_intensity = target_intensity
        get_node("/root/KubeAudio").set_intensity(target_intensity)
    if is_instance_valid(hand):
        hand.follow_pointer(mouse)
        hand.visible = inside and not on_ui and playing
    var desired_cursor := Input.MOUSE_MODE_HIDDEN if inside and not on_ui and playing else Input.MOUSE_MODE_VISIBLE
    if Input.mouse_mode != desired_cursor:
        Input.set_mouse_mode(desired_cursor)

    # Vida dos cubos (Pacote Dopamina): idle respirando/balancando,
    # hover inclina e cresce, clique squash & stretch, aura pulsa.
    for id in actors:
        var item: Dictionary = actors[id]
        var root: Node3D = item["root"]
        var cube_node: Node3D = item["cube"]
        if playing and item["kind"] == "reinforced":
            var home: Vector2 = item["home"]
            root.position.x = home.x + sin(animation_clock * 0.8 + float(id)) * 0.10
            root.position.z = home.y + cos(animation_clock * 0.6 + float(id)) * 0.10
        if item.has("base_scale"):
            var hover_target := 1.0 if (playing and int(id) == focused_id) else 0.0
            item["hover"] = lerpf(float(item["hover"]), hover_target,
                clampf(delta * 11.0, 0.0, 1.0))
            var hover := float(item["hover"])
            item["squash_age"] = float(item["squash_age"]) + delta
            var squash := 0.0
            if float(item["squash_age"]) < 0.30:
                squash = sin(PI * float(item["squash_age"]) / 0.30)
            var breath := sin(animation_clock * 2.3 + float(id) * 1.7) * 0.018
            var base := float(item["base_scale"])
            cube_node.scale = Vector3(
                base * (1.0 + breath + hover * 0.075 + squash * 0.13),
                base * (1.0 - breath * 0.7 + hover * 0.075 - squash * 0.17),
                base * (1.0 + breath + hover * 0.075 + squash * 0.13))
            cube_node.position.y = float(item["base_y"]) \
                + sin(animation_clock * 2.0 + float(id) * 2.1) * 0.028 \
                + hover * 0.07
            root.rotation.z = sin(animation_clock * 1.6 + float(id)) * 0.022 \
                + hover * 0.05
            root.rotation.x = cos(animation_clock * 1.35 + float(id)) * 0.018 \
                - hover * 0.06
        if playing and item.has("accent") and is_instance_valid(item["accent"]):
            var accent: Node3D = item["accent"]
            accent.rotation.y = sin(animation_clock * 1.7 + float(id)) * 0.12
            accent.position.y = sin(animation_clock * 2.4 + float(id)) * 0.04
            var aura := accent.get_node_or_null("SpecialAura") as MeshInstance3D
            if aura != null:
                var pulse := 1.0 + sin(animation_clock * 4.6 + float(id)) * 0.10
                aura.scale = Vector3(pulse, 0.86 * pulse, pulse)
                var aura_mat := aura.material_override as StandardMaterial3D
                if aura_mat != null:
                    var base_alpha := 0.20 if item["kind"] == "golden" else 0.10
                    aura_mat.albedo_color.a = base_alpha \
                        * (0.75 + 0.45 * (0.5 + 0.5 * sin(animation_clock * 4.6 + float(id))))
            var halo := accent.get_node_or_null("SpecialHalo") as MeshInstance3D
            if halo != null:
                halo.rotation.y += delta * 1.15
                var halo_pulse := 1.0 + sin(animation_clock * 3.4 + float(id)) * 0.045
                halo.scale = Vector3(halo_pulse, 1.0, halo_pulse)

    var next_target := -1
    var ground: Variant = _cursor_ground_point()
    if playing and inside and not on_ui and ground is Vector3 and not action_locked:
        next_target = _find_target(ground)
    if focused_id != next_target:
        focused_id = next_target
        _update_hud()
    var mouse_pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
    var pressed_edge := mouse_pressed and not mouse_was_pressed
    mouse_was_pressed = mouse_pressed
    if playing and not frozen:
        _tick_mechanics(delta, ground)
    if slime_layer != null:
        slime_layer.reduced_particles = _reduced_particles()
        slime_layer.tick(delta if not frozen else 0.0, actors,
            director.wave_index, fever.active(), playing,
            animation_clock)
    # Combo/Fever fogo + urgencia: a camada de festa desenha as
    # chamas do medidor, as bordas do Fever e a vinheta dos 10 s.
    # Com particulas reduzidas, a borda estatica antiga assume.
    if fever_border != null:
        fever_border.visible = playing and fever.active() and _reduced_particles()
        if fever_border.visible:
            fever_border.modulate.a = 0.85
    if juice != null:
        juice.set_combo_state(
            fever_frame.get_global_rect() if fever_frame != null else Rect2(),
            DopamineRules.flame_level(fever.streak, fever.active())
                if playing else 0,
            playing and fever.active(),
            DopamineRules.urgency(director.time_left) if playing else 0.0)
    # Numero do combo pulsa com o nivel de chama; pilula de moedas
    # pula a cada moeda que chega; relogio pulsa nos ultimos 10 s.
    if fever_frame != null:
        fever_frame.pivot_offset = fever_frame.size * 0.5
        var level := DopamineRules.flame_level(fever.streak, fever.active())
        fever_frame.scale = Vector2.ONE * (1.0 + (0.02 + float(level) * 0.016)
            * (0.5 + 0.5 * sin(animation_clock * 8.5))) if level >= 2 and playing \
            else Vector2.ONE
    coin_pulse = maxf(0.0, coin_pulse - delta * 3.4)
    if coins_panel != null:
        coins_panel.pivot_offset = coins_panel.size * 0.5
        coins_panel.scale = Vector2.ONE * (1.0 + 0.15 * sin(PI * coin_pulse))
    if time_label != null:
        var urgent := DopamineRules.urgency(director.time_left)
        if playing and urgent > 0.0:
            time_label.pivot_offset = time_label.size * 0.5
            time_label.scale = Vector2.ONE * (1.0 + 0.22 * urgent
                * (0.5 + 0.5 * sin(animation_clock * 10.0)))
            if not _urgent_styled:
                _urgent_styled = true
                time_label.add_theme_color_override("font_color", Color("#d63c14"))
        else:
            time_label.scale = Vector2.ONE
            if _urgent_styled:
                _urgent_styled = false
                time_label.remove_theme_color_override("font_color")
    # Contador de moedas persegue o saldo salvo (animado).
    if displayed_coins >= 0.0:
        displayed_coins = DopamineRules.counter_step(
            displayed_coins, float(progress.balance()), delta)
    for id in actors:
        var ring: MeshInstance3D = actors[id]["ring"]
        var locked_now: bool = animation_clock < float(actors[id].get("locked_until", 0.0))
        ring.visible = playing and (int(id) == focused_id or locked_now
            or int(id) == weak_target_id or current_event == "eclipse")
        if ring.visible:
            var ring_pulse := 1.0 + sin(animation_clock * 7.0) * 0.07
            ring.scale = Vector3(ring_pulse, 1.0, ring_pulse)
    if is_instance_valid(hand):
        hand.set_targeting(focused_id >= 0)
        # Keep the fist closed throughout a held rotation, even while the
        # selected cube is temporarily busy (focused_id may become -1).
        var grip_now := playing and inside and not on_ui \
            and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
            and (focused_id >= 0 or action_locked)
        hand.set_gripping(grip_now)
        hand.follow_pointer(mouse)

    if not playing or frozen:
        _update_hud()
        return
    # Congelar o tempo: so o relogio da onda para (director.tick). Fever,
    # animacoes, mecanicas e o jogador seguem normais.
    if freeze_timer > 0.0:
        freeze_timer = maxf(0.0, freeze_timer - delta)
        if freeze_timer == 0.0:
            message_label.text = "❄ O tempo voltou a correr!"
    else:
        director.tick(delta)
    _spawn_one_if_possible()
    if pressed_edge and ground is Vector3 and not on_ui:
        var ready_slime := slime_layer.ready_slime_at(
            Vector2(ground.x, ground.z)) if slime_layer != null else -1
        if ready_slime >= 0:
            _slime_collect(ready_slime)
        var collected_coin := false
        for i in range(rain_coins.size() - 1, -1, -1):
            var coin_root: Node3D = rain_coins[i]["root"]
            if Vector2(ground.x, ground.z).distance_to(
                    Vector2(coin_root.position.x, coin_root.position.z)) < 0.62:
                var coin_pos := coin_root.position
                coin_root.queue_free()
                rain_coins.remove_at(i)
                collected_coin = true
                if _credit_bonus(Mechanics.RAIN_COIN_VALUE, 5000):
                    _slime_gain(slime_team.on_coin())
                    _sound("coins")
                    _spark(coin_pos, "coins")
                    if juice != null:
                        juice.floating_text(_screen_pos(coin_pos + Vector3(0, 0.6, 0)),
                            "+%d" % Mechanics.RAIN_COIN_VALUE, 52)
                    _fly_coins(coin_pos, DopamineRules.scaled_count(5, _reduced_particles(), 2))
                break
        if not collected_coin and focused_id >= 0 and focused_id == weak_target_id:
            _collect_weak_point()
    if focused_id >= 0 and action_cooldown <= 0.0 and mouse_pressed:
        # Escudo e Fugitivo pedem cliques distintos; o resto gira segurando.
        if _needs_click_action(focused_id):
            if pressed_edge:
                solve_actor_move(focused_id)
        else:
            solve_actor_move(focused_id)
    if not action_locked and director.ready_to_finish():
        _finish_wave()
    _update_hud()

## Direct C2 integration-test entry point. The actual mouse path calls this only
## after a valid cursor hover; the function itself guarantees one actor/action.
func solve_actor_move(id: int) -> void:
    if director == null or director.phase != WaveRules.Phase.RUNNING or paused or offers_open or action_locked:
        return
    if not actors.has(id) or director.time_left <= 0.0:
        return
    var item: Dictionary = actors[id]
    var cube: CubeBase = item["cube"]
    if cube.movement_busy or cube.is_solved() or bool(item["awarded"]) \
            or bool(item.get("eaten", false)):
        return
    item["squash_age"] = 0.0 # squash & stretch do clique
    if Mechanics.shield_active(String(item["kind"]), director.wave_index) \
            and item.has("shield") \
            and not (item["shield"] as Mechanics.Shield).broken:
        action_cooldown = 0.12
        var shield: Mechanics.Shield = item["shield"]
        var broke: bool = shield.register_click()
        _refresh_shield_visual(item)
        if is_instance_valid(hand):
            hand.celebrate_gesture()
        if broke:
            _sound("shield_break")
            _spark(item["root"].position + Vector3(0, cube.position.y, 0), "elite")
            if juice != null:
                juice.explode(_screen_pos(item["root"].position
                    + Vector3(0, cube.position.y, 0)), 30, 0)
                juice.floating_text(_screen_pos(item["root"].position
                    + Vector3(0, cube.position.y + 0.5, 0)),
                    "ESCUDO QUEBRADO!", 44, Color("#cdb8ff"))
            _shake(0.7)
            message_label.text = "Escudo quebrado! Agora gire o Blindado."
        else:
            _sound("shield_crack")
            _spark(item["root"].position + Vector3(0, cube.position.y, 0),
                "hit", "RACHOU %d/%d" % [shield.cracks, shield.clicks_required])
            message_label.text = "Escudo rachando: %d/%d cliques — não pare!" % [
                shield.cracks, shield.clicks_required]
        _update_hud()
        return
    if Mechanics.fugitive_active(String(item["kind"]), director.wave_index) \
            and animation_clock >= float(item.get("locked_until", 0.0)):
        action_cooldown = 0.12
        item["locked_until"] = animation_clock + Mechanics.FUGITIVE_LOCK_SECONDS
        if is_instance_valid(hand):
            hand.celebrate_gesture()
        _sound("fugitive_lock")
        _spark(item["root"].position + Vector3(0, cube.position.y, 0),
            "coins", "TRAVADO!")
        message_label.text = "Dourado travado por %ds — resolva agora!" % \
            int(Mechanics.FUGITIVE_LOCK_SECONDS)
        _update_hud()
        return
    action_locked = true
    action_cooldown = maxf(0.16,
        ACTION_INTERVAL * (1.25 if _has_mutator("mao_lenta") else 1.0)
        * float(tree_bonus.get("cooldown_mult", 1.0))
        * (1.0 - 0.08 * build.rank("pulso_agil")
            - progress.cooldown_reduction() - workshop.cooldown_reduction()))
    var grant_extra_move := build.record_action_bonus_move()
    if is_instance_valid(hand):
        hand.celebrate_gesture()
    _sound("turn")
    _spark(actors[id]["root"].position + Vector3(0, cube.position.y, 0), "turn")
    await cube.solve_next_move(ROTATION_DURATION)
    if not is_inside_tree() or not actors.has(id):
        action_locked = false
        return
    if grant_extra_move and not cube.is_solved() and cube.moves_remaining() > 0:
        await cube.solve_next_move(ROTATION_DURATION)
    if not is_inside_tree() or not actors.has(id):
        action_locked = false
        return
    var origin_pos: Vector3 = item["root"].position
    if cube.is_solved() and not bool(item["awarded"]):
        await _resolve_solved_actor(id, 0)
    # Mao dupla (Pacote 2): conta o giro do jogador mesmo se ele resolveu;
    # o vizinho mais proximo ganha 1 giro gratis animado. Sem vizinho
    # elegivel, o giro se perde. Nunca roda com credito pendente/pausa.
    var double_due := build.record_double_hand_turn()
    if double_due and is_inside_tree() and pending_credits.is_empty() \
            and director.phase == WaveRules.Phase.RUNNING:
        await _double_hand_turn(id, origin_pos)
    action_locked = false
    if pending_credits.is_empty() and director.ready_to_finish():
        _finish_wave()
    elif pending_credits.is_empty() and build.pending > 0:
        _show_cards()
    _update_hud()

## Giro gratis (Mao dupla/Bomba) so vale em cubo "girável": nada de premiado,
## resolvido, girando, Blindado com escudo intacto ou Dourado destravado --
## as mecanicas do Pacote 1 continuam pedindo o clique do jogador.
func _free_turn_eligible(id: int) -> bool:
    if not actors.has(id):
        return false
    var item: Dictionary = actors[id]
    var cube: CubeBase = item["cube"]
    return not bool(item["awarded"]) and not bool(item.get("eaten", false)) \
        and not cube.is_solved() \
        and not cube.movement_busy and not _needs_click_action(id)

## Aplica giros gratis animados; se o cubo fechar, a recompensa flui pela
## mesma resolucao do giro do jogador (fever/contrato/divisao/credito unico).
func _apply_free_turns(id: int, turns: int, chain_depth: int) -> void:
    for n in range(turns):
        if not is_inside_tree() or not _free_turn_eligible(id):
            return
        if not pending_credits.is_empty() \
                or director.phase != WaveRules.Phase.RUNNING:
            return
        var item: Dictionary = actors[id]
        var cube: CubeBase = item["cube"]
        _sound("turn")
        _spark(item["root"].position + Vector3(0, cube.position.y, 0), "turn")
        await cube.solve_next_move(FREE_TURN_DURATION)
        if not is_inside_tree() or not actors.has(id):
            return
        if cube.is_solved():
            break
    if actors.has(id):
        var item: Dictionary = actors[id]
        var cube: CubeBase = item["cube"]
        if cube.is_solved() and not bool(item["awarded"]):
            await _resolve_solved_actor(id, chain_depth)

func _double_hand_turn(player_id: int, origin: Vector3) -> void:
    var best_id := -1
    var best_distance := INF
    for nid in actors.keys():
        if int(nid) == player_id or not _free_turn_eligible(int(nid)):
            continue
        var root: Node3D = actors[nid]["root"]
        var distance := Vector2(origin.x, origin.z).distance_to(
            Vector2(root.position.x, root.position.z))
        if distance < best_distance:
            best_distance = distance
            best_id = int(nid)
    if best_id < 0:
        return
    var target: Dictionary = actors[best_id]
    var target_cube: CubeBase = target["cube"]
    _spark(target["root"].position + Vector3(0, target_cube.position.y + 0.4, 0),
        "level", "✋ MÃO DUPLA!")
    message_label.text = "Mão dupla! O vizinho mais próximo girou de graça."
    await _apply_free_turns(best_id, 1, 0)

## Resolucao completa de um cubo fechado, reutilizada pelo giro do jogador,
## pela Mao dupla e pela cadeia do Cubo bomba. Um unico credit_cube por cubo
## (contrato e Espelho entram no mesmo pagamento); pending_credits intacto.
## chain_depth limita a cadeia de explosoes (guarda anti-loop).
func _resolve_solved_actor(id: int, chain_depth: int) -> void:
    if not actors.has(id):
        return
    var item: Dictionary = actors[id]
    var cube: CubeBase = item["cube"]
    if bool(item["awarded"]) or not cube.is_solved():
        return
    var fever_event: Dictionary = fever.on_solve(id)
    combo_streak = fever.streak
    last_solve_time = animation_clock
    best_combo_in_run = maxi(best_combo_in_run,combo_streak)
    var froze_for := 0.0
    if bool(fever_event.get("started",false)):
        _sound("level")
        _spark(item["root"].position + Vector3(0.0,cube.position.y + 0.4,0.0),
            "coins","✦ FEVER ATIVADO! ✦")
        _shake()
        # Congelar o tempo: ativar o Fever para o relogio da onda.
        froze_for = build.freeze_seconds()
        if froze_for > 0.0:
            freeze_timer = maxf(freeze_timer, froze_for)
            _sound("freeze")
            _spark(item["root"].position + Vector3(0.0,cube.position.y + 0.9,0.0),
                "level","❄ TEMPO CONGELADO %ds!" % int(froze_for))
    elif bool(fever_event.get("refreshed",false)):
        _spark(item["root"].position + Vector3(0.0,cube.position.y + 0.4,0.0),
            "coins","FEVER +3 s")
    var recovered: float = float(fever_event.get("seconds",0.0))
    if recovered > 0.0:
        director.time_left = minf(director.wave_start_duration + FeverEngine.MAX_SECONDS_PER_WAVE,
            director.time_left + recovered)
    director.money_modifier = minf(1.5, build.money_bonus(combo_streak)
        + progress.coin_bonus() + workshop.coin_bonus()
        + routes.coin_bonus(director.wave_index) + fever.coin_bonus()
        + PhaseCatalog.coin_bonus(String(phase.get("id", "jardim")))
        + MetaRules.reward_bonus(active_mutators)
        + float(tree_bonus.get("coin_bonus", 0.0)))
    var reward: Dictionary = director.resolve_cube(id)
    if reward.is_empty():
        return
    item["awarded"] = true
    if meta != null:
        if bool(item.get("boss", false)):
            meta.record_boss()
        meta.note_provisional({
            "total_cubes": int(meta.stats["total_cubes"]) \
                + director.wallet.solved,
            "best_combo": best_combo_in_run,
            "fevers": int(meta.stats["fevers"]) + fever.activations,
        })
        _drain_achievement_toasts()
    if _has_mutator("relogio_apertado"):
        var xp_extra := int(round(float(reward["xp"]) * 0.30))
        if xp_extra > 0:
            director.wallet.xp += xp_extra
            reward["xp"] = int(reward["xp"]) + xp_extra
    build.register_xp(director.wallet.xp)
    # Completing a contract increases THIS cube's payout atomically:
    # one credit_cube transaction means no second bonus payout.
    var contract: Dictionary = journal.register_solve(String(item["kind"]), id)
    var extra: int = int(contract["bonus"])
    if extra > 0:
        reward["coins"] = int(reward["coins"]) + extra
        director.wallet.coins += extra
    # Espelho magico: consome 1 carga e dobra o total deste cubo no mesmo
    # credit_cube (sem segundo pagamento; se salvar falhar, o pendente ja
    # guarda o valor dobrado).
    var mirror_used := build.consume_mirror()
    if mirror_used:
        var mirror_extra: int = int(reward["coins"])
        reward["coins"] = int(reward["coins"]) + mirror_extra
        director.wallet.coins += mirror_extra
        _sound("mirror")
    var saved: bool = progress.credit_cube(id, int(reward["coins"]))
    var solved_pos: Vector3 = item["root"].position
    var solved_kind: String = String(item["kind"])
    if saved:
        journal.record_cube(String(item["kind"]), int(progress.data["run_number"]), id)
        # Pacote Dopamina: resolver = explosao. Pop pentatonico pelo
        # combo + explosao pela faixa de valor, pecas coloridas com
        # gravidade, anel/flash, "+N" gigante e moedas em arco ate a
        # pilula (contador anima ate o saldo ja salvo). Hit-stop
        # micro congela os relogios junto: nao rouba tempo da onda.
        var audio := get_node("/root/KubeAudio")
        audio.play_pop(combo_streak, int(reward["coins"]))
        audio.play_explosion(int(reward["coins"]))
        hit_stop_timer = DopamineRules.hit_stop_seconds(
            int(reward["coins"]), _shake_enabled())
        _shake(0.55 + float(DopamineRules.tier_for_value(int(reward["coins"]))) * 0.35)
        var burst_at := _screen_pos(solved_pos + Vector3(0.0, cube.position.y, 0.0))
        var counts := {"coins": 6}
        if juice != null:
            counts = juice.explode(burst_at, int(reward["coins"]), combo_streak)
            juice.floating_text(burst_at, "+%d" % int(reward["coins"]),
                DopamineRules.floating_text_size(int(reward["coins"]), combo_streak))
            juice.floating_text(burst_at + Vector2(0, 62),
                "+%d XP" % int(reward["xp"]), 34, Color("#7df0c8"))
        _fly_coins(solved_pos, int(counts["coins"]))
        _slime_gain(slime_team.on_solve())
        if slime_layer != null:
            slime_layer.celebrate_all()
        if mirror_used:
            _spark(solved_pos + Vector3(0.0, cube.position.y + 0.7, 0.0),
                "coins", "🪞 ESPELHO MÁGICO x2!")
        if fever_label != null:
            fever_label.pivot_offset = fever_label.size * 0.5
            var pulse := create_tween()
            pulse.tween_property(fever_label, "scale", Vector2(1.3, 1.3), 0.09)
            pulse.tween_property(fever_label, "scale", Vector2.ONE, 0.20) \
                .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        message_label.text = "%s resolvido! +%d moedas salvas · +%d XP" % [
            String(director.variant_info(item["kind"])["label"]),
            int(reward["coins"]), int(reward["xp"])
        ]
        if extra > 0:
            message_label.text += " · CONTRATO +%d!" % extra
        if mirror_used:
            message_label.text += " · 🪞 ESPELHO x2!"
        if froze_for > 0.0:
            message_label.text += " · ❄ relógio congelado %ds" % int(froze_for)
        if fever.active():
            message_label.text += " · FEVER x%d  +%d%% moedas" % [combo_streak, int(round(fever.coin_bonus() * 100.0))]
        # Chuva de moedas: moedas coletaveis (+5) ao redor do cubo resolvido,
        # somando com o evento de onda ate o teto do campo.
        var rain_count := build.rain_coins_per_solve()
        if rain_count > 0:
            var spawned_rain := 0
            for n in range(rain_count):
                if rain_coins.size() >= RAIN_COIN_CAP:
                    break
                _spawn_rain_coin(solved_pos)
                spawned_rain += 1
            if spawned_rain > 0:
                message_label.text += " · ☔ +%d moeda(s) no campo!" % spawned_rain
    else:
        _sound("error")
        pending_credits[id] = int(reward["coins"])
        pending_kinds[id] = String(item["kind"])
        paused = true
        message_label.text = "Falha ao salvar +%d moedas. Use 'Tentar salvar'." % int(reward["coins"])
    _remove_actor(id)
    if saved and Mechanics.splits(solved_kind, director.wave_index):
        for side in [-1.0, 1.0]:
            var child_ticket: Dictionary = director.add_dynamic_actor(
                Mechanics.SPLIT_CHILD_KIND)
            if not child_ticket.is_empty():
                var child_pos := Mechanics.clamp_field(Vector2(
                    solved_pos.x + side * 0.95, solved_pos.z + 0.38))
                _spawn_actor(child_ticket, child_pos, {"child": true})
        _sound("split")
        message_label.text = "Dividiu! Resolva os 2 cubinhos para fechar a onda."
    # Cubo bomba: vizinhos no raio (inclusive os cubinhos da divisao) ganham
    # giros gratis e podem resolver em cadeia, ate BOMB_MAX_CHAIN explosoes.
    if saved and build.bomb_turns() > 0 and chain_depth < BOMB_MAX_CHAIN \
            and pending_credits.is_empty() \
            and director.phase == WaveRules.Phase.RUNNING:
        var neighbors: Array = []
        for nid in actors.keys():
            if not _free_turn_eligible(int(nid)):
                continue
            var neighbor_root: Node3D = actors[nid]["root"]
            var distance := Vector2(solved_pos.x, solved_pos.z).distance_to(
                Vector2(neighbor_root.position.x, neighbor_root.position.z))
            if distance <= build.bomb_radius():
                neighbors.append([distance, int(nid)])
        if not neighbors.is_empty():
            neighbors.sort_custom(
                func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
            _sound("bomb")
            _shake()
            _spark(solved_pos + Vector3(0.0, 0.8, 0.0), "elite", "💥 CUBO BOMBA!")
            message_label.text += " · 💥 BOMBA nos vizinhos!"
            for entry in neighbors:
                await _apply_free_turns(int(entry[1]), build.bomb_turns(),
                    chain_depth + 1)
                if not is_inside_tree() or not pending_credits.is_empty():
                    break

func _display_final_report() -> void:
    # Reaching victory/defeat is authoritative; exiting mid-run doesn't get a medal.
    if director == null or not director.is_finished():
        return
    var raw := {
        "run_id":int(progress.data.get("run_number",0)),
        "result":"victory" if director.phase == WaveRules.Phase.VICTORY else "defeat",
        "mode":challenge.active_mode, "date":challenge.active_date,
        "seed":run_seed, "finished_at":Time.get_datetime_string_from_system(),
        "wave":director.wave_index+1, "cubes":director.wallet.solved,
        "coins":director.wallet.coins, "xp":director.wallet.xp,
        "combo":best_combo_in_run, "contracts":journal.completed_contracts(),
        "fevers":fever.activations, "skills":build.offers_taken,
        "stability":director.stability
    }
    final_record = raw.duplicate(true)
    var medal: String = HistoryScript.medal_for(raw)
    medal_label.text = "✦ " + HistoryScript.medal_title(medal) + " ✦"
    medal_details.text = (
        "%d CUBOS   ·   +%d MOEDAS   ·   COMBO x%d\n" +
        "%d CONTRATOS   ·   %d FEVER   ·   %d CARTAS"
    ) % [
        int(raw["cubes"]),int(raw["coins"]),int(raw["combo"]),
        int(raw["contracts"]),int(raw["fevers"]),int(raw["skills"])
    ]
    medal_panel.visible = true
    summary_panel.custom_minimum_size.x = 510
    var frame := StyleBoxFlat.new()
    frame.bg_color = Color("#fff0c9") if medal == "gold" else (
        Color("#e8f1f5") if medal == "silver" else (
            Color("#f4e3d0") if medal == "bronze" else Color("#e4f0e8")))
    frame.border_color = Color("#daa541") if medal == "gold" else (
        Color("#8babb9") if medal == "silver" else (
            Color("#ba885f") if medal == "bronze" else Color("#86ab95")))
    frame.set_border_width_all(3)
    frame.set_corner_radius_all(15)
    frame.content_margin_left = 12
    frame.content_margin_right = 12
    frame.content_margin_top = 12
    frame.content_margin_bottom = 12
    frame.shadow_color = Color("#334237",0.16)
    frame.shadow_size = 3
    medal_panel.add_theme_stylebox_override("panel",frame)
    if not history.record_finish(raw):
        summary_body.text += "\nAVISO: " + history.last_error

func _finish_wave() -> void:
    if action_locked or director == null or not pending_credits.is_empty():
        return
    # Justica com o jogador: kubo ja MONTADO dentro do slime quando o
    # relogio zera e auto-coletado antes do resumo (nao vira penalidade).
    # Kubo ainda montando conta como nao resolvido, como no campo.
    if slime_layer != null:
        var ready_any := false
        for i in range(slime_team.count()):
            if not slime_layer.ready_ids(i).is_empty():
                ready_any = true
        if ready_any and director.time_left <= 0.0:
            action_locked = true
            for i in range(slime_team.count()):
                while not slime_layer.ready_ids(i).is_empty():
                    var rid := int(slime_layer.ready_ids(i)[0])
                    slime_layer.remove_carried(rid)
                    if actors.has(rid):
                        await _resolve_solved_actor(rid, 0)
                    if not is_inside_tree() or not pending_credits.is_empty():
                        break
            action_locked = false
            if not pending_credits.is_empty():
                return
    var summary: Dictionary = director.finish_wave()
    if summary.is_empty():
        return
    if not progress.update_record(director.wave_index + 1, director.wallet.solved,
            best_combo_in_run):
        message_label.text = "Aviso: não foi possível salvar um recorde."
    _clear_actors()
    _clear_rain_coins()
    _clear_weak_point()
    if juice != null:
        juice.clear_all()
    freeze_timer = 0.0
    current_event = ""
    if eclipse_dim != null:
        eclipse_dim.visible = false
    if fever_border != null:
        fever_border.visible = false
    paused = false
    if int(summary["unresolved"]) > 0:
        _sound("error")
        _spark(Vector3.ZERO, "hit", "-%d estabilidade" % int(summary["penalty"]))
        _shake()
    elif director.phase == WaveRules.Phase.VICTORY:
        _sound("victory")
        _spark(Vector3.ZERO, "level")
        if juice != null:
            juice.confetti_rain(170)
            juice.fly_coins(Vector2(640, 300), _coin_pill_center(),
                DopamineRules.scaled_count(12, _reduced_particles(), 4))
        # Sem banner: o titulo do resumo ja grita a vitoria; a chuva
        # de confete/moedas e a festa por cima dele.
    elif director.phase == WaveRules.Phase.DEFEAT:
        _sound("error")
        if result_dim != null:
            result_dim.color = Color(0.03, 0.05, 0.12, 0.80)
        if juice != null:
            juice.set_combo_state(Rect2(), 0, false, 0.0)
    else:
        _sound("wave")
        _spark(Vector3.ZERO, "wave", "ONDA CONCLUÍDA")
        if juice != null and not _reduced_particles():
            juice.confetti_rain(46)
    combo_streak = 0
    fever.reset_wave()
    routes.clear_after_wave()
    if director.phase == WaveRules.Phase.BETWEEN:
        routes.prepare(director.wave_index)
    if director.is_finished():
        build.discard_pending()
        _record_challenge_if_needed()
        _record_meta_finish(
            director.phase == WaveRules.Phase.VICTORY)
        _drain_achievement_toasts()
    summary_title.text = "DERROTA" if director.phase == WaveRules.Phase.DEFEAT else (
        "VITÓRIA! 10 ONDAS!" if director.phase == WaveRules.Phase.VICTORY else "ONDA CONCLUÍDA"
    )
    summary_body.text = (
        "Onda %d/%d  |  Resolvidos %d/%d\n" +
        "Cubos não resolvidos: %d  ·  Não exibidos: %d\n" +
        "Estabilidade: %d  (-%d)\n" +
        "Moedas: %d  ·  XP: %d  ·  Cartas: %d"
    ) % [
        summary["wave"], director.waves.size(), summary["resolved"],
        summary["spawned"], summary["unresolved"], summary["unseen"],
        summary["stability"], summary["penalty"], summary["coins"], summary["xp"], build.offers_taken
    ]
    if not active_mutators.is_empty():
        summary_body.text += "\nMutadores: %s · +%d%% moedas" % [
            MetaRules.mutator_summary(active_mutators),
            int(round(MetaRules.reward_bonus(active_mutators) * 100.0))]
    if director.is_finished() and not new_unlocks_run.is_empty():
        var unlock_names: Array[String] = []
        for unlock_id in new_unlocks_run:
            var entry: Dictionary = MetaRules.unlock_by_id(unlock_id)
            if not entry.is_empty():
                unlock_names.append(String(entry["name"]))
        summary_body.text += "\n★ DESBLOQUEOU: %s (celebração na hub!)" % \
            " · ".join(unlock_names)
        _sound("unlock")
    if director.is_finished() and not new_achievements_run.is_empty():
        var ach_names: Array[String] = []
        var ach_stars := 0
        for ach_id in new_achievements_run:
            var ach := ProgressRules.achievement_by_id(ach_id)
            if not ach.is_empty():
                ach_names.append(String(ach["name"]))
                ach_stars += ProgressRules.stars_of(ach)
        summary_body.text += "\n🏅 CONQUISTAS: %s (+%d Estrelas)" % [
            " · ".join(ach_names), ach_stars]
    if bool(summary.get("act_break", false)) and director.phase == WaveRules.Phase.BETWEEN:
        summary_body.text += "\nMini-chefe vencido! Respiro do Ato 2: +%d estabilidade." % \
            int(summary.get("healed", 0))
    summary_button.text = "Próxima onda" if director.phase == WaveRules.Phase.BETWEEN else "Voltar à hub"
    if director.is_finished():
        _display_final_report()
    workshop_button.visible = director.phase == WaveRules.Phase.BETWEEN
    route_button.visible = routes.is_pending() and director.phase == WaveRules.Phase.BETWEEN
    if routes.is_pending():
        summary_button.text = "ESCOLHER ROTA  →"
    _set_summary_visible(true)
    _update_hud()

func _start_next_wave() -> void:
    if routes.is_pending():
        _open_route_offer()
        return
    routes.apply_next(director)
    if not director.begin_next_wave():
        return
    _hide_routes()
    _hide_workshop()
    var delta_time: float = workshop.next_wave_time() + routes.time_delta(director.wave_index) \
        + PhaseCatalog.wave_time_delta(String(phase.get("id", "jardim")))
    director.time_left = maxf(8.0,
        (director.time_left + delta_time) * _mutator_time_scale())
    director.wave_start_duration = director.time_left
    var delta_stability: int = routes.stability_delta(director.wave_index)
    director.stability = clampi(director.stability + delta_stability,1,director.stability_cap)
    message_label.text = "Nova onda! Cubos mais desafiadores surgiram."
    if not routes.name_of_active(director.wave_index).is_empty():
        message_label.text = "ROTA ATIVA  ·  " + routes.name_of_active(director.wave_index)
    _sound("wave")
    _start_wave_effects()
    focused_id = -1
    action_cooldown = 0.0
    _spawn_one_if_possible()
    _update_hud()

func _continue_from_summary() -> void:
    if director.phase == WaveRules.Phase.BETWEEN:
        if routes.is_pending():
            _open_route_offer()
            return
        _set_summary_visible(false)
        if build.pending > 0:
            advance_after_offers = true
            _show_cards()
        else:
            _start_next_wave()
    elif director.is_finished():
        _return_hub()

func _toggle_pause() -> void:
    if director == null or director.phase != WaveRules.Phase.RUNNING or offers_open or action_locked:
        return
    paused = not paused
    _sound("tap")
    pause_button.text = "▶" if paused else "⏸"
    pause_button.tooltip_text = "Continuar" if paused else "Pausar"
    message_label.text = "PAUSADO — o relógio parou." if paused else "Jogo retomado!"
    _update_hud()

func _update_hud() -> void:
    if director == null or wave_label == null:
        return
    if mode_label != null and challenge != null:
        mode_label.text = challenge.current_label()
    wave_label.text = "⚑ ONDA %d/%d" % [
        maxi(1, director.wave_index + 1), director.waves.size()
    ]
    time_label.text = "⏱ %ds%s" % [ceili(director.time_left), " ⏸" if paused else ""]
    if freeze_timer > 0.0:
        time_label.text += " ❄ CONGELADO %ds" % ceili(freeze_timer)
    if time_bar != null:
        var wave_time: float = float(director.definition().get("duration", 45.0))
        time_bar.max_value = maxf(8.0, wave_time + build.time_bonus() + workshop.next_wave_time()
            + maxf(0.0,routes.time_delta(director.wave_index))
            + PhaseCatalog.wave_time_delta(String(phase.get("id", "jardim"))))
        time_bar.value = director.time_left
    stability_label.text = "♥ %d/%d" % [director.stability, director.stability_cap]
    if stability_bar != null:
        stability_bar.max_value = director.stability_cap
        stability_bar.value = director.stability
    if wave_bar != null:
        wave_bar.max_value = maxi(1, director.total_expected())
        wave_bar.value = director.wave_resolved
    stats_label.text = "◆ NV %d · XP %d" % [build.xp_level, director.wallet.xp]
    if build.mirror_charges > 0:
        stats_label.text += " · 🪞 ESPELHO x%d" % build.mirror_charges
    if xp_bar != null:
        var thresholds: Array = Build.XP_THRESHOLDS
        var level_index: int = clampi(build.xp_level - 1, 0, thresholds.size())
        var prev_xp: int = int(thresholds[level_index - 1]) if level_index > 0 else 0
        var next_xp: int = int(thresholds[level_index]) if level_index < thresholds.size() else prev_xp + 1
        xp_bar.min_value = prev_xp
        xp_bar.max_value = maxi(prev_xp + 1, next_xp)
        xp_bar.value = director.wallet.xp
    if bank_label != null:
        if displayed_coins < 0.0 or displayed_coins > float(progress.balance()):
            displayed_coins = float(progress.balance())
        bank_label.text = "✦ %d MOEDAS" % int(round(displayed_coins))
        if coins_sub_label != null:
            coins_sub_label.text = "%d livres p/ oficina" % workshop.available(
                director.wallet.coins, progress.balance())
    if contract_label != null and journal != null:
        var next_goal := ""
        for entry in journal.contract_status():
            if not bool(entry["complete"]):
                next_goal = "%s %d/%d" % [
                    String(entry["title"]), int(entry["progress"]), int(entry["goal"])
                ]
                break
        contract_label.text = "◆ CONTRATOS %d/3" % journal.completed_contracts()
        if not next_goal.is_empty():
            contract_label.text += "  ·  " + next_goal
    if fever_label != null and fever != null:
        if fever.active():
            fever_label.text = "✦ FEVER  ·  x%d" % fever.streak
            fever_hint.text = "%.1f s  ·  +%d%%" % [fever.seconds_left(), int(round(fever.coin_bonus() * 100.0))]
            fever_bar.max_value = FeverEngine.FEVER_DURATION
            fever_bar.value = fever.seconds_left()
        else:
            fever_label.text = "◆ COMBO x%d" % fever.streak
            fever_hint.text = "%d/%d FEVER" % [fever.progress_to_fever(),
                fever.start_at]
            fever_bar.max_value = fever.start_at
            fever_bar.value = fever.progress_to_fever()
        if _fever_styled != fever.active():
            _style_fever_panel(fever.active())
    if mutator_panel != null:
        mutator_panel.visible = not active_mutators.is_empty() \
            and director.phase == WaveRules.Phase.RUNNING
        if mutator_panel.visible:
            mutator_label.text = "MUTADOR  %s  ·  +%d%%" % [
                MetaRules.mutator_summary(active_mutators),
                int(round(MetaRules.reward_bonus(active_mutators)
                    * 100.0))]
    if route_status != null:
        var name: String = routes.name_of_active(director.wave_index)
        route_status.visible = not name.is_empty() and director.phase == WaveRules.Phase.RUNNING
        route_status.text = "◈ ROTA  ·  " + name if route_status.visible else ""
        if route_panel != null:
            route_panel.visible = route_status.visible
    _refresh_skill_icons()
    if retry_button != null:
        retry_button.disabled = pending_credits.is_empty()
        retry_button.visible = not pending_credits.is_empty()
    if details_label != null:
        var lines: Array[String] = []
        lines.append("Fase %d · %s — %s" % [int(phase.get("number", 1)),
            String(phase.get("name", "")), String(phase.get("modifier", ""))])
        lines.append("Cubos nesta onda: %d/%d resolvidos" % [
            director.wave_resolved, director.total_expected()])
        if journal != null:
            for entry in journal.contract_status():
                lines.append("  %s %s %d/%d · +%d moedas" % [
                    "✓" if bool(entry["complete"]) else "·", String(entry["title"]),
                    int(entry["progress"]), int(entry["goal"]), int(entry["reward"])])
        lines.append("Combo x%d · %d poderes ativos" % [
            combo_streak, skill_slots.get_child_count() if skill_slots != null else 0])
        lines.append("Recompensas: Dourado 32 · Blindado 30")
        lines.append("Mestre 4×4 68 · Titã 5×5 110 moedas")
        lines.append("10 ondas em 2 atos · mini-chefe na 5, chefe final na 10")
        if not active_mutators.is_empty():
            lines.append("Mutadores: %s (+%d%% moedas)" % [
                MetaRules.mutator_summary(active_mutators),
                int(round(MetaRules.reward_bonus(active_mutators)
                    * 100.0))])
            for mutator_id in active_mutators:
                var mutator_entry: Dictionary = \
                    MetaRules.mutator_by_id(mutator_id)
                lines.append("  %s — %s" % [
                    String(mutator_entry.get("name", "")),
                    String(mutator_entry.get("detail", ""))])
        if not current_event.is_empty():
            lines.append("Evento da onda: %s" % String(
                Mechanics.EVENT_INFO[current_event]["title"]))
        lines.append("Dourado foge (clique p/ travar) · escudo = 3 cliques")
        lines.append("Ponto fraco +%d · Mestre/Titã do Ato 2 se divide" % \
            Mechanics.WEAK_POINT_COINS)
        if build.offers_taken > 0:
            lines.append("Cartas: " + build.active_description())
        if meta != null and not meta.tree_nodes.is_empty():
            lines.append("Árvore de progressão (★ %d livres):" \
                % meta.stars_balance())
            for line in ProgressRules.bonus_summary(meta.tree_nodes):
                lines.append("  🌳 " + line)
        details_label.text = "\n".join(lines)
    if focused_id >= 0 and actors.has(focused_id):
        var item: Dictionary = actors[focused_id]
        var cube: CubeBase = item["cube"]
        var target_name: String = String(director.variant_info(item["kind"])["label"])
        if bool(item.get("giant", false)):
            target_name = "Cubo Gigante"
        elif bool(item.get("child", false)):
            target_name = "Cubinho da divisão"
        target_label.text = "Alvo: %s  ·  %d giros" % [target_name, cube.moves_remaining()]
        if Mechanics.shield_active(String(item["kind"]), director.wave_index) \
                and item.has("shield") \
                and not (item["shield"] as Mechanics.Shield).broken:
            target_label.text += "  ·  ESCUDO %d/%d" % [
                (item["shield"] as Mechanics.Shield).cracks,
                (item["shield"] as Mechanics.Shield).clicks_required]
        elif Mechanics.fugitive_active(String(item["kind"]), director.wave_index):
            target_label.text += "  ·  TRAVADO!" if animation_clock < \
                float(item.get("locked_until", 0.0)) else "  ·  FUGE! Clique p/ travar"
        if focused_id == weak_target_id:
            target_label.text += "  ·  PONTO FRACO +%d" % _weak_coins()
        if target_panel != null:
            target_panel.visible = true
    elif target_panel != null:
        target_panel.visible = false
    if pause_button != null:
        pause_button.text = "▶" if paused else "⏸"
        pause_button.tooltip_text = "Continuar" if paused else "Pausar"

func _exit_tree() -> void:
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
