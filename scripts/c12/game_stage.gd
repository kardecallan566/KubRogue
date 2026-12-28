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
const ACTION_INTERVAL := 0.34
const ROTATION_DURATION := 0.26
const TARGET_RADIUS := 0.95
const MAX_CUBES := 4

var effects: Control
var camera_home := Vector3.ZERO
var shake_timer := 0.0
var shake_duration := 0.24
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
    phase = PhaseCatalog.selected()
    _build_light_and_camera()
    _build_hud()
    build = Build.new()
    director = WaveRules.new(build)
    workshop = Workshop.new()
    routes = RouteService.new()
    fever = FeverEngine.new()
    camera_home = camera.position
    restart_run()

func _sound(kind: String) -> void:
    get_node("/root/KubeAudio").play_sfx(kind)

func _spark(world: Vector3, kind: String, caption: String = "") -> void:
    if camera != null and effects != null:
        effects.burst(camera.unproject_position(world), kind, caption)

func _shake() -> void:
    if bool(progress.data["settings"].get("screen_shake", false)):
        shake_timer = shake_duration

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
    wave_label = _add_label(wave_head, "⚑ ONDA 1/5", 16)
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
    skill_slots.columns = 8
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
    panel.custom_minimum_size = Vector2(690,0)
    workshop_center.add_child(panel)
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation",10)
    panel.add_child(body)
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
    if not build.select_card(build.current_offer[index]):
        return
    _sound("tap")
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
    shake_timer = 0.0
    camera.position = camera_home
    # Recreate the director so temporary Golden Route substitutions cannot
    # leak into the next run; then seed the build AFTER the C3 constructor.
    director = WaveRules.new(build)
    build.reset(run_seed)
    workshop.begin_run()
    workshop.discount_rate = PhaseCatalog.workshop_discount(String(phase.get("id", "jardim")))
    routes.begin_run(run_seed)
    fever.begin_run()
    final_record.clear()
    if medal_panel != null:
        medal_panel.visible = false
    if summary_panel != null:
        summary_panel.custom_minimum_size.x = 430
    _hide_routes()
    _hide_workshop()
    director.stability_cap = progress.stability_max()
    director.start_run()
    var phase_time := PhaseCatalog.wave_time_delta(String(phase.get("id", "jardim")))
    if phase_time != 0.0:
        director.time_left = maxf(8.0, director.time_left + phase_time)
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
    var p: Vector2 = proposed
    var ticket: Dictionary = director.spawn_next()
    if ticket.is_empty():
        return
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
    cube.scale = Vector3.ONE * scale_size
    if kind == "master4" or kind == "master5":
        cube.position.y = float(cube.call("visual_height")) * scale_size * 0.5
    else:
        cube.position.y = (cube.CELL + cube.STEP * (2.0 if kind == "elite" else 1.0)) * scale_size * 0.5
    root.add_child(cube)
    # Two distinct challenges, no HP: 2-4 legal inverses vs 5-8.
    var depth := director.scramble_depth(kind, id, build.reinforced_reduction())
    cube.scramble_now(depth, run_seed + 1000 + id * 73 + director.wave_index * 109)
    # Avoid a trivially solved cube yielding free money.
    var attempts := 0
    while cube.is_solved() and attempts < 10:
        cube.scramble_now(depth + 1, run_seed + 9000 + id * 97 + attempts)
        attempts += 1
    if kind == "reinforced":
        var dark := StandardMaterial3D.new()
        dark.albedo_color = Color("#404168")
        dark.roughness = 0.44
        for body in cube.body_nodes:
            body.material_override = dark
    var shadow := MeshInstance3D.new()
    shadow.name = "ContactShadow"
    var shadow_mesh := SphereMesh.new()
    shadow_mesh.radius = 0.78 if kind == "elite" else 0.62
    shadow_mesh.height = 0.05
    shadow.mesh = shadow_mesh
    var shadow_material := StandardMaterial3D.new()
    shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    shadow_material.albedo_color = Color(0.05, 0.10, 0.05, 0.30)
    shadow.material_override = shadow_material
    shadow.position = Vector3(0.10, 0.02, 0.10)
    shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(shadow)
    var ring := MeshInstance3D.new()
    ring.name = "TargetRing"
    var mesh := TorusMesh.new()
    mesh.inner_radius = 0.92 if kind == "elite" else 0.68
    mesh.outer_radius = 1.02 if kind == "elite" else 0.76
    ring.mesh = mesh
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color("#e8b5ff") if kind == "elite" else (Color("#f4d36f") if kind == "reinforced" else Color("#e9fff0"))
    ring.material_override = material
    ring.position = Vector3(0, 0.055, 0)
    ring.visible = false
    root.add_child(ring)
    var accent = SpecialVisuals.apply(root, cube, kind)
    actors[id] = {
        "root": root, "cube": cube, "ring": ring,
        "kind": kind, "home": Vector2(p.x, p.y),
        "awarded": false, "accent": accent
    }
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
    _spark(root.position + Vector3(0, cube.position.y, 0),
        "elite" if kind in ["elite", "armored", "master4", "master5"] else ("coins" if kind == "golden" else "turn"),
        spawn_title)
    _update_hud()

func _remove_actor(id: int) -> void:
    if not actors.has(id):
        return
    var root: Node3D = actors[id]["root"]
    actors.erase(id)
    if is_instance_valid(root):
        root.queue_free()
    if focused_id == id:
        focused_id = -1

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
        if cubie.movement_busy or cubie.is_solved() or bool(item["awarded"]):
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
    if shake_timer > 0.0:
        shake_timer = maxf(0.0, shake_timer - delta)
        var damp := shake_timer / shake_duration
        var drift := Vector3(sin(animation_clock * 73.0), 0.0,
            cos(animation_clock * 58.0)) * (0.072 * damp)
        camera.position = camera_home + drift
    elif camera.position.distance_to(camera_home) > 0.0001:
        camera.position = camera_home
    var mouse := get_viewport().get_mouse_position()
    var inside := get_viewport().get_visible_rect().has_point(mouse)
    var on_ui := _pointer_on_ui()
    var playing := director.phase == WaveRules.Phase.RUNNING and not paused and not offers_open
    if playing:
        animation_clock += delta
        var just_ended: bool = fever.tick(delta)
        combo_streak = fever.streak
        if just_ended:
            message_label.text = "FEVER encerrado. Encadeie mais cubos!"
            _sound("tap")
    if is_instance_valid(hand):
        hand.follow_pointer(mouse)
        hand.visible = inside and not on_ui and playing
    var desired_cursor := Input.MOUSE_MODE_HIDDEN if inside and not on_ui and playing else Input.MOUSE_MODE_VISIBLE
    if Input.mouse_mode != desired_cursor:
        Input.set_mouse_mode(desired_cursor)

    for id in actors:
        var item: Dictionary = actors[id]
        var root: Node3D = item["root"]
        if playing and item["kind"] == "reinforced":
            var home: Vector2 = item["home"]
            root.position.x = home.x + sin(animation_clock * 0.8 + float(id)) * 0.10
            root.position.z = home.y + cos(animation_clock * 0.6 + float(id)) * 0.10
        if playing and item.has("accent") and is_instance_valid(item["accent"]):
            var accent: Node3D = item["accent"]
            accent.rotation.y = sin(animation_clock * 1.7 + float(id)) * 0.12
            accent.position.y = sin(animation_clock * 2.4 + float(id)) * 0.04

    var next_target := -1
    var ground: Variant = _cursor_ground_point()
    if playing and inside and not on_ui and ground is Vector3 and not action_locked:
        next_target = _find_target(ground)
    if focused_id != next_target:
        focused_id = next_target
        _update_hud()
    for id in actors:
        var ring: MeshInstance3D = actors[id]["ring"]
        ring.visible = playing and int(id) == focused_id
    if is_instance_valid(hand):
        hand.set_targeting(focused_id >= 0)
        # Keep the fist closed throughout a held rotation, even while the
        # selected cube is temporarily busy (focused_id may become -1).
        var grip_now := playing and inside and not on_ui \
            and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
            and (focused_id >= 0 or action_locked)
        hand.set_gripping(grip_now)
        hand.follow_pointer(mouse)

    if not playing:
        return
    director.tick(delta)
    _spawn_one_if_possible()
    if focused_id >= 0 and action_cooldown <= 0.0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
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
    if cube.movement_busy or cube.is_solved() or bool(item["awarded"]):
        return
    action_locked = true
    action_cooldown = maxf(0.16,
        ACTION_INTERVAL * (1.0 - 0.08 * build.rank("pulso_agil")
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
    if cube.is_solved() and not bool(item["awarded"]):
        var fever_event: Dictionary = fever.on_solve(id)
        combo_streak = fever.streak
        last_solve_time = animation_clock
        best_combo_in_run = maxi(best_combo_in_run,combo_streak)
        if bool(fever_event.get("started",false)):
            _sound("level")
            _spark(item["root"].position + Vector3(0.0,cube.position.y + 0.4,0.0),
                "coins","✦ FEVER ATIVADO! ✦")
            _shake()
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
            + PhaseCatalog.coin_bonus(String(phase.get("id", "jardim"))))
        var reward: Dictionary = director.resolve_cube(id)
        if not reward.is_empty():
            item["awarded"] = true
            build.register_xp(director.wallet.xp)
            # Completing a contract increases THIS cube's payout atomically:
            # one credit_cube transaction means no second bonus payout.
            var contract: Dictionary = journal.register_solve(String(item["kind"]), id)
            var extra: int = int(contract["bonus"])
            if extra > 0:
                reward["coins"] = int(reward["coins"]) + extra
                director.wallet.coins += extra
            var saved: bool = progress.credit_cube(id, int(reward["coins"]))
            if saved:
                journal.record_cube(String(item["kind"]), int(progress.data["run_number"]), id)
                _sound("solved")
                _sound("coins")
                _spark(item["root"].position + Vector3(0.0, cube.position.y, 0.0),
                    "solved", "+%d moedas  +%d XP" % [int(reward["coins"]), int(reward["xp"])])
                message_label.text = "%s resolvido! +%d moedas salvas · +%d XP" % [
                    String(director.variant_info(item["kind"])["label"]),
                    int(reward["coins"]), int(reward["xp"])
                ]
                if extra > 0:
                    message_label.text += " · CONTRATO +%d!" % extra
                if fever.active():
                    message_label.text += " · FEVER x%d  +20%% moedas" % combo_streak
            else:
                _sound("error")
                pending_credits[id] = int(reward["coins"])
                pending_kinds[id] = String(item["kind"])
                paused = true
                message_label.text = "Falha ao salvar +%d moedas. Use 'Tentar salvar'." % int(reward["coins"])
            _remove_actor(id)
    action_locked = false
    if pending_credits.is_empty() and director.ready_to_finish():
        _finish_wave()
    elif pending_credits.is_empty() and build.pending > 0:
        _show_cards()
    _update_hud()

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
    var summary: Dictionary = director.finish_wave()
    if summary.is_empty():
        return
    if not progress.update_record(director.wave_index + 1, director.wallet.solved,
            best_combo_in_run):
        message_label.text = "Aviso: não foi possível salvar um recorde."
    _clear_actors()
    paused = false
    if int(summary["unresolved"]) > 0:
        _sound("error")
        _spark(Vector3.ZERO, "hit", "-%d estabilidade" % int(summary["penalty"]))
        _shake()
    elif director.phase == WaveRules.Phase.VICTORY:
        _sound("victory")
        _spark(Vector3.ZERO, "level", "VITÓRIA!")
    else:
        _sound("wave")
        _spark(Vector3.ZERO, "wave", "ONDA CONCLUÍDA")
    combo_streak = 0
    fever.reset_wave()
    routes.clear_after_wave()
    if director.phase == WaveRules.Phase.BETWEEN:
        routes.prepare(director.wave_index)
    if director.is_finished():
        build.discard_pending()
        _record_challenge_if_needed()
    summary_title.text = "DERROTA" if director.phase == WaveRules.Phase.DEFEAT else (
        "VITÓRIA! 5 ONDAS!" if director.phase == WaveRules.Phase.VICTORY else "ONDA CONCLUÍDA"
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
    director.time_left = maxf(8.0,director.time_left + delta_time)
    director.wave_start_duration = director.time_left
    var delta_stability: int = routes.stability_delta(director.wave_index)
    director.stability = clampi(director.stability + delta_stability,1,director.stability_cap)
    message_label.text = "Nova onda! Cubos mais desafiadores surgiram."
    if not routes.name_of_active(director.wave_index).is_empty():
        message_label.text = "ROTA ATIVA  ·  " + routes.name_of_active(director.wave_index)
    _sound("wave")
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
    if xp_bar != null:
        var thresholds: Array = Build.XP_THRESHOLDS
        var level_index: int = clampi(build.xp_level - 1, 0, thresholds.size())
        var prev_xp: int = int(thresholds[level_index - 1]) if level_index > 0 else 0
        var next_xp: int = int(thresholds[level_index]) if level_index < thresholds.size() else prev_xp + 1
        xp_bar.min_value = prev_xp
        xp_bar.max_value = maxi(prev_xp + 1, next_xp)
        xp_bar.value = director.wallet.xp
    if bank_label != null:
        bank_label.text = "✦ %d MOEDAS" % progress.balance()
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
            fever_label.text = "✦ FEVER  ·  COMBO x%d" % fever.streak
            fever_hint.text = "%.1f s  ·  +20%%" % fever.seconds_left()
            fever_bar.max_value = FeverEngine.FEVER_DURATION
            fever_bar.value = fever.seconds_left()
        else:
            fever_label.text = "◆ COMBO x%d" % fever.streak
            fever_hint.text = "%d/4 FEVER" % fever.progress_to_fever()
            fever_bar.max_value = FeverEngine.START_AT
            fever_bar.value = fever.progress_to_fever()
        if _fever_styled != fever.active():
            _style_fever_panel(fever.active())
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
        details_label.text = "\n".join(lines)
    if focused_id >= 0 and actors.has(focused_id):
        var item: Dictionary = actors[focused_id]
        var cube: CubeBase = item["cube"]
        target_label.text = "Alvo: %s  ·  %d giros" % [
            String(director.variant_info(item["kind"])["label"]),
            cube.moves_remaining()
        ]
        if target_panel != null:
            target_panel.visible = true
    elif target_panel != null:
        target_panel.visible = false
    if pause_button != null:
        pause_button.text = "▶" if paused else "⏸"
        pause_button.tooltip_text = "Continuar" if paused else "Pausar"

func _exit_tree() -> void:
    Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
