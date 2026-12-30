extends RefCounted
## Pacote Dopamina: regras puras da festa (sem cena, sem RNG, sem IO).
## Tudo que escala com valor/combo/configuracao mora aqui para ser
## testavel sem abrir a partida: contagens da explosao, tamanho do
## texto flutuante, contador animado, tom do pop pentatonico,
## hit-stop e nivel de chama do combo/Fever.
##
## Saves, economia e regras do jogo nao passam por aqui: este pacote
## e visual/sonoro, os numeros abaixo so decidem o tamanho da festa.

## Tetos duros de elementos simultaneos na camada de juice. Spawn novo
## alem do teto descarta o mais antigo: a festa nunca vaza nos.
const MAX_PIECES := 240
const MAX_SPARKS := 180
const MAX_COINS := 30
const MAX_TEXTS := 10
const MAX_RINGS := 8
const MAX_CARDS := 3

## Particulas reduzidas corta a festa para 40% (mais que metade),
## mantendo um minimo legivel para o jogador entender o que houve.
const REDUCED_FACTOR := 0.4

## Escala pentatonica maior (semitons): qualquer sequencia soa bem,
## entao o pop pode subir com o combo sem desafinar da musica.
const PENTATONIC := [0, 2, 4, 7, 9]
const POP_BASE_MIDI := 72 # C5
const COIN_BASE_MIDI := 84 # C6

## Cores candy dos adesivos, reusadas nas pecas da explosao.
const PIECE_COLORS := [
    Color("#ff2e3e"), Color("#ff7a1a"), Color("#ffd21f"),
    Color("#12d95e"), Color("#1e7bff"), Color("#b45cff"),
    Color("#ffffff"),
]

## Faixa de festa pelo valor do cubo: 0 aprendiz, 1 reforcado,
## 2 dourado/blindado, 3 elite/mestre/tita.
static func tier_for_value(value: int) -> int:
    if value >= 60:
        return 3
    if value >= 28:
        return 2
    if value >= 16:
        return 1
    return 0

static func scaled_count(count: int, reduced: bool, minimum: int = 0) -> int:
    if not reduced:
        return count
    return maxi(minimum, int(floor(float(count) * REDUCED_FACTOR)))

## Quantas pecas/faíscas/moedas uma resolucao cospe. Escala com o
## valor do cubo e com o combo; reduzido corta >= metade.
static func explosion_counts(value: int, combo: int, reduced: bool) -> Dictionary:
    var tier := tier_for_value(value)
    var combo_bonus := mini(maxi(combo, 0), 12)
    var pieces := 24 + tier * 16 + combo_bonus * 2
    var sparks := 16 + tier * 10 + combo_bonus
    var coins := mini(5 + tier * 3, 12)
    return {
        "tier": tier,
        "pieces": scaled_count(pieces, reduced, 8),
        "sparks": scaled_count(sparks, reduced, 5),
        "coins": scaled_count(coins, reduced, 2),
    }

## Tamanho do "+N" gigante: cubo caro e combo alto gritam mais alto.
static func floating_text_size(value: int, combo: int) -> int:
    var size := 46.0 + float(mini(maxi(value, 0), 120)) * 0.34 \
        + float(mini(maxi(combo, 0), 10)) * 1.6
    return int(round(clampf(size, 46.0, 96.0)))

## Contador de moedas animado: persegue o saldo real com velocidade
## proporcional a diferenca (chega em ~0.4-0.8 s) e encaixa no fim.
## Nunca passa do alvo: o numero exibido e sempre <= saldo salvo
## enquanto sobe, e igual a ele ao terminar.
static func counter_step(current: float, target: float, delta: float) -> float:
    if delta <= 0.0 or current == target:
        return current
    var diff := target - current
    var speed := maxf(45.0, absf(diff) * 3.2)
    var step := clampf(diff, -speed * delta, speed * delta)
    var next := current + step
    if absf(target - next) < 0.6:
        return target
    return next

## Nota do pop de resolucao: sobe a pentatonica com o combo e
## reinicia uma oitava acima a cada 5, no maximo +2 oitavas.
static func pop_midi(combo: int) -> int:
    var index := maxi(combo, 1) - 1
    var octave := mini(index / PENTATONIC.size(), 2)
    return POP_BASE_MIDI + int(PENTATONIC[index % PENTATONIC.size()]) + octave * 12

static func pop_frequency(combo: int) -> float:
    return 440.0 * pow(2.0, (float(pop_midi(combo)) - 69.0) / 12.0)

## Tilintar de cada moeda que chega na pilula: tambem pentatonico,
## subindo com o indice da moeda na mesma festa.
static func coin_midi(index: int) -> int:
    var i := maxi(index, 0)
    var octave := mini(i / PENTATONIC.size(), 1)
    return COIN_BASE_MIDI + int(PENTATONIC[i % PENTATONIC.size()]) + octave * 12

static func coin_frequency(index: int) -> float:
    return 440.0 * pow(2.0, (float(coin_midi(index)) - 69.0) / 12.0)

## Micro hit-stop da resolucao. Com tremor ligado, 45-87 ms; com
## tremor desligado, so o micro de 22-40 ms (nada agressivo).
## O relogio da onda pausa junto (ver game_stage), entao o jogador
## nao perde tempo de onda pelo freeze: e tempo de tela, nao de regra.
static func hit_stop_seconds(value: int, shake_enabled: bool) -> float:
    var tier := tier_for_value(value)
    if shake_enabled:
        return 0.045 + float(tier) * 0.014
    return 0.022 + float(tier) * 0.006

## Nivel de chama do medidor de combo: 0 apagado, 1 faisca (combo
## 2-3), 2 fogo (combo 4+ ou Fever), 3 inferno (Fever com combo 8+).
static func flame_level(combo: int, fever_active: bool) -> int:
    if fever_active and combo >= 8:
        return 3
    if fever_active or combo >= 4:
        return 2
    if combo >= 2:
        return 1
    return 0

## Urgencia dos ultimos 10 s: 0 fora da janela, 1 no zero.
static func urgency(time_left: float) -> float:
    if time_left >= 10.0:
        return 0.0
    return clampf((10.0 - maxf(time_left, 0.0)) / 10.0, 0.0, 1.0)
