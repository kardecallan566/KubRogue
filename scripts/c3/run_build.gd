extends RefCounted
class_name KubRogueRunBuild
## Fourteen original run-scoped skills. No monetization or permanent stats.
## Cards are offered immediately after a safe solve, while the world is paused.
## Pacote 1: run de 10 ondas rende ~185 XP; 10 limiares = ate 10 escolhas,
## a ultima por volta da onda 9. Os 5 primeiros sao os originais do C3.
## Pacote 2: +6 cartas ativas (chuva, mao dupla, congelar, bomba, ima,
## espelho) que mudam o jeito de jogar; efeitos na cena C12, regras aqui.
const XP_THRESHOLDS := [5, 12, 21, 32, 45, 60, 77, 96, 117, 140]
const MAX_RANK := 3
const CARDS := [
    {"id":"pulso_agil", "name":"Pulso ágil", "tag":"Velocidade", "description":"Menos tempo entre giros", "value":"-8% por nível"},
    {"id":"dedo_certeiro", "name":"Dedo certeiro", "tag":"Precisão", "description":"Uma rotação extra periodicamente", "value":"a cada 7/6/5 ações"},
    {"id":"luva_magnetica", "name":"Luva magnética", "tag":"Alcance", "description":"Amplia o alcance do cursor", "value":"+12% por nível"},
    {"id":"bolsa_encantada", "name":"Bolsa encantada", "tag":"Moedas", "description":"Aumenta o valor de cada solução", "value":"+15% por nível"},
    {"id":"ritmo_mestre", "name":"Ritmo de mestre", "tag":"Combo", "description":"Bônus de moedas após 3 soluções", "value":"+10/15/20%"},
    {"id":"folego_extra", "name":"Fôlego extra", "tag":"Tempo", "description":"Tempo extra em ondas futuras", "value":"+8/12/16 s"},
    {"id":"olhar_cubista", "name":"Olhar de cubista", "tag":"Controle", "description":"Menos giros em reforçados futuros", "value":"-1/2/3 giros"},
    {"id":"mao_paciente", "name":"Mão paciente", "tag":"Defesa", "description":"Recupera estabilidade ao fim da onda", "value":"+5/8/12"},
    {"id":"chuva_moedas", "name":"Chuva de moedas", "tag":"Moedas", "description":"Resolver solta moedas clicáveis no campo", "value":"1/2/3 moedas de +5"},
    {"id":"mao_dupla", "name":"Mão dupla", "tag":"Giros", "description":"O vizinho mais próximo gira de graça", "value":"a cada 6/5/4 giros seus"},
    {"id":"congelar_tempo", "name":"Congelar o tempo", "tag":"Tempo", "description":"Ativar o Fever congela o relógio da onda", "value":"2/3/4 s congelados"},
    {"id":"cubo_bomba", "name":"Cubo bomba", "tag":"Explosão", "description":"Resolver gira os cubos vizinhos", "value":"1/2/3 giros grátis"},
    {"id":"ima_cubos", "name":"Ímã de cubos", "tag":"Alcance", "description":"Cubos próximos deslizam até o cursor", "value":"puxão fraco/forte/máximo"},
    {"id":"espelho_magico", "name":"Espelho mágico", "tag":"Moedas", "description":"Próximo cubo resolvido paga o dobro", "value":"1/2/3 cargas por onda"},
    # Pacote 3: cartas da trilha de desbloqueios (pool gated pela meta).
    {"id":"fome_slime", "name":"Fome de Slime", "tag":"Slimes", "description":"Slimes montam kubos mais rápido", "value":"+20/40/60% velocidade"},
    {"id":"combo_eterno", "name":"Combo Eterno", "tag":"Combo", "description":"Janela do combo dura mais", "value":"+4/8/12 s de janela"},
    {"id":"bolso_fundo", "name":"Bolso Fundo", "tag":"Oficina", "description":"Oficina mais barata na run", "value":"-5/10/15% nos preços"}
]
var ranks: Dictionary = {}
var xp_level := 1
var pending := 0
var offers_taken := 0
var move_count := 0
var current_offer: Array[String] = []
var last_offer: Array[String] = [] # trio da oferta anterior (anti-repeticao)
var double_hand_count := 0 # giros do jogador contados p/ Mao dupla
var mirror_charges := 0 # cargas vivas do Espelho magico
var rng := RandomNumberGenerator.new()
## Pacote 3: cartas liberadas pela meta (vazio = todas, legado/testes).
var allowed_cards: Array = []
## Pacote 3.5: no Mesa Cheia da arvore (oferta com 4 cartas).
var offer_size := 3

func reset(seed_value: int = 2026) -> void:
    ranks.clear()
    for card in CARDS:
        ranks[card["id"]] = 0
    xp_level = 1
    pending = 0
    offers_taken = 0
    move_count = 0
    current_offer.clear()
    last_offer.clear()
    double_hand_count = 0
    mirror_charges = 0
    rng.seed = seed_value

func rank(id: String) -> int:
    return int(ranks.get(id, 0))

func register_xp(total: int) -> void:
    # Level-ups are cumulative and each threshold produces at most one offer.
    while xp_level <= XP_THRESHOLDS.size() and total >= int(XP_THRESHOLDS[xp_level - 1]):
        xp_level += 1
        pending += 1

func card_data(id: String) -> Dictionary:
    for card in CARDS:
        if String(card["id"]) == id:
            return card
    return {}

func roll_offer() -> Array[String]:
    if pending <= 0:
        return []
    if not current_offer.is_empty():
        return current_offer.duplicate()
    var pool: Array[String] = []
    for card in CARDS:
        var id: String = card["id"]
        if rank(id) < MAX_RANK and card_allowed(id):
            pool.append(id)
    while current_offer.size() < offer_size and not pool.is_empty():
        var idx := rng.randi_range(0, pool.size() - 1)
        current_offer.append(pool[idx])
        pool.remove_at(idx)
    # Pacote 2: nunca repetir o mesmo trio em ofertas consecutivas. Se o
    # sorteio cair no trio anterior e houver carta fora dele no pool, troca
    # a ultima vaga pela primeira alternativa (deterministico, sem RNG extra;
    # no fim da run, com pool <= 3, repetir pode ser inevitavel).
    if current_offer.size() == offer_size \
            and _same_trio(current_offer, last_offer) \
            and not pool.is_empty():
        current_offer[offer_size - 1] = pool[0]
    return current_offer.duplicate()

static func _same_trio(a: Array[String], b: Array[String]) -> bool:
    if a.size() != b.size() or a.is_empty():
        return false
    for id in a:
        if not b.has(id):
            return false
    return true

func select_card(id: String) -> bool:
    if pending <= 0 or not current_offer.has(id) or rank(id) >= MAX_RANK:
        return false
    ranks[id] = rank(id) + 1
    pending -= 1
    offers_taken += 1
    last_offer = current_offer.duplicate()
    current_offer.clear()
    if id == "espelho_magico":
        mirror_charges += 1 # carga imediata ao escolher/subir de nivel
    if id == "mao_dupla":
        double_hand_count = 0 # novo periodo recomeca o ciclo de giros
    return true

func discard_pending() -> void:
    pending = 0
    current_offer.clear()

func cooldown(base: float = 0.34) -> float:
    return maxf(0.16, base * (1.0 - 0.08 * rank("pulso_agil")))

func reach(base: float = 0.95) -> float:
    return base * (1.0 + 0.12 * rank("luva_magnetica"))

func record_action_bonus_move() -> bool:
    move_count += 1
    var r := rank("dedo_certeiro")
    if r == 0:
        return false
    var each := 8 - r # ranks 1/2/3 -> every 7/6/5 actions
    return move_count % each == 0

func money_bonus(combo: int) -> float:
    var bonus := 0.15 * rank("bolsa_encantada")
    var rhythm := rank("ritmo_mestre")
    if combo >= 3 and rhythm > 0:
        bonus += [0.0, 0.10, 0.15, 0.20][rhythm]
    return minf(bonus, 1.50)

func time_bonus() -> float:
    return float([0, 8, 12, 16][rank("folego_extra")])

func reinforced_reduction() -> int:
    return rank("olhar_cubista")

func stability_heal() -> int:
    return int([0, 5, 8, 12][rank("mao_paciente")])

# --- Pacote 2: regras das cartas novas (a cena C12 aplica os efeitos) ---

## Chuva de moedas: moedas coletaveis (+5, valor do evento) por resolucao.
func rain_coins_per_solve() -> int:
    return rank("chuva_moedas") # 0/1/2/3

## Mao dupla: a cada N giros do jogador, o vizinho mais proximo gira gratis.
func double_hand_every() -> int:
    return int([0, 6, 5, 4][rank("mao_dupla")])

## Conta um giro do jogador; true quando o giro gratis da Mao dupla vence.
func record_double_hand_turn() -> bool:
    var each := double_hand_every()
    if each == 0:
        return false
    double_hand_count += 1
    return double_hand_count % each == 0

## Congelar o tempo: segundos de relogio congelado ao ativar o Fever.
func freeze_seconds() -> float:
    return float([0, 2, 3, 4][rank("congelar_tempo")])

## Cubo bomba: giros gratis nos vizinhos dentro do raio ao resolver.
func bomb_turns() -> int:
    return rank("cubo_bomba") # 0/1/2/3

func bomb_radius() -> float:
    return 2.7

## Ima de cubos: velocidade do deslize ate o cursor e alcance do puxao.
## Rank 3 (1.15) quase cancela a fuga do Dourado (1.7) sem travar o bicho.
func magnet_strength() -> float:
    return float([0.0, 0.55, 0.85, 1.15][rank("ima_cubos")])

func magnet_radius() -> float:
    return float([0.0, 2.2, 2.6, 3.0][rank("ima_cubos")])

## Espelho magico: cargas por onda (= rank), +1 imediata ao escolher,
## renovadas no inicio de cada onda; cada carga dobra um cubo resolvido.
func mirror_charges_per_wave() -> int:
    return rank("espelho_magico")

func refill_mirror_charges() -> void:
    mirror_charges = mirror_charges_per_wave()

func consume_mirror() -> bool:
    if mirror_charges <= 0:
        return false
    mirror_charges -= 1
    return true

func card_allowed(id: String) -> bool:
    return allowed_cards.is_empty() or allowed_cards.has(id)

## Pacote 3: efeitos das cartas da trilha.
func slime_speed_multiplier() -> float:
    return 1.0 + 0.20 * rank("fome_slime")

func combo_window_bonus() -> float:
    return float([0, 4, 8, 12][rank("combo_eterno")])

func workshop_discount_bonus() -> float:
    return 0.05 * rank("bolso_fundo")

func active_description() -> String:
    var parts: Array[String] = []
    for card in CARDS:
        var id: String = card["id"]
        if rank(id) > 0:
            parts.append("%s %d" % [String(card["name"]), rank(id)])
    return "  ·  ".join(parts) if not parts.is_empty() else "Sem habilidades"
