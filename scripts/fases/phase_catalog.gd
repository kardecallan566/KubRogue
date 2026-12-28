extends RefCounted
## Fases visuais do KubRogue: cada conceito aprovado vira uma fase jogável.
## A seleção vive em memória (static) e vale para Modo Normal e Desafio do
## Dia; nenhum save existente é lido, migrado ou alterado por este catálogo.
## Fundos são JPG lidos dos bytes crus (sem import metadata), mesmo padrão
## do cursor C5, para o jogo abrir num clone fresco antes do import do editor.
## O preset Windows inclui assets/fases/*.jpg pelo mesmo motivo.

const PHASES := [
    {
        "id": "jardim",
        "number": 1,
        "name": "Jardim Vivo",
        "identity": "Gramado ensolarado, flores e luz do dia.",
        "modifier": "Equilibrada · regras atuais",
        "background": "res://assets/fases/jardim.jpg",
        "bg_color": "#a4cd8c",
        "ambient_color": "#eef5e8",
        "ambient_energy": 0.85,
        "light_color": "#ffffff",
        "light_energy": 1.05,
        "dim": 1.0,
        "coin_bonus": 0.0,
        "wave_time_delta": 0.0,
        "workshop_discount": 0.0,
    },
    {
        "id": "oficina",
        "number": 2,
        "name": "Oficina Arcade",
        "identity": "Mesa de madeira, feltro verde e adesivos.",
        "modifier": "Oficina entre ondas 20% mais barata",
        "background": "res://assets/fases/oficina.jpg",
        "bg_color": "#7a5230",
        "ambient_color": "#fff1dd",
        "ambient_energy": 0.8,
        "light_color": "#ffe8c4",
        "light_energy": 1.0,
        "dim": 0.97,
        "coin_bonus": 0.0,
        "wave_time_delta": 0.0,
        "workshop_discount": 0.20,
    },
    {
        "id": "crepusculo",
        "number": 3,
        "name": "Crepúsculo Mágico",
        "identity": "Jardim noturno, lanternas e vaga-lumes.",
        "modifier": "+15% moedas por cubo · -5 s por onda",
        "background": "res://assets/fases/crepusculo.jpg",
        "bg_color": "#1d2a4a",
        "ambient_color": "#cdd8ff",
        "ambient_energy": 0.72,
        "light_color": "#b9c8ff",
        "light_energy": 0.92,
        "dim": 0.94,
        "coin_bonus": 0.15,
        "wave_time_delta": -5.0,
        "workshop_discount": 0.0,
    },
]

static var selected_id := "jardim"
static var _textures: Dictionary = {}

static func all() -> Array:
    return PHASES

static func definition(id: String) -> Dictionary:
    for phase in PHASES:
        if String(phase["id"]) == id:
            return phase
    return PHASES[0]

static func select(id: String) -> bool:
    for phase in PHASES:
        if String(phase["id"]) == id:
            selected_id = id
            return true
    return false

static func selected() -> Dictionary:
    return definition(selected_id)

static func coin_bonus(id: String = "") -> float:
    return float(definition(selected_id if id.is_empty() else id)["coin_bonus"])

static func wave_time_delta(id: String = "") -> float:
    return float(definition(selected_id if id.is_empty() else id)["wave_time_delta"])

static func workshop_discount(id: String = "") -> float:
    return float(definition(selected_id if id.is_empty() else id)["workshop_discount"])

static func discounted_price(base_price: int, id: String = "") -> int:
    if base_price < 0:
        return base_price
    var discount := workshop_discount(id)
    if discount <= 0.0:
        return base_price
    return maxi(1, int(round(float(base_price) * (1.0 - discount))))

static func texture_for(id: String = "") -> Texture2D:
    var phase := definition(selected_id if id.is_empty() else id)
    var key := String(phase["id"])
    if _textures.has(key):
        return _textures[key]
    var path := String(phase["background"])
    var bytes := FileAccess.get_file_as_bytes(path)
    if bytes.is_empty():
        push_error("Fundo da fase não encontrado: " + path)
        return null
    var image := Image.new()
    var status := image.load_jpg_from_buffer(bytes)
    if status != OK:
        push_error("Fundo da fase inválido (%d): %s" % [status, path])
        return null
    var texture := ImageTexture.create_from_image(image)
    _textures[key] = texture
    return texture
