extends RefCounted
## Pacote 1: regras puras das mecanicas ativas (sem cena, sem IO).
## A cena C12 cuida do visual/input; aqui ficam os numeros e transicoes
## testaveis: Fugitivo, escudo do Blindado, ponto fraco, divisao e eventos.

# --- Estreias (indice de onda, 0-based) ---
const FUGITIVE_FROM_WAVE := 1   # onda 2: Dourado foge do cursor
const SHIELD_FROM_WAVE := 2     # onda 3: Blindado ganha escudo
const WEAK_POINT_FROM_WAVE := 3 # onda 4: ponto fraco periodico
const EVENT_FROM_WAVE := 3      # onda 4: primeiro evento de onda
const SPLIT_FROM_WAVE := 5      # onda 6 (Ato 2): Mestre/Tita se divide

# --- Fugitivo ---
const FUGITIVE_SPEED := 1.7        # unidades/s fugindo do cursor
const FUGITIVE_LOCK_SECONDS := 4.0 # janela travado apos o clique
const FIELD_BOUNDS := Rect2(-4.6, -2.35, 9.2, 4.7) # x, z jogaveis (fora da HUD)

# --- Escudo do Blindado ---
const SHIELD_CLICKS := 3           # cliques rapidos para quebrar
const SHIELD_WINDOW := 2.5         # sem clicar por esse tempo, regenera

# --- Ponto fraco ---
const WEAK_POINT_INTERVAL := 14.0  # a cada ~14s um cubo pulsa
const WEAK_POINT_WINDOW := 4.0     # janela para clicar no ponto
const WEAK_POINT_COINS := 15       # regra unica: +15 moedas, sem giro gratis

# --- Divisao ---
const SPLIT_CHILDREN := 2
const SPLIT_CHILD_KIND := "apprentice"

# --- Eventos de onda ---
const EVENTS := ["ventania", "chuva_moedas", "eclipse", "gigante"]
const EVENT_INFO := {
    "ventania": {"title": "VENTANIA!", "detail": "Rajadas empurram os cubos pelo campo."},
    "chuva_moedas": {"title": "CHUVA DE MOEDAS!", "detail": "Clique nas moedas que caem: +5 cada."},
    "eclipse": {"title": "ECLIPSE!", "detail": "O campo escurece e os cubos brilham."},
    "gigante": {"title": "CUBO GIGANTE!", "detail": "Um Mestre gigante surge no centro do campo."}
}
const RAIN_COIN_VALUE := 5
const GUST_INTERVAL := 6.0
const GUST_SECONDS := 1.2
const GUST_SPEED := 0.95

static func fugitive_active(kind: String, wave_index: int) -> bool:
    return kind == "golden" and wave_index >= FUGITIVE_FROM_WAVE

static func shield_active(kind: String, wave_index: int) -> bool:
    return kind == "armored" and wave_index >= SHIELD_FROM_WAVE

static func splits(kind: String, wave_index: int) -> bool:
    # So no Ato 2 e nunca nos chefes da onda 10 (wave_index 9): o Tita final
    # nao se divide, para a vitoria depender so dos dois chefes.
    return (kind == "master4" or kind == "master5") \
        and wave_index >= SPLIT_FROM_WAVE and wave_index < 9

static func clamp_field(point: Vector2) -> Vector2:
    # Margem interna: o cubo nunca encosta na borda do campo/HUD.
    return Vector2(
        clampf(point.x, FIELD_BOUNDS.position.x + 0.05,
            FIELD_BOUNDS.position.x + FIELD_BOUNDS.size.x - 0.05),
        clampf(point.y, FIELD_BOUNDS.position.y + 0.05,
            FIELD_BOUNDS.position.y + FIELD_BOUNDS.size.y - 0.05))

## Um passo da fuga: anda para longe do cursor, sem sair do campo.
## Se o cursor esta longe (>2.6), o Dourado so deriva devagar.
static func fugitive_step(position: Vector2, cursor: Vector2, delta: float) -> Vector2:
    var away := position - cursor
    var distance := away.length()
    if distance < 0.001:
        away = Vector2(1, 0)
        distance = 1.0
    var speed := FUGITIVE_SPEED if distance < 2.6 else FUGITIVE_SPEED * 0.25
    var next := position + away.normalized() * speed * delta
    # Encurralado na borda: desliza ao longo dela em vez de travar no canto.
    next = clamp_field(next)
    if next.distance_to(position) < speed * delta * 0.25:
        var slide := Vector2(-away.y, away.x).normalized() * speed * delta
        next = clamp_field(position + slide)
    return next

## Estado do escudo de um Blindado. register_click devolve true no clique
## que quebra; tick regenera as rachaduras se o jogador demorar.
class Shield:
    ## Pacote 3: mutador Escudos Reforcados sobe para 5.
    var clicks_required := SHIELD_CLICKS
    var cracks := 0
    var broken := false
    var since_click := 0.0

    func register_click() -> bool:
        if broken:
            return false
        cracks += 1
        since_click = 0.0
        if cracks >= clicks_required:
            broken = true
            return true
        return false

    func tick(delta: float) -> bool:
        if broken or cracks == 0:
            return false
        since_click += delta
        if since_click >= SHIELD_WINDOW:
            cracks = 0
            since_click = 0.0
            return true
        return false

## Sorteio de eventos da run: deterministico pela seed, sem repetir em
## sequencia. Ondas de chefe (5 e 10) nao tem evento; Ato 1 so a onda 4;
## Ato 2 (ondas 6-9) tem evento em todas.
class EventScheduler:
    var plan: Dictionary = {} # wave_index -> event id

    func _init(seed_value: int) -> void:
        var rng := RandomNumberGenerator.new()
        rng.seed = maxi(1, seed_value) * 7919 + 104729
        var previous := ""
        for wave_index in [3, 5, 6, 7, 8]:
            var pool: Array[String] = []
            for event_id in EVENTS:
                if String(event_id) != previous:
                    pool.append(String(event_id))
            var chosen: String = pool[rng.randi_range(0, pool.size() - 1)]
            plan[wave_index] = chosen
            previous = chosen

    func event_for(wave_index: int) -> String:
        return String(plan.get(wave_index, ""))
