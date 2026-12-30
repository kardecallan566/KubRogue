extends RefCounted
## Pacote Ajudantes (redirecionamento do K.A.D.E.C, 29/12/2026):
## os ajudantes sao SLIMES. Eles caminham pelo mapa, DEVORAM kubos e
## o kubo vai montando dentro do corpo translucido; quando monta, o
## slime brilha e o JOGADOR clica nele para estourar a recompensa —
## clique final do jogador, anti-idle preservado. Capacidade cresce
## com nivel (1 -> 2 -> 3 kubos simultaneos), cores alteraveis.
## Chefe/mini-chefe nunca e comido; Blindado so com escudo quebrado.

const MAX_SLIMES := 3
const MAX_LEVEL := 3
const ENERGY_MAX := 100.0
## Dreno montando/caminhando com alvo; dormir recarrega devagar;
## resolver/coletar do jogador recarrega rapido.
const ENERGY_DRAIN := 5.0
const ENERGY_SLEEP_REGEN := 3.0
const ENERGY_PER_SOLVE := 20.0
const ENERGY_PER_COIN := 5.0
const ENERGY_PER_WEAK := 10.0
const SLEEP_AT := 0.5
const WAKE_AT := 18.0
const FEVER_SPEED := 1.4
const BOSS_WAVES := [4, 9]
## Kubos comiveis: comuns/elite, Dourado (se alcancar) e Blindado
## sem escudo. Mestre/Tita sao grandes demais; chefe nunca.
const EDIBLE_KINDS := ["apprentice", "reinforced", "elite", "golden", "armored"]

## Precos na escala da run de 10 ondas (~2.146 moedas base).
## Contratar o 1o/2o/3o slime; subir NV1->2 e NV2->3 por slime.
## Equipe maxima (3 slimes NV3) = 430 + 3*340 = 1.450 moedas.
const HIRE_PRICES := [90, 140, 200]
const UPGRADE_PRICES := [130, 210]
const CAPACITY := [1, 2, 3]          # kubos simultaneos dentro
const BODY_RADIUS := [0.74, 0.97, 1.20]
const SPEED := [2.05, 2.30, 2.55]   # u/s (Dourado foge a 1,7)
const TURN_INTERVAL := [2.2, 1.7, 1.3] # s por giro montando dentro
## Cheio anda mais devagar: -18% por kubo carregado.
const FULL_SLOW := 0.18

const COLORS := [
    {"name": "Verde", "hex": "#3fe06a"},
    {"name": "Azul", "hex": "#35b6ff"},
    {"name": "Rosa", "hex": "#ff7ac2"},
    {"name": "Laranja", "hex": "#ff9a3d"},
    {"name": "Roxo", "hex": "#a678ff"},
    {"name": "Amarelo", "hex": "#ffd93d"},
    # Pacote 3: cores da trilha de desbloqueios (indices 6-9).
    {"name": "Turquesa", "hex": "#2fe0c8"},
    {"name": "Coral", "hex": "#ff7a66"},
    {"name": "Dourado", "hex": "#ffbe2e"},
    {"name": "Galáxia", "hex": "#6a3df0"},
]

static func hire_price(current_count: int, discount_rate: float = 0.0) -> int:
    if current_count >= MAX_SLIMES:
        return -1
    return _discounted(HIRE_PRICES[clampi(current_count, 0, MAX_SLIMES - 1)],
        discount_rate)

static func upgrade_price(level: int, discount_rate: float = 0.0) -> int:
    if level >= MAX_LEVEL:
        return -1
    return _discounted(UPGRADE_PRICES[clampi(level - 1, 0, MAX_LEVEL - 2)],
        discount_rate)

static func _discounted(base: int, discount_rate: float) -> int:
    if discount_rate <= 0.0:
        return base
    return maxi(1, int(round(float(base) * (1.0 - discount_rate))))

static func capacity(level: int) -> int:
    return CAPACITY[clampi(level - 1, 0, MAX_LEVEL - 1)]

static func body_radius(level: int) -> float:
    return BODY_RADIUS[clampi(level - 1, 0, MAX_LEVEL - 1)]

static func speed(level: int, carried: int, fever: bool) -> float:
    var base := float(SPEED[clampi(level - 1, 0, MAX_LEVEL - 1)])
    base *= 1.0 - FULL_SLOW * float(carried)
    return base * (FEVER_SPEED if fever else 1.0)

static func turn_interval(level: int, fever: bool) -> float:
    var base := float(TURN_INTERVAL[clampi(level - 1, 0, MAX_LEVEL - 1)])
    return base / (FEVER_SPEED if fever else 1.0)

static func color_of(index: int) -> Color:
    return Color(String(COLORS[wrapi(index, 0, COLORS.size())]["hex"]))

static func color_name(index: int) -> String:
    return String(COLORS[wrapi(index, 0, COLORS.size())]["name"])

static func is_boss_wave(wave_index: int) -> bool:
    return wave_index in BOSS_WAVES

## Pode devorar? Chefe nunca; Blindado so com escudo quebrado (ou
## antes da onda do escudo, quando shield_broken vem true da cena).
static func edible(kind: String, is_boss: bool, shield_broken: bool) -> bool:
    if is_boss or not (kind in EDIBLE_KINDS):
        return false
    if kind == "armored" and not shield_broken:
        return false
    return true

static func energy_after_work(energy: float, seconds: float,
        fever: bool) -> float:
    if fever:
        return clampf(energy, 0.0, ENERGY_MAX)
    return clampf(energy - ENERGY_DRAIN * seconds, 0.0, ENERGY_MAX)

static func energy_after_sleep(energy: float, seconds: float) -> float:
    return clampf(energy + ENERGY_SLEEP_REGEN * seconds, 0.0, ENERGY_MAX)

static func energy_after_gain(energy: float, gain: float) -> float:
    return clampf(energy + gain, 0.0, ENERGY_MAX)

static func sleeping_after(was_sleeping: bool, energy: float) -> bool:
    if was_sleeping:
        return energy < WAKE_AT
    return energy <= SLEEP_AT
