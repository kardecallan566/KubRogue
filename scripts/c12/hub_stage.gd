extends Control
class_name KubRogueC12Hub
const HistoryScript = preload("res://scripts/c12/history_service.gd")
const JournalScript = preload("res://scripts/c8/journal_service.gd")
const ChallengeScript = preload("res://scripts/c6/challenge_service.gd")
const VisualTheme = preload("res://scripts/c5/ui_skin.gd")
const CubePreview = preload("res://scripts/c8/species_preview.gd")
const PhaseCatalog = preload("res://scripts/fases/phase_catalog.gd")
const HubWidgets = preload("res://scripts/fases/hub_widgets.gd")
const FontService = preload("res://scripts/fases/font_service.gd")
const MetaRules = preload("res://scripts/pacote3/meta_rules.gd")
const MetaScript = preload("res://scripts/pacote3/meta_service.gd")
const Juice = preload("res://scripts/dopamina/juice_layer.gd")
## Pacote 3.5: conquistas + arvore de progressao.
const ProgressRules = preload("res://scripts/pacote35/progress_rules.gd")
const ProgressWidgets = preload("res://scripts/pacote35/progress_widgets.gd")
const TreeView = preload("res://scripts/pacote35/tree_view.gd")
## Explicit script dependency so 'godot .' works with a fresh .godot/ cache.
## The autoload is still registered as /root/KubeSession in project.godot.
const ProgressScript = preload("res://scripts/c4/progress_service.gd")
## C5 UI: palette and scroll have no dependency on imported textures or fonts.
## Sound is provided by the KubeAudio autoload and obeys persisted settings.
## Original KubRogue hub with a light geometric garden theme.
## Legacy permanent upgrades are preserved in old saves; C8 no longer offers purchases.\n## Skill upgrades are selected while playing.
var session: ProgressScript
var challenge: ChallengeScript
var journal: JournalScript
var history: HistoryScript
var collection_label: Label
var daily_label: Label
var wallet_label: Label
var records_label: Label
var feedback_label: Label
var dialog_dim: ColorRect
var dialog_center: CenterContainer
var modal_panel: PanelContainer
var modal_scroll: ScrollContainer
var dialog_box: VBoxContainer
var phase_buttons: Dictionary = {}
var logo_letters: Array[Label] = []
var logo_base_y: Array[float] = []
var play_button: Button
var hub_time := 0.0
var hovered_button: Button
## Pacote 3: meta-progressao (desbloqueios + mutadores).
var meta: MetaScript
var next_unlock_title: Label
var next_unlock_detail: Label
var next_unlock_bar: ProgressBar
var daily_mutator_label: Label
var mutator_buttons: Dictionary = {}
var mutator_status_label: Label
var celebration_dim: ColorRect
var celebration_panel: PanelContainer
var celebration_title: Label
var celebration_detail: Label
var hub_juice: Juice
var _celebrating_id := ""
## Pacote 3.5: Estrelas, arvore e conquistas.
var stars_label: Label
var tree_view: TreeView
var tree_detail_title: Label
var tree_detail_body: Label
var tree_buy_button: Button
var tree_stars_label: Label
var tree_overlay: Control
var _tree_selected := ""

func _ready() -> void:
    # Pacote 2: hub volta ao tema neutro/alegre, sem intensidade.
    var audio := get_node_or_null("/root/KubeAudio")
    if audio != null:
        audio.set_theme("hub")
        audio.set_intensity(0.0)
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    session = get_node("/root/KubeSession") as ProgressScript
    challenge = get_node("/root/KubeChallenge") as ChallengeScript
    journal = get_node("/root/KubeJournal") as JournalScript
    history = get_node("/root/KubeHistory") as HistoryScript
    meta = get_node_or_null("/root/KubeMeta") as MetaScript
    _build_ui()
    session.progress_changed.connect(_refresh)
    challenge.records_changed.connect(_refresh)
    journal.journal_changed.connect(_refresh)
    history.history_changed.connect(_refresh)
    if meta != null:
        meta.meta_changed.connect(_refresh)
    _refresh()
    # Desbloqueio novo (inclusive credito retroativo) celebra na hub.
    call_deferred("_maybe_show_celebration")

func _label(parent: Node, content: String, font_size: int = 18) -> Label:
    var lbl := Label.new()
    lbl.text = content
    lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
    lbl.add_theme_font_size_override("font_size", font_size)
    parent.add_child(lbl)
    return lbl

func _button(parent: Node, title: String, action: Callable, width: float = 320) -> Button:
    var btn := Button.new()
    btn.text = title
    btn.custom_minimum_size = Vector2(width, 46)
    btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    var lower := title.to_lower()
    if lower.contains("jogar") or lower.contains("começar"):
        btn.set_meta("arcade_variant", "gold")
    elif lower.contains("loja") or lower.contains("comprar"):
        btn.set_meta("arcade_variant", "teal")
    elif lower.contains("config") or lower.contains("como jogar"):
        btn.set_meta("arcade_variant", "blue")
    elif lower.contains("sair") or lower.contains("voltar"):
        btn.set_meta("arcade_variant", "red")
    btn.pressed.connect(func(): get_node("/root/KubeAudio").play_sfx("tap"))
    btn.pressed.connect(action)
    parent.add_child(btn)
    return btn

func _pill_style(bg: Color, border: Color, radius: int = 999) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = bg
    style.border_color = border
    style.set_border_width_all(2)
    style.set_corner_radius_all(radius)
    style.corner_detail = 12
    style.shadow_color = Color(0.08, 0.22, 0.12, 0.35)
    style.shadow_size = 5
    style.shadow_offset = Vector2(0, 3)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 8
    style.content_margin_bottom = 9
    return style

func _hub_label(parent: Node, content: String, font_size: int,
        color: Color, bold: bool = true) -> Label:
    var lbl := _label(parent, content, font_size)
    lbl.add_theme_font_override("font",
        FontService.extrabold() if bold else FontService.semibold())
    lbl.add_theme_color_override("font_color", color)
    return lbl

func _juicy_button(btn: Button, front: Color, edge: Color, ink: Color,
        font_size: int, icon_kind: String, disc: Color) -> void:
    for state in ["normal", "hover", "pressed"]:
        var style := StyleBoxFlat.new()
        style.bg_color = front.lightened(0.08) if state == "hover" else (
            front.darkened(0.07) if state == "pressed" else front)
        style.border_color = edge
        style.set_border_width_all(3)
        style.border_width_bottom = 6 if state != "pressed" else 3
        style.set_corner_radius_all(26)
        style.corner_detail = 14
        style.shadow_color = Color(0.10, 0.25, 0.12, 0.40)
        style.shadow_size = 7 if state != "pressed" else 3
        style.shadow_offset = Vector2(0, 5 if state != "pressed" else 2)
        style.content_margin_left = 84
        style.content_margin_right = 28
        style.content_margin_top = 8
        style.content_margin_bottom = 10
        btn.add_theme_stylebox_override(state, style)
    var disabled_style := StyleBoxFlat.new()
    disabled_style.bg_color = Color("#b9beb4")
    disabled_style.border_color = Color("#8b948c")
    disabled_style.set_border_width_all(3)
    disabled_style.border_width_bottom = 6
    disabled_style.set_corner_radius_all(26)
    disabled_style.corner_detail = 14
    disabled_style.content_margin_left = 84
    disabled_style.content_margin_right = 28
    disabled_style.content_margin_top = 8
    disabled_style.content_margin_bottom = 10
    btn.add_theme_stylebox_override("disabled", disabled_style)
    btn.add_theme_color_override("font_disabled_color", Color("#5d6b5a"))
    btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
    btn.add_theme_font_override("font", FontService.extrabold())
    btn.add_theme_font_size_override("font_size", font_size)
    for state in ["font_color", "font_hover_color", "font_pressed_color",
            "font_focus_color"]:
        btn.add_theme_color_override(state, ink)
    btn.add_theme_constant_override("outline_size", 6)
    btn.add_theme_color_override("font_outline_color", edge.darkened(0.25))
    btn.add_theme_color_override("font_shadow_color",
        Color(0.10, 0.25, 0.12, 0.45))
    btn.add_theme_constant_override("shadow_offset_x", 0)
    btn.add_theme_constant_override("shadow_offset_y", 3)
    btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    # Brilho superior de vidro.
    var gloss := Panel.new()
    gloss.name = "Gloss"
    gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
    gloss.set_anchors_preset(Control.PRESET_TOP_WIDE)
    gloss.offset_left = 10
    gloss.offset_right = -10
    gloss.offset_top = 5
    gloss.offset_bottom = btn.custom_minimum_size.y * 0.46
    var gloss_style := StyleBoxFlat.new()
    gloss_style.bg_color = Color(1, 1, 1, 0.20)
    gloss_style.set_corner_radius_all(20)
    gloss.add_theme_stylebox_override("panel", gloss_style)
    btn.add_child(gloss)
    var icon = HubWidgets.ButtonIcon.new()
    icon.name = "ButtonIcon"
    icon.setup(icon_kind, disc)
    var icon_size := btn.custom_minimum_size.y - 18.0
    icon.custom_minimum_size = Vector2(icon_size, icon_size)
    icon.size = Vector2(icon_size, icon_size)
    icon.position = Vector2(14, 9)
    btn.add_child(icon)
    btn.resized.connect(func(): btn.pivot_offset = btn.size * 0.5)
    btn.mouse_entered.connect(func():
        hovered_button = btn
        var tween := create_tween()
        tween.tween_property(btn, "scale", Vector2.ONE * 1.045, 0.12) \
            .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
    btn.mouse_exited.connect(func():
        if hovered_button == btn:
            hovered_button = null
        var tween := create_tween()
        tween.tween_property(btn, "scale", Vector2.ONE, 0.14) \
            .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT))
    btn.button_down.connect(func(): btn.scale = Vector2.ONE * 0.97)
    btn.button_up.connect(func():
        btn.scale = Vector2.ONE * (1.045 if hovered_button == btn else 1.0))

func _build_logo(parent: Node) -> void:
    var logo := Control.new()
    logo.name = "HeroTitle"
    logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
    logo.offset_left = -420
    logo.offset_right = 420
    logo.offset_top = 16
    logo.offset_bottom = 166
    parent.add_child(logo)
    var word := "KUBROGUE"
    var font := FontService.extrabold()
    var font_size := 96
    var widths: Array[float] = []
    var total := 0.0
    for i in range(word.length()):
        var w := font.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT,
            -1, font_size).x * 0.94
        widths.append(w)
        total += w
    var x := (840.0 - total) * 0.5
    var golden_logo := meta != null and meta.has_unlock("logo_dourado")
    var cream := Color("#fff3b0") if golden_logo else Color("#fff6d8")
    var gold := Color("#ffb703") if golden_logo else Color("#ffd75e")
    for i in range(word.length()):
        var letter := Label.new()
        letter.name = "LogoLetter_%d" % i
        letter.text = word[i]
        letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
        letter.add_theme_font_override("font", font)
        letter.add_theme_font_size_override("font_size", font_size)
        letter.add_theme_color_override("font_color",
            cream.lerp(gold, float(i) / float(word.length() - 1)))
        letter.add_theme_constant_override("outline_size", 20)
        letter.add_theme_color_override("font_outline_color",
            Color("#7a4a00") if golden_logo else Color("#2e7d32"))
        letter.add_theme_color_override("font_shadow_color",
            Color(0.10, 0.32, 0.16, 0.55))
        letter.add_theme_constant_override("shadow_offset_x", 0)
        letter.add_theme_constant_override("shadow_offset_y", 7)
        var arc := -absf(float(i) - 3.5) * 3.2
        letter.position = Vector2(x, 18.0 + arc)
        letter.size = Vector2(widths[i] + 24.0, 130)
        letter.pivot_offset = letter.size * 0.5
        letter.rotation = deg_to_rad((float(i) - 3.5) * 1.6)
        logo.add_child(letter)
        logo_letters.append(letter)
        logo_base_y.append(letter.position.y)
        x += widths[i]
    # Faixa do subtítulo.
    var ribbon := PanelContainer.new()
    ribbon.name = "LogoRibbon"
    ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
    ribbon.offset_left = -290
    ribbon.offset_right = 290
    ribbon.offset_top = 158
    ribbon.offset_bottom = 202
    ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var ribbon_style := _pill_style(Color("#ffe9a8"), Color("#d9a441"), 22)
    ribbon_style.border_width_bottom = 5
    ribbon.add_theme_stylebox_override("panel", ribbon_style)
    parent.add_child(ribbon)
    var subtitle := _hub_label(ribbon,
        "★ JARDIM DOS CUBOS · LENDÁRIO ★" if golden_logo
            else "✦ JARDIM DOS CUBOS · ROGUELITE ✦",
        21, Color("#5d6b1f"))
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _process(delta: float) -> void:
    hub_time += delta
    for i in range(logo_letters.size()):
        var letter := logo_letters[i]
        letter.position.y = logo_base_y[i] + sin(hub_time * 1.6
            + float(i) * 0.55) * 3.5
    if play_button != null and hovered_button != play_button \
            and not play_button.button_pressed:
        var pulse := 1.0 + sin(hub_time * 2.6) * 0.018
        play_button.scale = Vector2.ONE * pulse
    if feedback_label != null:
        feedback_label.visible = not feedback_label.text.is_empty()

func _build_ui() -> void:
    # Fundo pintado do jardim em tela cheia, lido dos bytes crus.
    var bg := TextureRect.new()
    bg.name = "HubGardenBackground"
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var bg_bytes := FileAccess.get_file_as_bytes("res://assets/hub-jardim.jpg")
    if not bg_bytes.is_empty():
        var bg_image := Image.new()
        if bg_image.load_jpg_from_buffer(bg_bytes) == OK:
            bg.texture = ImageTexture.create_from_image(bg_image)
    add_child(bg)
    # Vinheta suave para legibilidade do menu sem apagar a arte.
    var vignette := TextureRect.new()
    vignette.name = "HubVignette"
    vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var gradient := Gradient.new()
    gradient.set_color(0, Color(0.05, 0.16, 0.08, 0.0))
    gradient.set_color(1, Color(0.05, 0.16, 0.08, 0.30))
    var gradient_tex := GradientTexture2D.new()
    gradient_tex.gradient = gradient
    gradient_tex.fill = GradientTexture2D.FILL_RADIAL
    gradient_tex.fill_from = Vector2(0.5, 0.42)
    gradient_tex.fill_to = Vector2(1.05, 0.95)
    vignette.texture = gradient_tex
    vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    vignette.stretch_mode = TextureRect.STRETCH_SCALE
    add_child(vignette)
    # Pólen/brilhos subindo (respeita partículas reduzidas).
    var reduced := bool(session.data["settings"].get(
        "reduced_particles", false))
    var sparkles = HubWidgets.SparkleField.new()
    sparkles.name = "HubSparkles"
    sparkles.amount = 12 if reduced else 46
    sparkles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(sparkles)
    # Cubos flutuantes nas laterais.
    var cube_specs := [
        [2, Vector2(58, 196), 158.0, 0.0,
            [Color("#f6c945"), Color("#3f9be0"), Color("#ef5b4d"),
             Color("#58c96b"), Color("#ffffff"), Color("#ff8a3d")]],
        [3, Vector2(150, 428), 112.0, 2.1,
            [Color("#58c96b"), Color("#ffffff"), Color("#f6c945"),
             Color("#3f9be0"), Color("#ef5b4d"), Color("#9b6dd6")]],
        [2, Vector2(1052, 186), 166.0, 1.2,
            [Color("#ef5b4d"), Color("#58c96b"), Color("#ffffff"),
             Color("#f6c945"), Color("#3f9be0"), Color("#ff8a3d")]],
        [3, Vector2(972, 438), 106.0, 3.4,
            [Color("#3f9be0"), Color("#ff8a3d"), Color("#58c96b"),
             Color("#ffffff"), Color("#9b6dd6"), Color("#f6c945")]],
    ]
    for spec in cube_specs:
        var cube = HubWidgets.FloatingCube.new()
        cube.name = "FloatingCube"
        cube.add_to_group("hub_floating_cube")
        var colors: Array[Color] = []
        for c in spec[4]:
            colors.append(c)
        cube.setup(int(spec[0]), colors, float(spec[3]), 11.0, 1.15)
        cube.position = spec[1]
        cube.size = Vector2.ONE * float(spec[2])
        add_child(cube)
    _build_logo(self)
    # Pílula de recordes no canto superior esquerdo.
    var records_pill := PanelContainer.new()
    records_pill.name = "RecordsPill"
    records_pill.set_anchors_preset(Control.PRESET_TOP_LEFT)
    records_pill.offset_left = 22
    records_pill.offset_right = 372
    records_pill.offset_top = 20
    records_pill.offset_bottom = 74
    records_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    records_pill.add_theme_stylebox_override("panel",
        _pill_style(Color(0.10, 0.30, 0.18, 0.72), Color("#ffd75e")))
    add_child(records_pill)
    records_label = _hub_label(records_pill, "", 17, Color.WHITE)
    records_label.name = "RecordsLabel"
    records_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    records_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    records_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    # Pílula de moedas no canto superior direito.
    var wallet_pill := PanelContainer.new()
    wallet_pill.name = "WalletPill"
    wallet_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    wallet_pill.offset_left = -252
    wallet_pill.offset_right = -22
    wallet_pill.offset_top = 20
    wallet_pill.offset_bottom = 78
    wallet_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    wallet_pill.add_theme_stylebox_override("panel",
        _pill_style(Color(0.10, 0.30, 0.18, 0.78), Color("#ffd75e")))
    add_child(wallet_pill)
    var wallet_row := HBoxContainer.new()
    wallet_row.add_theme_constant_override("separation", 10)
    wallet_row.alignment = BoxContainer.ALIGNMENT_CENTER
    wallet_pill.add_child(wallet_row)
    var coin = HubWidgets.CoinIcon.new()
    coin.name = "CoinIcon"
    coin.custom_minimum_size = Vector2(34, 34)
    wallet_row.add_child(coin)
    wallet_label = _hub_label(wallet_row, "", 24, Color.WHITE)
    wallet_label.name = "Counter"
    wallet_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    wallet_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    # Botões principais suculentos no centro.
    var main_actions := VBoxContainer.new()
    main_actions.name = "PrimaryActions"
    main_actions.set_anchors_preset(Control.PRESET_CENTER_TOP)
    main_actions.offset_left = -230
    main_actions.offset_right = 230
    main_actions.offset_top = 238
    main_actions.alignment = BoxContainer.ALIGNMENT_CENTER
    main_actions.add_theme_constant_override("separation", 15)
    add_child(main_actions)
    play_button = _button(main_actions, "JOGAR", _show_play_modes, 460)
    play_button.name = "PlayButton"
    play_button.custom_minimum_size = Vector2(460, 88)
    _juicy_button(play_button, Color("#ffc93c"), Color("#d98e1d"),
        Color.WHITE, 42, "play", Color("#57b93e"))
    var codex := _button(main_actions, "BESTIÁRIO", _show_bestiary, 412)
    codex.name = "BestiaryButton"
    codex.custom_minimum_size = Vector2(412, 68)
    _juicy_button(codex, Color("#2fbfa5"), Color("#1d8a76"),
        Color.WHITE, 30, "book", Color("#1d8a76"))
    var config := _button(main_actions, "CONFIGURAÇÕES", _show_settings, 412)
    config.name = "SettingsButton"
    config.custom_minimum_size = Vector2(412, 68)
    _juicy_button(config, Color("#4a9fe8"), Color("#2f74b8"),
        Color.WHITE, 28, "gear", Color("#2f74b8"))
    var exit := _button(main_actions, "SAIR", func(): get_tree().quit(), 168)
    exit.name = "ExitButton"
    exit.custom_minimum_size = Vector2(168, 46)
    _juicy_button(exit, Color("#f08a7a"), Color("#c45f4f"),
        Color.WHITE, 20, "exit", Color("#c45f4f"))
    # Card do Desafio do Dia no canto inferior esquerdo.
    var daily_card := PanelContainer.new()
    daily_card.name = "DailyCard"
    daily_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    daily_card.offset_left = 22
    daily_card.offset_right = 402
    daily_card.offset_top = -216
    daily_card.offset_bottom = -22
    var daily_style := _pill_style(Color(1.0, 0.99, 0.94, 0.95),
        Color("#57b93e"), 22)
    daily_style.border_width_bottom = 5
    daily_card.add_theme_stylebox_override("panel", daily_style)
    add_child(daily_card)
    var daily_row := HBoxContainer.new()
    daily_row.add_theme_constant_override("separation", 12)
    daily_card.add_child(daily_row)
    var calendar = HubWidgets.ButtonIcon.new()
    calendar.name = "DailyIcon"
    calendar.setup("calendar", Color("#2fbfa5"))
    calendar.custom_minimum_size = Vector2(58, 58)
    calendar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    daily_row.add_child(calendar)
    var daily_column := VBoxContainer.new()
    daily_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    daily_column.add_theme_constant_override("separation", 2)
    daily_row.add_child(daily_column)
    var daily_title := _hub_label(daily_column, "DESAFIO DO DIA", 20,
        Color("#2e7d32"))
    daily_title.name = "DailyTitle"
    daily_label = _hub_label(daily_column, "", 14, Color("#39413a"), false)
    daily_label.name = "DailyLabel"
    collection_label = _hub_label(daily_column, "", 14,
        Color("#737a6d"), false)
    collection_label.name = "CollectionLabel"
    daily_mutator_label = _hub_label(daily_column, "", 14,
        Color("#8a5a00"))
    daily_mutator_label.name = "DailyMutatorLabel"
    var daily_play := _button(daily_column, "▶ JOGAR O DESAFIO",
        _start_daily, 196)
    daily_play.name = "DailyPlayButton"
    daily_play.custom_minimum_size = Vector2(196, 36)
    daily_play.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    daily_play.set_meta("arcade_variant", "gold")
    VisualTheme.apply(daily_play)
    # Selo de conteúdo no canto inferior direito.
    var feature_pill := PanelContainer.new()
    feature_pill.name = "FeaturePill"
    feature_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    feature_pill.offset_left = -392
    feature_pill.offset_right = -22
    feature_pill.offset_top = -66
    feature_pill.offset_bottom = -22
    feature_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    feature_pill.add_theme_stylebox_override("panel",
        _pill_style(Color(0.10, 0.30, 0.18, 0.66), Color("#a8e063")))
    add_child(feature_pill)
    var feature := _hub_label(feature_pill,
        "✦ 10 ONDAS · 2 ATOS · EVENTOS · CHEFES ✦", 15, Color.WHITE)
    feature.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    feature.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    # Aviso de erro discreto sobre os botões, só quando existe.
    feedback_label = _hub_label(self, "", 15, Color.WHITE)
    feedback_label.name = "FeedbackToast"
    feedback_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    feedback_label.offset_left = -330
    feedback_label.offset_right = 330
    feedback_label.offset_top = -196
    feedback_label.offset_bottom = -162
    feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    feedback_label.add_theme_constant_override("outline_size", 8)
    feedback_label.add_theme_color_override("font_outline_color",
        Color("#8a3b2e"))
    feedback_label.visible = false

    # Pacote 3: card do proximo desbloqueio (canto inferior direito,
    # acima do selo) — motivo para voltar, com progresso visivel.
    var unlock_card := PanelContainer.new()
    unlock_card.name = "NextUnlockCard"
    unlock_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    unlock_card.offset_left = -402
    unlock_card.offset_right = -22
    unlock_card.offset_top = -208
    unlock_card.offset_bottom = -76
    var unlock_style := _pill_style(Color(1.0, 0.98, 0.90, 0.96),
        Color("#d9a441"), 22)
    unlock_style.border_width_bottom = 5
    unlock_card.add_theme_stylebox_override("panel", unlock_style)
    add_child(unlock_card)
    var unlock_column := VBoxContainer.new()
    unlock_column.add_theme_constant_override("separation", 3)
    unlock_card.add_child(unlock_column)
    var unlock_head := _hub_label(unlock_column,
        "★ PRÓXIMO DESBLOQUEIO", 15, Color("#8a5a00"))
    unlock_head.name = "NextUnlockHead"
    next_unlock_title = _hub_label(unlock_column, "", 17,
        Color("#39413a"))
    next_unlock_title.name = "NextUnlockTitle"
    next_unlock_bar = ProgressBar.new()
    next_unlock_bar.name = "NextUnlockBar"
    next_unlock_bar.custom_minimum_size = Vector2(320, 10)
    next_unlock_bar.show_percentage = false
    next_unlock_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    unlock_column.add_child(next_unlock_bar)
    next_unlock_detail = _hub_label(unlock_column, "", 13,
        Color("#737a6d"), false)
    next_unlock_detail.name = "NextUnlockDetail"
    var meta_buttons := HBoxContainer.new()
    meta_buttons.add_theme_constant_override("separation", 8)
    unlock_column.add_child(meta_buttons)
    var collection_button := _button(meta_buttons, "COLEÇÃO ▸",
        func(): _show_collection(false), 118)
    collection_button.name = "CollectionButton"
    collection_button.custom_minimum_size = Vector2(118, 30)
    collection_button.set_meta("arcade_variant", "gold")
    VisualTheme.apply(collection_button)
    var tree_button := _button(meta_buttons, "🌳 ÁRVORE",
        _show_tree, 118)
    tree_button.name = "TreeButton"
    tree_button.custom_minimum_size = Vector2(118, 30)
    tree_button.set_meta("arcade_variant", "teal")
    VisualTheme.apply(tree_button)
    var ach_button := _button(meta_buttons, "🏅 CONQUISTAS",
        func(): _show_collection(true), 118)
    ach_button.name = "AchievementsButton"
    ach_button.custom_minimum_size = Vector2(118, 30)
    ach_button.set_meta("arcade_variant", "blue")
    VisualTheme.apply(ach_button)
    # Pilula de Estrelas (moeda da arvore) sob a pilula de moedas.
    var stars_pill := PanelContainer.new()
    stars_pill.name = "StarsPill"
    stars_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    stars_pill.offset_left = -252
    stars_pill.offset_right = -22
    stars_pill.offset_top = 86
    stars_pill.offset_bottom = 132
    stars_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    stars_pill.add_theme_stylebox_override("panel",
        _pill_style(Color(0.36, 0.24, 0.04, 0.82), Color("#ffd75e")))
    add_child(stars_pill)
    var stars_row := HBoxContainer.new()
    stars_row.add_theme_constant_override("separation", 8)
    stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
    stars_pill.add_child(stars_row)
    var star_icon = ProgressWidgets.StarIcon.new()
    star_icon.name = "StarIcon"
    star_icon.custom_minimum_size = Vector2(30, 30)
    stars_row.add_child(star_icon)
    stars_label = _hub_label(stars_row, "", 20, Color.WHITE)
    stars_label.name = "StarsLabel"
    stars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    stars_label.autowrap_mode = TextServer.AUTOWRAP_OFF

    dialog_dim = ColorRect.new()
    dialog_dim.name = "ModalBackdrop"
    dialog_dim.color = Color(0.05, 0.12, 0.17, 0.76)
    dialog_dim.mouse_filter = Control.MOUSE_FILTER_STOP
    dialog_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(dialog_dim)
    dialog_center = CenterContainer.new()
    dialog_center.name = "ModalCenter"
    dialog_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    dialog_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(dialog_center)
    modal_panel = PanelContainer.new()
    modal_panel.custom_minimum_size = Vector2(605, 0)
    dialog_center.add_child(modal_panel)
    modal_scroll = ScrollContainer.new()
    var scroll := modal_scroll
    scroll.name = "DialogScroll"
    scroll.custom_minimum_size = Vector2(570, 460)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    modal_panel.add_child(scroll)
    dialog_box = VBoxContainer.new()
    dialog_box.custom_minimum_size = Vector2(530, 0)
    dialog_box.add_theme_constant_override("separation", 13)
    scroll.add_child(dialog_box)
    _close_modal()
    # Só o modal usa o tema clássico; a hub nova tem estilo próprio.
    VisualTheme.apply(dialog_center)
    # Pacote 3: celebracao de desbloqueio com a festa da dopamina.
    celebration_dim = ColorRect.new()
    celebration_dim.name = "UnlockCelebrationDim"
    celebration_dim.color = Color(0.10, 0.08, 0.02, 0.62)
    celebration_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    celebration_dim.mouse_filter = Control.MOUSE_FILTER_STOP
    celebration_dim.visible = false
    add_child(celebration_dim)
    var celebration_center := CenterContainer.new()
    celebration_center.name = "UnlockCelebrationCenter"
    celebration_center.set_anchors_and_offsets_preset(
        Control.PRESET_FULL_RECT)
    celebration_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
    celebration_center.visible = false
    celebration_center.set_meta("is_celebration", true)
    add_child(celebration_center)
    celebration_panel = PanelContainer.new()
    celebration_panel.name = "UnlockCelebration"
    celebration_panel.custom_minimum_size = Vector2(520, 0)
    celebration_panel.mouse_filter = Control.MOUSE_FILTER_STOP
    var celebration_style := _pill_style(Color(1.0, 0.98, 0.90, 0.98),
        Color("#ffb703"), 26)
    celebration_style.border_width_bottom = 7
    celebration_style.content_margin_left = 30
    celebration_style.content_margin_right = 30
    celebration_style.content_margin_top = 24
    celebration_style.content_margin_bottom = 24
    celebration_panel.add_theme_stylebox_override("panel",
        celebration_style)
    celebration_center.add_child(celebration_panel)
    var celebration_column := VBoxContainer.new()
    celebration_column.add_theme_constant_override("separation", 10)
    celebration_panel.add_child(celebration_column)
    var celebration_kicker := _hub_label(celebration_column,
        "★ DESBLOQUEOU! ★", 22, Color("#d98e1d"))
    celebration_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    celebration_title = _hub_label(celebration_column, "", 30,
        Color("#39413a"))
    celebration_title.name = "CelebrationTitle"
    celebration_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    celebration_detail = _hub_label(celebration_column, "", 16,
        Color("#5d6b5a"), false)
    celebration_detail.name = "CelebrationDetail"
    celebration_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var celebration_ok := _button(celebration_column, "OBA!",
        _dismiss_celebration, 220)
    celebration_ok.name = "CelebrationOk"
    celebration_ok.custom_minimum_size = Vector2(220, 52)
    celebration_ok.set_meta("arcade_variant", "gold")
    VisualTheme.apply(celebration_ok)
    celebration_dim.set_meta("center", celebration_center)
    hub_juice = Juice.new()
    hub_juice.name = "HubJuice"
    add_child(hub_juice)

func _refresh() -> void:
    if wallet_label == null:
        return
    wallet_label.text = "%d MOEDAS" % session.balance()
    if stars_label != null and meta != null:
        stars_label.text = "%d ESTRELAS" % meta.stars_balance()
    var rec: Dictionary = session.data["records"]
    records_label.text = "Onda %d/10    ·    Cubos %d    ·    Combo %d" % [
        rec["best_wave"], rec["best_solved"], rec["best_combo"]
    ]
    var date_text := challenge.utc_day()
    var record: Dictionary = challenge.record_for(date_text)
    daily_label.text = "DESAFIO %s  ·  MELHOR ONDA %d/10  ·  %d TENTATIVAS" % [
        date_text, int(record["best_wave"]), int(record["attempts"])
    ]
    collection_label.text = "BESTIÁRIO %d / 7 TIPOS DESCOBERTOS" % journal.discovery_total()
    if meta != null and next_unlock_title != null:
        var next: Dictionary = meta.next_unlock()
        if next.is_empty():
            next_unlock_title.text = "Trilha completa! ★"
            next_unlock_detail.text = "%d/%d desbloqueios conquistados" % [
                meta.unlocked.size(), MetaRules.UNLOCKS.size()]
            next_unlock_bar.max_value = 1
            next_unlock_bar.value = 1
        else:
            next_unlock_title.text = "%s %s" % [String(next["icon"]),
                String(next["name"])]
            next_unlock_detail.text = "%d/%d · %s" % [
                int(next["progress"]), int(next["goal"]),
                MetaRules.requirement_text(next)]
            next_unlock_bar.max_value = int(next["goal"])
            next_unlock_bar.value = int(next["progress"])
    if daily_mutator_label != null:
        var daily_entry: Dictionary = MetaRules.mutator_by_id(
            MetaRules.daily_mutator_id(challenge.daily_seed(date_text)))
        daily_mutator_label.text = "MUTADOR DO DIA: %s %s (+%d%% moedas)" % [
            String(daily_entry.get("icon", "✦")),
            String(daily_entry.get("name", "")),
            int(round(float(daily_entry.get("bonus", 0.0)) * 100.0))]
    if not session.last_error.is_empty():
        feedback_label.text = session.last_error
    elif not challenge.last_error.is_empty():
        feedback_label.text = challenge.last_error
    elif not journal.last_error.is_empty():
        feedback_label.text = journal.last_error
    elif not history.last_error.is_empty():
        feedback_label.text = history.last_error
    else:
        feedback_label.text = ""

func _clear_modal() -> void:
    dialog_box.add_theme_constant_override("separation", 13)
    for child in dialog_box.get_children():
        dialog_box.remove_child(child)
        child.queue_free()

func _open_modal() -> void:
    VisualTheme.apply(dialog_center)
    var was_visible := dialog_center.visible
    dialog_dim.visible = true
    dialog_center.visible = true
    modal_scroll.scroll_vertical = 0
    if not was_visible:
        dialog_dim.modulate.a = 0.0
        modal_panel.pivot_offset = modal_panel.size * 0.5
        modal_panel.scale = Vector2.ONE * 0.94
        modal_panel.modulate.a = 0.0
        var tween := create_tween().set_parallel(true)
        tween.tween_property(dialog_dim, "modulate:a", 1.0, 0.22)
        tween.tween_property(modal_panel, "modulate:a", 1.0, 0.22)
        tween.tween_property(modal_panel, "scale", Vector2.ONE, 0.34) \
            .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _close_modal() -> void:
    dialog_dim.visible = false
    dialog_center.visible = false
    if tree_overlay != null:
        tree_overlay.visible = false

func _set_modal_dimensions(panel_width: float, scroll_height: float) -> void:
    modal_panel.custom_minimum_size = Vector2(panel_width,0)
    modal_scroll.custom_minimum_size = Vector2(panel_width - 36.0,scroll_height)
    dialog_box.custom_minimum_size = Vector2(panel_width - 70.0,0)

func _mode_card(parent: Node, icon: String, title: String,
        subtitle: String, detail: String, action: Callable, color: String) -> void:
    var card := PanelContainer.new()
    card.name = "Mode_%s" % ("Daily" if title.contains("DIA") else "Normal")
    card.custom_minimum_size = Vector2(310,112)
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.set_meta("skill_category","Controle" if title.contains("DIA") else "Moedas")
    parent.add_child(card)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation",2)
    card.add_child(column)
    var head := _label(column,icon + "  " + title,19)
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var explanation := _label(column,subtitle,13)
    explanation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    explanation.custom_minimum_size.y = 0
    var extra := _label(column,detail,12)
    extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    extra.name = "Muted"
    var play := _button(column,"JOGAR",action,220)
    play.custom_minimum_size = Vector2(220, 40)
    play.set_meta("arcade_variant",color)
    play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

func _phase_card(parent: Node, phase: Dictionary) -> void:
    var id := String(phase["id"])
    var card := PanelContainer.new()
    card.name = "Phase_" + id
    card.custom_minimum_size = Vector2(300, 150)
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.set_meta("skill_category", "Moedas" if id == "crepusculo" else "Controle")
    parent.add_child(card)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 3)
    card.add_child(column)
    var thumb := TextureRect.new()
    thumb.name = "PhaseThumb_" + id
    thumb.texture = PhaseCatalog.texture_for(id)
    thumb.custom_minimum_size = Vector2(272, 42)
    thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    thumb.clip_contents = true
    thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    column.add_child(thumb)
    var head := _label(column, "FASE %d · %s" % [
        int(phase["number"]), String(phase["name"]).to_upper()], 17)
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var identity := _label(column, String(phase["identity"]), 13)
    identity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var modifier := _label(column, String(phase["modifier"]), 12)
    modifier.name = "Muted"
    modifier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var choose := _button(column, "SELECIONAR", func(): _select_phase(id), 205)
    choose.custom_minimum_size = Vector2(205, 38)
    choose.name = "PhaseSelect_" + id
    phase_buttons[id] = choose

func _refresh_phase_buttons() -> void:
    for id in phase_buttons:
        var btn: Button = phase_buttons[id]
        var active: bool = String(id) == PhaseCatalog.selected_id
        btn.text = "✦ SELECIONADA" if active else "SELECIONAR"
        btn.set_meta("arcade_variant", "gold" if active else "teal")
    if dialog_center != null:
        VisualTheme.apply(dialog_center)

func _select_phase(id: String) -> void:
    if PhaseCatalog.select(id):
        _refresh_phase_buttons()

func _show_play_modes() -> void:
    _clear_modal()
    phase_buttons.clear()
    _set_modal_dimensions(1060, 664)
    dialog_box.add_theme_constant_override("separation", 7)
    var headline := _label(dialog_box, "ESCOLHA A FASE E O MODO", 24)
    headline.name = "Title"
    headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var phases := HBoxContainer.new()
    phases.name = "PhaseCards"
    phases.add_theme_constant_override("separation", 14)
    dialog_box.add_child(phases)
    for phase in PhaseCatalog.all():
        _phase_card(phases, phase)
    _refresh_phase_buttons()
    _build_mutator_picker()
    if meta != null and not meta.tree_nodes.is_empty():
        var tree_lines := ProgressRules.bonus_summary(meta.tree_nodes)
        var tree_label := _label(dialog_box,
            "🌳 ÁRVORE ATIVA: " + " · ".join(tree_lines), 12)
        tree_label.name = "TreeSummary"
        tree_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var choices := HBoxContainer.new()
    choices.name = "ModeCards"
    choices.add_theme_constant_override("separation", 14)
    dialog_box.add_child(choices)
    _mode_card(choices,"✦","MODO NORMAL","Cada partida é diferente.",
        "SEED ALEATÓRIA  ·  10 ONDAS · 2 ATOS",_play,"gold")
    var today: String = challenge.utc_day()
    var daily_entry: Dictionary = MetaRules.mutator_by_id(
        MetaRules.daily_mutator_id(challenge.daily_seed(today)))
    _mode_card(choices,"◈","DESAFIO DO DIA","Uma seed por dia para superar seu recorde.",
        today+"  ·  MUTADOR: "+String(daily_entry.get("name", "")).to_upper(),
        _start_daily,"blue")
    for mode_card in choices.get_children():
        (mode_card as PanelContainer).custom_minimum_size.y = 112
    var back := _button(dialog_box,"VOLTAR",_close_modal,165)
    back.custom_minimum_size = Vector2(165, 36)
    back.set_meta("compact",true)
    _open_modal()

func _play() -> void:
    challenge.select_mode("normal")
    challenge.set_mutators(meta.selected_mutators if meta != null else [])
    if not bool(session.data.get("tutorial_completed", false)):
        _show_tutorial(true)
        return
    _open_game()

func _start_daily() -> void:
    if not challenge.select_mode("daily"):
        feedback_label.text = "Não foi possível identificar o dia atual."
        return
    challenge.set_mutators([MetaRules.daily_mutator_id(
        challenge.daily_seed(challenge.active_date))])
    if not bool(session.data.get("tutorial_completed", false)):
        _show_tutorial(true)
        return
    _open_game()

func _open_game() -> void:
    _close_modal()
    get_tree().change_scene_to_file("res://scenes/c12/game_stage.tscn")

## Pacote 3: seletor de mutadores (0 a 2) no modal de jogar.
func _build_mutator_picker() -> void:
    mutator_buttons.clear()
    var head := _label(dialog_box,
        "MUTADORES — RISCO E RECOMPENSA (ESCOLHA ATÉ 2)", 16)
    head.name = "MutatorHead"
    head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var grid := GridContainer.new()
    grid.name = "MutatorGrid"
    grid.columns = 4
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 8)
    dialog_box.add_child(grid)
    for entry in MetaRules.MUTATORS:
        var id := String(entry["id"])
        var unlocked_now := meta != null \
            and MetaRules.mutator_unlocked(id, meta.unlocked)
        var caption := "%s %s\n+%d%% moedas" % [String(entry["icon"]),
            String(entry["name"]),
            int(round(float(entry["bonus"]) * 100.0))]
        if not unlocked_now:
            caption = "🔒 %s\n%s" % [String(entry["name"]),
                _mutator_requirement(id)]
        var btn := _button(grid, caption,
            func(): _toggle_mutator(id), 228)
        btn.name = "Mutator_" + id
        btn.custom_minimum_size = Vector2(232, 42)
        btn.toggle_mode = true
        btn.disabled = not unlocked_now
        btn.tooltip_text = String(entry["detail"])
        mutator_buttons[id] = btn
    mutator_status_label = _label(dialog_box, "", 13)
    mutator_status_label.name = "MutatorStatus"
    mutator_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _refresh_mutator_picker()

func _mutator_requirement(id: String) -> String:
    for unlock in MetaRules.UNLOCKS:
        if String(unlock["kind"]) == "mutador" \
                and String(unlock["ref"]) == id:
            return MetaRules.requirement_text(unlock)
    return "bloqueado"

func _toggle_mutator(id: String) -> void:
    if meta == null:
        return
    if meta.toggle_mutator(id):
        get_node("/root/KubeAudio").play_sfx("mutator")
    else:
        get_node("/root/KubeAudio").play_sfx("error")
    _refresh_mutator_picker()

func _refresh_mutator_picker() -> void:
    if meta == null:
        return
    for id in mutator_buttons:
        var btn: Button = mutator_buttons[id]
        var active: bool = meta.selected_mutators.has(String(id))
        btn.set_pressed_no_signal(active)
        btn.set_meta("arcade_variant", "gold" if active else "teal")
    if mutator_status_label != null:
        if meta.selected_mutators.is_empty():
            mutator_status_label.text = \
                "Sem mutador: partida clássica. O Desafio do Dia tem o mutador dele."
        else:
            mutator_status_label.text = "Ativos: %s  ·  +%d%% moedas na run" % [
                MetaRules.mutator_summary(meta.selected_mutators),
                int(round(MetaRules.reward_bonus(
                    meta.selected_mutators) * 100.0))]
    if dialog_center != null:
        VisualTheme.apply(dialog_center)

## Pacote 3: tela de colecao da trilha de desbloqueios.
func _show_collection(achievements_first: bool = false) -> void:
    _clear_modal()
    _set_modal_dimensions(920, 560)
    var heading := _label(dialog_box, "★  COLEÇÃO DE DESBLOQUEIOS", 25)
    heading.name = "Title"
    var owned_count := meta.unlocked.size() if meta != null else 0
    _label(dialog_box, "%d / %d DESBLOQUEADOS  ·  jogue, vença e use os slimes para avançar na trilha" % [
        owned_count, MetaRules.UNLOCKS.size()], 15)
    var gallery := GridContainer.new()
    gallery.name = "UnlockGallery"
    gallery.columns = 2
    gallery.add_theme_constant_override("h_separation", 12)
    gallery.add_theme_constant_override("v_separation", 12)
    dialog_box.add_child(gallery)
    var next_id := ""
    if meta != null:
        var next: Dictionary = meta.next_unlock()
        next_id = String(next.get("id", ""))
    for entry in MetaRules.UNLOCKS:
        var id := String(entry["id"])
        var owned: bool = meta != null and meta.has_unlock(id)
        var is_next := id == next_id
        var panel := PanelContainer.new()
        panel.name = "Unlock_" + id
        panel.custom_minimum_size = Vector2(410, 104)
        panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        panel.set_meta("skill_category",
            "Moedas" if owned else "Controle")
        gallery.add_child(panel)
        var column := VBoxContainer.new()
        column.add_theme_constant_override("separation", 4)
        panel.add_child(column)
        var title := _label(column, "%s %s%s" % [String(entry["icon"]),
            String(entry["name"]),
            "  ✓" if owned else ("  ◈ PRÓXIMO" if is_next else "  🔒")], 16)
        title.name = "Title"
        _label(column, String(entry["detail"]), 13)
        var progress := 0
        if meta != null:
            progress = MetaRules.progress_of(entry, meta.stats)
        _label(column, "DESBLOQUEADO" if owned else "%d/%d · %s" % [
            progress, int(entry["goal"]),
            MetaRules.requirement_text(entry)], 12)
    # Pacote 3.5: conquistas com medalha desenhada, data e progresso.
    var ach_heading := _label(dialog_box, "🏅  CONQUISTAS", 25)
    ach_heading.name = "AchievementsTitle"
    var ach_owned := meta.achievements.size() if meta != null else 0
    _label(dialog_box,
        "%d / %d CONQUISTAS  ·  ★ %d Estrelas livres para a árvore" % [
            ach_owned, ProgressRules.ACHIEVEMENTS.size(),
            meta.stars_balance() if meta != null else 0], 15)
    var ach_gallery := GridContainer.new()
    ach_gallery.name = "AchievementGallery"
    ach_gallery.columns = 2
    ach_gallery.add_theme_constant_override("h_separation", 12)
    ach_gallery.add_theme_constant_override("v_separation", 12)
    dialog_box.add_child(ach_gallery)
    for entry in ProgressRules.ACHIEVEMENTS:
        var id := String(entry["id"])
        var owned: bool = meta != null and meta.has_achievement(id)
        var panel := PanelContainer.new()
        panel.name = "Achievement_" + id
        panel.custom_minimum_size = Vector2(410, 104)
        panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        panel.set_meta("skill_category",
            "Moedas" if owned else "Controle")
        ach_gallery.add_child(panel)
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        panel.add_child(row)
        var medal = ProgressWidgets.MedalIcon.new()
        medal.name = "Medal"
        medal.custom_minimum_size = Vector2(58, 72)
        medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        medal.setup(String(entry["tier"]), owned, String(entry["icon"]))
        row.add_child(medal)
        var column := VBoxContainer.new()
        column.add_theme_constant_override("separation", 3)
        column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(column)
        var title := _label(column, "%s  ·  %s +%d★" % [
            String(entry["name"]),
            String(ProgressRules.TIER_NAMES[String(entry["tier"])]),
            ProgressRules.stars_of(entry)], 16)
        title.name = "Title"
        _label(column, String(entry["detail"]), 13)
        if owned:
            _label(column, "✓ Conquistada em %s" % String(
                meta.achievements.get(id, "")), 12)
        else:
            var progress := 0
            if meta != null:
                progress = ProgressRules.achievement_progress(
                    entry, meta.stats)
            _label(column, "%d/%d · %s" % [progress,
                int(entry["goal"]), String(entry["category"])], 12)
    _button(dialog_box, "VOLTAR", _close_modal, 210)
    _open_modal()
    if achievements_first:
        await get_tree().process_frame
        modal_scroll.scroll_vertical = int(ach_heading.position.y)


## Visual v2: arvore de HABILIDADES (grafo funcional aprovado pelo
## K.A.D.E.C — raiz embaixo, 4 caminhos coloridos em camadas, nos
## grandes ligados por linhas de luz, fundo escuro discreto) com
## painel de detalhe lateral escuro. Regras intactas.
func _show_tree() -> void:
    _close_modal()
    if tree_overlay != null:
        tree_overlay.queue_free()
    tree_overlay = Control.new()
    tree_overlay.name = "TreeOverlay"
    tree_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tree_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(tree_overlay)
    tree_view = TreeView.new()
    tree_view.name = "TreeView"
    tree_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    tree_view.reduced = bool(session.data["settings"].get(
        "reduced_particles", false))
    tree_overlay.add_child(tree_view)
    tree_view.node_selected.connect(_on_tree_node_selected)
    # Titulo com presenca em pilula de madeira.
    var title_pill := PanelContainer.new()
    title_pill.name = "TreeTitlePill"
    title_pill.set_anchors_preset(Control.PRESET_TOP_LEFT)
    title_pill.offset_left = 22
    title_pill.offset_top = 18
    title_pill.offset_right = 478
    title_pill.offset_bottom = 78
    title_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var title_style := _pill_style(Color(0.04, 0.12, 0.13, 0.88),
        Color("#ffd75e"), 999)
    title_style.border_width_bottom = 5
    title_pill.add_theme_stylebox_override("panel", title_style)
    tree_overlay.add_child(title_pill)
    var heading := _hub_label(title_pill, "🌳  ÁRVORE DE PROGRESSÃO",
        27, Color("#fff3c4"))
    heading.name = "Title"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    heading.autowrap_mode = TextServer.AUTOWRAP_OFF
    # Saldo de Estrelas em pilula dourada no topo direito.
    var stars_pill := PanelContainer.new()
    stars_pill.name = "TreeStarsPill"
    stars_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    stars_pill.offset_left = -392
    stars_pill.offset_right = -22
    stars_pill.offset_top = 18
    stars_pill.offset_bottom = 78
    stars_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var stars_style := _pill_style(Color(0.10, 0.14, 0.05, 0.90),
        Color("#ffd75e"), 999)
    stars_style.border_width_bottom = 5
    stars_pill.add_theme_stylebox_override("panel", stars_style)
    tree_overlay.add_child(stars_pill)
    tree_stars_label = _hub_label(stars_pill, "", 20, Color.WHITE)
    tree_stars_label.name = "TreeStars"
    tree_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tree_stars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    tree_stars_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    # Painel de detalhe escuro no canto inferior direito.
    var panel := PanelContainer.new()
    panel.name = "TreeDetailPanel"
    panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    panel.offset_left = -372
    panel.offset_right = -22
    panel.offset_top = -318
    panel.offset_bottom = -22
    var panel_style := _pill_style(Color(0.05, 0.13, 0.14, 0.96),
        Color("#ffd75e"), 26)
    panel_style.set_border_width_all(3)
    panel_style.border_width_bottom = 7
    panel_style.content_margin_left = 22
    panel_style.content_margin_right = 22
    panel_style.content_margin_top = 16
    panel_style.content_margin_bottom = 16
    panel.add_theme_stylebox_override("panel", panel_style)
    tree_overlay.add_child(panel)
    var side := VBoxContainer.new()
    side.add_theme_constant_override("separation", 8)
    panel.add_child(side)
    tree_detail_title = _hub_label(side, "Toque num nó", 23,
        Color("#fff3c4"))
    tree_detail_title.name = "TreeDetailTitle"
    tree_detail_body = _hub_label(side,
        "Conquistas pagam Estrelas. Gaste nos galhos do seu jeito: "
        + "fechar um galho inteiro custa 27★ e há 43★ no jogo, "
        + "então escolha sua build. Resetar é grátis.", 15,
        Color("#d8e6dd"), false)
    tree_detail_body.name = "TreeDetailBody"
    tree_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    tree_buy_button = _button(side, "COMPRAR", _buy_tree_node, 300)
    tree_buy_button.name = "TreeBuyButton"
    tree_buy_button.custom_minimum_size = Vector2(300, 58)
    tree_buy_button.disabled = true
    _juicy_button(tree_buy_button, Color("#57b93e"), Color("#2e7d32"),
        Color.WHITE, 22, "play", Color("#2e7d32"))
    var reset_button := _button(side, "↻ RESETAR ÁRVORE (GRÁTIS)",
        _reset_tree, 300)
    reset_button.name = "TreeResetButton"
    reset_button.custom_minimum_size = Vector2(300, 38)
    reset_button.set_meta("arcade_variant", "red")
    VisualTheme.apply(reset_button)
    # Voltar discreto no canto inferior esquerdo.
    var back := _button(tree_overlay, "VOLTAR", _close_modal, 196)
    back.name = "TreeBackButton"
    back.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    back.offset_left = 22
    back.offset_right = 218
    back.offset_top = -82
    back.offset_bottom = -22
    back.custom_minimum_size = Vector2(196, 60)
    _juicy_button(back, Color("#f08a7a"), Color("#c45f4f"),
        Color.WHITE, 22, "exit", Color("#c45f4f"))
    # Festa da compra por cima do grafo.
    if hub_juice != null:
        move_child(hub_juice, get_child_count() - 1)
    _refresh_tree()
    # Entrada suave: grafo e painel assentam sem salto.
    tree_overlay.modulate.a = 0.0
    var fade := create_tween()
    fade.tween_property(tree_overlay, "modulate:a", 1.0, 0.28) \
        .set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    panel.pivot_offset = Vector2(175, 148)
    panel.scale = Vector2.ONE * 0.92
    var pop := create_tween()
    pop.tween_property(panel, "scale", Vector2.ONE, 0.42) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    if _tree_selected.is_empty():
        _on_tree_node_selected("mao_1")
    else:
        _on_tree_node_selected(_tree_selected)


func _refresh_tree() -> void:
    if meta == null or tree_view == null:
        return
    tree_view.setup(meta.tree_nodes, meta.stars_balance())
    tree_view.select(_tree_selected)
    tree_stars_label.text = "★ %d livres  ·  %d/%d nós" % [
        meta.stars_balance(), meta.tree_nodes.size(),
        ProgressRules.NODES.size()]


func _on_tree_node_selected(id: String) -> void:
    _tree_selected = id
    var entry := ProgressRules.node_by_id(id)
    if entry.is_empty() or meta == null:
        return
    var branch := ProgressRules.branch_by_id(String(entry["branch"]))
    var owned := meta.tree_nodes.has(id)
    var buyable := ProgressRules.node_buyable(
        id, meta.tree_nodes, meta.stars_balance())
    tree_detail_title.text = "%s %s" % [String(entry["icon"]),
        String(entry["name"])]
    var requirement := ProgressRules.node_requirement(id)
    var status := "✓ Comprado — bônus ativo em toda partida."
    if not owned and not requirement.is_empty() \
            and not meta.tree_nodes.has(requirement):
        status = "🔒 Compre %s antes." % String(
            ProgressRules.node_by_id(requirement)["name"])
    elif not owned and not buyable:
        status = "Faltam Estrelas: ganhe conquistas para juntar %d★." \
            % int(entry["cost"])
    elif not owned:
        status = "Pronto para comprar por %d★." % int(entry["cost"])
    tree_detail_body.text = "Galho %s · camada %d\n%s\n\n%s" % [
        String(branch["name"]), int(entry["layer"]),
        String(entry["detail"]), status]
    tree_buy_button.text = "✓ COMPRADO" if owned \
        else "COMPRAR POR ★ %d" % int(entry["cost"])
    tree_buy_button.disabled = not buyable
    tree_buy_button.add_theme_color_override("font_outline_color",
        Color("#8b948c") if not buyable else Color("#1d5c26"))
    tree_view.select(id)
    get_node("/root/KubeAudio").play_sfx("tap")


func _buy_tree_node() -> void:
    if meta == null or _tree_selected.is_empty():
        return
    if not meta.buy_node(_tree_selected):
        get_node("/root/KubeAudio").play_sfx("error")
        return
    get_node("/root/KubeAudio").play_sfx("tree_buy")
    get_node("/root/KubeAudio").play_sfx("star")
    _refresh_tree()
    _on_tree_node_selected(_tree_selected)
    tree_view.trigger_pulse(_tree_selected)
    if hub_juice != null and not bool(session.data["settings"].get(
            "reduced_particles", false)):
        var at := tree_view.node_position(
            ProgressRules.node_by_id(_tree_selected))
        hub_juice.explode(at, 50, 3)
        hub_juice.confetti_rain(24)
    _refresh()


func _reset_tree() -> void:
    if meta == null:
        return
    var refunded := meta.reset_tree()
    get_node("/root/KubeAudio").play_sfx("mutator")
    _refresh_tree()
    _on_tree_node_selected(_tree_selected)
    tree_detail_body.text += "\n\nÁrvore resetada: %d★ devolvidas." \
        % refunded
    _refresh()

## Pacote 3: celebracao elastica com confete ao desbloquear.
func _maybe_show_celebration() -> void:
    if meta == null or celebration_dim == null:
        return
    if meta.pending_celebrations.is_empty() or dialog_center.visible:
        return
    _celebrating_id = String(meta.pending_celebrations[0])
    var entry: Dictionary = MetaRules.unlock_by_id(_celebrating_id)
    if entry.is_empty():
        meta.dismiss_celebration(_celebrating_id)
        return
    celebration_title.text = "%s %s" % [String(entry["icon"]),
        String(entry["name"])]
    celebration_detail.text = String(entry["detail"])
    celebration_dim.visible = true
    var center := celebration_dim.get_meta("center") as CenterContainer
    center.visible = true
    get_node("/root/KubeAudio").play_sfx("unlock")
    if hub_juice != null:
        hub_juice.confetti_rain(110)
        hub_juice.explode(Vector2(640, 150), 60, 4)
    celebration_panel.pivot_offset = Vector2(260, 110)
    celebration_panel.scale = Vector2.ONE * 0.55
    celebration_panel.rotation = -0.04
    var tween := create_tween().set_parallel(true)
    tween.tween_property(celebration_panel, "scale", Vector2.ONE, 0.55) \
        .set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(celebration_panel, "rotation", 0.0, 0.45) \
        .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _dismiss_celebration() -> void:
    if meta != null and not _celebrating_id.is_empty():
        meta.dismiss_celebration(_celebrating_id)
    _celebrating_id = ""
    celebration_dim.visible = false
    (celebration_dim.get_meta("center") as CenterContainer).visible = false
    _refresh()
    _maybe_show_celebration()

func _show_tutorial(start_after: bool) -> void:
    _clear_modal()
    _set_modal_dimensions(605,420)
    _label(dialog_box, "COMO JOGAR  ·  KUBROGUE", 27)
    _label(dialog_box, "1. Leve o cursor em forma de mão sobre um cubo colorido. Clique ou segure para girar camadas de verdade.", 18)
    _label(dialog_box, "2. Cubos resolvidos concedem moedas permanentes e XP da partida. Novos tipos exigem mais giros.", 18)
    _label(dialog_box, "3. A partida tem dez ondas em dois atos: mini-chefe Elite 3×3 na onda 5 e chefe final Titã 5×5 + Elite na onda 10. Chefes são obrigatórios!", 18)
    _label(dialog_box, "4. Fique ativo: o Dourado foge do cursor (clique para travar), o Blindado tem escudo de 3 cliques, pontos fracos valem moedas e eventos mudam a onda.", 18)
    _label(dialog_box, "5. Resolva 4 cubos em sequência para ativar FEVER: +20% moedas e até +6 segundos de bônus por onda. Cartas e pausas congelam o relógio do Fever.", 18)
    _label(dialog_box, "6. Complete contratos, visite a Oficina e escolha rotas entre ondas. No Ato 2, Mestre e Titã se dividem em cubinhos!", 18)
    if start_after:
        _button(dialog_box, "ENTENDI — COMEÇAR PARTIDA", _finish_tutorial_and_play, 420)
    else:
        _button(dialog_box, "VOLTAR AO MENU", _close_modal, 420)
    _open_modal()

func _finish_tutorial_and_play() -> void:
    if not session.finish_tutorial():
        feedback_label.text = session.last_error
        return
    _open_game()

func _show_bestiary() -> void:
    _clear_modal()
    _set_modal_dimensions(860,510)
    var heading := _label(dialog_box,"◈  BESTIÁRIO DO JARDIM",25)
    heading.name = "Title"
    if not journal.last_error.is_empty():
        var warning := _label(dialog_box,journal.last_error,13)
        warning.name = "Muted"
        warning.autowrap_mode = TextServer.AUTOWRAP_WORD
    var discovered: int = journal.discovery_total()
    var total_solved := 0
    for entry in journal.CATALOG:
        total_solved += journal.solved_count(String(entry["id"]))
    _label(dialog_box,"%d / 7 DESCOBERTOS     ◆     %d CUBOS RESOLVIDOS" % [
        discovered,total_solved],16)
    var hall := _button(dialog_box,"🏆 HISTÓRICO DE PARTIDAS",_show_history,380)
    hall.name = "OpenHistory"
    hall.set_meta("arcade_variant","gold")
    var gallery := GridContainer.new()
    gallery.name = "SpeciesGallery"
    gallery.columns = 2
    gallery.add_theme_constant_override("h_separation",12)
    gallery.add_theme_constant_override("v_separation",12)
    dialog_box.add_child(gallery)
    var shades := {
        "golden":Color("#ddaa41"), "armored":Color("#9e8bda"),
        "elite":Color("#bf82cb"), "master4":Color("#78cddd"),
        "master5":Color("#e8accd")
    }
    for entry in journal.CATALOG:
        var kind: String = String(entry["id"])
        var amount: int = journal.solved_count(kind)
        var known := amount > 0
        var panel := PanelContainer.new()
        panel.name = "Species_%s" % kind
        panel.custom_minimum_size = Vector2(371,154)
        panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        panel.set_meta("skill_category",
            "Moedas" if known and String(entry["rarity"]) in ["RARO","LENDÁRIO"] else "Controle")
        gallery.add_child(panel)
        var content := HBoxContainer.new()
        content.add_theme_constant_override("separation",12)
        panel.add_child(content)
        var preview := CubePreview.new()
        preview.name = "Preview"
        preview.custom_minimum_size = Vector2(110,112)
        content.add_child(preview)
        preview.configure(int(entry["dimension"]),known,
            shades.get(kind,Color("#65bea4")))
        var fields := VBoxContainer.new()
        fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        fields.add_theme_constant_override("separation",5)
        content.add_child(fields)
        var caption := _label(fields,
            String(entry["name"]) if known else "???  ·  A DESCOBRIR",17)
        caption.name = "Title"
        _label(fields,String(entry["rarity"]) if known else "BLOQUEADO",12)
        _label(fields,"%d×%d×%d  ·  %d MOEDAS" % [
            int(entry["dimension"]),int(entry["dimension"]),
            int(entry["dimension"]),int(entry["coins"])
        ] if known else "ESPÉCIE AINDA OCULTA",12)
        var description := _label(fields,
            String(entry["detail"]) if known else "Encontre no Jardim para revelar.",12)
        description.custom_minimum_size.y = 35
        _label(fields,"RESOLVIDOS  %d" % amount if known else "NÃO DESCOBERTO",12)
    var divider := HSeparator.new()
    dialog_box.add_child(divider)
    var contracts_title := _label(dialog_box,"CONTRATOS DA PARTIDA",21)
    contracts_title.name = "Title"
    _label(dialog_box,"Bônus recebidos ao concluir desafios. Nada para resgatar manualmente.",13)
    var goals := GridContainer.new()
    goals.name = "ContractGallery"
    goals.columns = 2
    goals.add_theme_constant_override("h_separation",10)
    goals.add_theme_constant_override("v_separation",10)
    dialog_box.add_child(goals)
    for goal in journal.CONTRACTS:
        var card := PanelContainer.new()
        card.name = "Contract_%s" % String(goal["id"])
        card.custom_minimum_size = Vector2(360,90)
        card.set_meta("skill_category","Moedas")
        goals.add_child(card)
        var body := VBoxContainer.new()
        body.add_theme_constant_override("separation",6)
        card.add_child(body)
        _label(body,"%s  ·  +%d" % [
            String(goal["title"]),int(goal["reward"])],16)
        _label(body,String(goal["detail"]),13)
    _button(dialog_box,"VOLTAR",_close_modal,210)
    _open_modal()

func _history_card(parent: Node, item: Dictionary) -> void:
    var medal: String = String(item["medal"])
    var card := PanelContainer.new()
    card.name = "Run_%d" % int(item["run_id"])
    card.custom_minimum_size = Vector2(350,153)
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(card)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#fff2d3") if medal == "gold" else (
        Color("#eaf2f4") if medal == "silver" else (
            Color("#f4e5d9") if medal == "bronze" else Color("#f1f5ec")))
    style.border_color = Color("#dca548") if medal == "gold" else (
        Color("#9aafba") if medal == "silver" else (
            Color("#c49a79") if medal == "bronze" else Color("#96b7a5")))
    style.set_border_width_all(2)
    style.set_corner_radius_all(13)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    card.add_theme_stylebox_override("panel",style)
    var body := VBoxContainer.new()
    body.add_theme_constant_override("separation",6)
    card.add_child(body)
    var top := _label(body,HistoryScript.medal_title(medal),16)
    top.name = "Title"
    var mode: String = "DESAFIO DO DIA " + String(item["date"]) if String(item["mode"]) == "daily" else "MODO NORMAL"
    _label(body,"%s    ·    ONDA %d/10" % [mode,int(item["wave"])],13)
    _label(body,"%d cubos  ·  +%d moedas  ·  %d XP" % [
        int(item["cubes"]),int(item["coins"]),int(item["xp"])],14)
    _label(body,"COMBO x%d  ·  %d FEVER  ·  %d CONTRATOS" % [
        int(item["combo"]),int(item["fevers"]),int(item["contracts"])],13)
    var stamp := _label(body,"RUN #%d  ·  %s" % [
        int(item["run_id"]),String(item["finished_at"])],11)
    stamp.name = "Muted"

func _show_history() -> void:
    history.retry_pending()
    _clear_modal()
    _set_modal_dimensions(858,505)
    var heading := _label(dialog_box,"✦  SALÃO DE MEDALHAS",25)
    heading.name = "Title"
    var stats := _label(dialog_box,"%d PARTIDAS RECENTES  ·  %d VITÓRIAS  ·  COMBO RECORDE x%d" % [
        history.runs.size(), history.victories(), history.best_by("combo")],15)
    stats.name = "Muted"
    if not history.last_error.is_empty():
        var caution := _label(dialog_box,history.last_error,13)
        caution.autowrap_mode = TextServer.AUTOWRAP_WORD
    var gallery := GridContainer.new()
    gallery.name = "HistoryGallery"
    gallery.columns = 2
    gallery.add_theme_constant_override("h_separation",12)
    gallery.add_theme_constant_override("v_separation",12)
    dialog_box.add_child(gallery)
    if history.runs.is_empty():
        _label(dialog_box,
            "Ainda não há resultados. Termine uma partida para conquistar sua primeira medalha!",17)
    for entry in history.recent():
        _history_card(gallery,entry)
    _button(dialog_box,"VOLTAR AO BESTIÁRIO",_show_bestiary,268)
    _open_modal()

func _show_settings() -> void:
    _clear_modal()
    _set_modal_dimensions(605,420)
    _label(dialog_box, "CONFIGURAÇÕES", 27)
    _label(dialog_box, "Áudio sintetizado original com volumes aplicados em tempo real. Partículas reduzidas e tremor opcional funcionam nas partidas.", 15)
    var opts: Dictionary = session.data["settings"]
    for id in ["music_volume", "effects_volume"]:
        _label(dialog_box, "Volume da música" if id == "music_volume" else "Volume dos efeitos", 18)
        var slider := HSlider.new()
        slider.custom_minimum_size = Vector2(440, 38)
        slider.min_value = 0.0
        slider.max_value = 1.0
        slider.step = 0.05
        slider.value = float(opts[id])
        slider.value_changed.connect(func(amount: float): session.set_setting(id, amount))
        dialog_box.add_child(slider)
    for id in ["reduced_particles", "screen_shake"]:
        var check := CheckBox.new()
        check.text = "Reduzir partículas" if id == "reduced_particles" else "Ativar tremor de câmera"
        check.button_pressed = bool(opts[id])
        check.toggled.connect(func(enabled: bool): session.set_setting(id, enabled))
        dialog_box.add_child(check)
    _button(dialog_box, "COMO JOGAR  ?", func(): _show_tutorial(false), 420)
    _button(dialog_box, "VOLTAR", _close_modal, 420)
    _open_modal()
