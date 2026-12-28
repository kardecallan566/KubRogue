extends Node
## Fonte própria do KubRogue: Baloo 2 (OFL, ver assets/fontes/OFL.txt).
## Pesos estáticos enxutos (SemiBold/Bold/ExtraBold, latin + latin-ext)
## lidos dos bytes crus, sem import metadata, para o cold-start num clone
## fresco continuar funcionando — mesmo padrão dos fundos e do cursor.
## A Baloo 2 não tem símbolos como ⚑ ⏱ ♥ ✦ ⓘ ⏸ ↻ ⌂ ◈ ✧; cada peso
## usa a fonte padrão do Godot como fallback só para esses glifos.

const PATHS := {
    "semibold": "res://assets/fontes/Baloo2-SemiBold.ttf",
    "bold": "res://assets/fontes/Baloo2-Bold.ttf",
    "extrabold": "res://assets/fontes/Baloo2-ExtraBold.ttf",
}

static var _fonts: Dictionary = {}
static var _default_font: Font = null

func _ready() -> void:
    ensure_loaded()

static func ensure_loaded() -> void:
    if not _fonts.is_empty():
        return
    if _default_font == null:
        _default_font = ThemeDB.fallback_font
    for key in PATHS:
        var bytes := FileAccess.get_file_as_bytes(String(PATHS[key]))
        if bytes.is_empty():
            push_error("Fonte não encontrada: " + String(PATHS[key]))
            continue
        var font := FontFile.new()
        font.data = bytes
        if _default_font != null and font != _default_font:
            font.fallbacks = [_default_font]
        _fonts[key] = font
    if _fonts.has("semibold"):
        ThemeDB.fallback_font = _fonts["semibold"]

static func semibold() -> Font:
    ensure_loaded()
    return _fonts.get("semibold", _default_font)

static func bold() -> Font:
    ensure_loaded()
    return _fonts.get("bold", semibold())

static func extrabold() -> Font:
    ensure_loaded()
    return _fonts.get("extrabold", bold())
