extends SceneTree
const FontService = preload("res://scripts/fases/font_service.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, msg: String) -> void:
    if not ok:
        failures += 1
        push_error("FONTE/ICONE FAIL: " + msg)

func _run() -> void:
    FontService.ensure_loaded()
    for font in [FontService.semibold(), FontService.bold(), FontService.extrabold()]:
        check(font != null, "peso Baloo 2 carrega dos bytes crus")
        check(font.get_string_size("Crepúsculo Mágico çãõé", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > 0,
            "acentos pt-BR medem na Baloo 2")
        check(not font.fallbacks.is_empty(), "fallback p/ símbolos ausentes na Baloo 2")
    check(ThemeDB.fallback_font == FontService.semibold(), "Baloo SemiBold é a fonte padrão da UI")
    var icon := Image.new()
    check(icon.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/icon.png")) == OK,
        "icon.png carrega")
    check(icon.get_size() == Vector2i(512, 512), "icon.png é 512x512")
    check(not FileAccess.get_file_as_bytes("res://assets/icon.ico").is_empty(), "icon.ico existe")
    var art := Image.new()
    check(art.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://assets/arte-hub.jpg")) == OK,
        "arte-hub.jpg carrega")
    check(not FileAccess.get_file_as_bytes("res://assets/fontes/OFL.txt").is_empty(),
        "licença OFL acompanha a fonte")
    print("KubRogue fonte/icone: %d failures" % failures)
    quit(0 if failures == 0 else 1)
