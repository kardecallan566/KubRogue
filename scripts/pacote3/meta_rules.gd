extends RefCounted
## Pacote 3 (30/12/2026): desbloqueios progressivos + mutadores.
## Regras puras, sem IO: a trilha de marcos entre runs e o catalogo de
## mutadores (risco/recompensa). Quem ja joga nao perde nada: o conteudo
## atual continua liberado; desbloqueio so ADICIONA cartas novas, cores
## de slime novas, mutadores novos e o logo dourado. Dois mutadores ja
## nascem liberados para a variacao comecar na primeira partida.

## Estatisticas de vida inteira que alimentam os marcos.
const STAT_KEYS := [
    "runs", "wins", "best_wave", "total_cubes", "total_coins",
    "daily_days", "slime_hires", "slime_collects", "mutator_runs",
    "best_combo", "fevers",
    # Pacote 3.5: conquistas (chefes, fases, mutador vitorioso,
    # equipe de slimes, sequencia do desafio diario).
    "bosses", "wins_jardim", "wins_oficina", "wins_crepusculo",
    "mutator_wins", "mutator2_wins", "slime_team_best",
    "slime_level_best", "daily_streak_best",
]

const METRIC_LABELS := {
    "runs": "partidas concluídas",
    "wins": "vitórias",
    "best_wave": "melhor onda alcançada",
    "total_cubes": "kubos resolvidos no total",
    "total_coins": "moedas ganhas no total",
    "daily_days": "dias de Desafio do Dia jogados",
    "slime_hires": "slimes contratados",
    "slime_collects": "recompensas coletadas de slimes",
    "mutator_runs": "partidas com mutador",
    "best_combo": "melhor combo",
    "fevers": "Fevers ativados",
    "bosses": "chefes derrotados",
    "wins_jardim": "vitórias no Jardim Vivo",
    "wins_oficina": "vitórias na Oficina Arcade",
    "wins_crepusculo": "vitórias no Crepúsculo Mágico",
    "mutator_wins": "vitórias com mutador",
    "mutator2_wins": "vitórias com 2 mutadores",
    "slime_team_best": "maior equipe de slimes",
    "slime_level_best": "maior nível de slime",
    "daily_streak_best": "maior sequência do Desafio do Dia",
}

## Trilha em ordem de curva: primeiro desbloqueio na 1a partida
## concluida, o grosso entre 2 e 6 partidas, cauda longa para quem
## volta sempre. "kind" diz o que entra no jogo; "ref" e o id do
## conteudo (carta, cor de slime, mutador ou cosmetico).
const UNLOCKS := [
    {"id": "mut_slimes_famintos", "kind": "mutador", "ref": "slimes_famintos",
        "icon": "◉", "name": "Mutador: Slimes Famintos",
        "detail": "Slimes montam 50% mais rápido e drenam o dobro de energia.",
        "metric": "runs", "goal": 1},
    {"id": "carta_fome_slime", "kind": "carta", "ref": "fome_slime",
        "icon": "◆", "name": "Carta: Fome de Slime",
        "detail": "Nova carta no pool: slimes montam +20/40/60% mais rápido.",
        "metric": "best_wave", "goal": 5},
    {"id": "cor_turquesa", "kind": "cor", "ref": "6",
        "icon": "●", "name": "Cor de slime: Turquesa",
        "detail": "Nova cor para pintar seus slimes na oficina.",
        "metric": "total_cubes", "goal": 50},
    {"id": "mut_escudos", "kind": "mutador", "ref": "escudos_reforcados",
        "icon": "⬢", "name": "Mutador: Escudos Reforçados",
        "detail": "Escudo do Blindado pede 5 cliques em vez de 3.",
        "metric": "wins", "goal": 1},
    {"id": "carta_combo_eterno", "kind": "carta", "ref": "combo_eterno",
        "icon": "◆", "name": "Carta: Combo Eterno",
        "detail": "Nova carta no pool: janela do combo +4/8/12 s.",
        "metric": "best_combo", "goal": 8},
    {"id": "cor_coral", "kind": "cor", "ref": "7",
        "icon": "●", "name": "Cor de slime: Coral",
        "detail": "Nova cor para pintar seus slimes na oficina.",
        "metric": "total_coins", "goal": 3000},
    {"id": "mut_combo_selvagem", "kind": "mutador", "ref": "combo_selvagem",
        "icon": "✦", "name": "Mutador: Combo Selvagem",
        "detail": "Fever ativa com combo 3, mas a estabilidade máxima cai 20.",
        "metric": "fevers", "goal": 5},
    {"id": "mut_gigantes", "kind": "mutador", "ref": "kubos_gigantes",
        "icon": "■", "name": "Mutador: Kubos Gigantes",
        "detail": "Kubos 25% maiores e com +2 giros de embaralhamento.",
        "metric": "total_cubes", "goal": 200},
    {"id": "cor_dourado", "kind": "cor", "ref": "8",
        "icon": "●", "name": "Cor de slime: Dourado",
        "detail": "Slime dourado brilhante para a equipe.",
        "metric": "daily_days", "goal": 3},
    {"id": "carta_bolso_fundo", "kind": "carta", "ref": "bolso_fundo",
        "icon": "◆", "name": "Carta: Bolso Fundo",
        "detail": "Nova carta no pool: oficina 5/10/15% mais barata.",
        "metric": "slime_collects", "goal": 15},
    {"id": "mut_mao_lenta", "kind": "mutador", "ref": "mao_lenta",
        "icon": "☾", "name": "Mutador: Mão Lenta",
        "detail": "Giros 25% mais lentos, moedas bem maiores.",
        "metric": "mutator_runs", "goal": 3},
    {"id": "cor_galaxia", "kind": "cor", "ref": "9",
        "icon": "●", "name": "Cor de slime: Galáxia",
        "detail": "Roxo profundo de nebulosa para os slimes.",
        "metric": "wins", "goal": 3},
    {"id": "logo_dourado", "kind": "cosmetico", "ref": "logo_dourado",
        "icon": "★", "name": "Logo Dourado da Hub",
        "detail": "O KUBROGUE da tela inicial vira ouro lendário.",
        "metric": "total_coins", "goal": 12000},
]

## Mutadores: risco/recompensa. "bonus" e o acrescimo de moedas da run
## (somado ao modificador, fora do teto comum). Dois nascem liberados;
## os outros vem da trilha. O mutador do dia pode ser qualquer um,
## mesmo bloqueado: o desafio diario e a vitrine para experimentar.
const MUTATORS := [
    {"id": "chuva_dourados", "icon": "✦", "name": "Chuva de Dourados",
        "detail": "+2 Dourados fugitivos por onda (da onda 2 em diante).",
        "bonus": 0.15, "base": true},
    {"id": "relogio_apertado", "icon": "⏱", "name": "Relógio Apertado",
        "detail": "Ondas 20% mais curtas, +30% de XP.",
        "bonus": 0.10, "base": true},
    {"id": "slimes_famintos", "icon": "◉", "name": "Slimes Famintos",
        "detail": "Slimes montam 50% mais rápido, drenam o dobro de energia.",
        "bonus": 0.10, "base": false},
    {"id": "escudos_reforcados", "icon": "⬢", "name": "Escudos Reforçados",
        "detail": "Escudo do Blindado pede 5 cliques em vez de 3.",
        "bonus": 0.15, "base": false},
    {"id": "combo_selvagem", "icon": "♨", "name": "Combo Selvagem",
        "detail": "Fever com combo 3, estabilidade máxima -20.",
        "bonus": 0.15, "base": false},
    {"id": "kubos_gigantes", "icon": "■", "name": "Kubos Gigantes",
        "detail": "Kubos 25% maiores e +2 giros para montar.",
        "bonus": 0.20, "base": false},
    {"id": "mao_lenta", "icon": "☾", "name": "Mão Lenta",
        "detail": "Intervalo entre giros +25%.",
        "bonus": 0.25, "base": false},
    {"id": "estabilidade_fragil", "icon": "♥", "name": "Estabilidade Frágil",
        "detail": "Kubo não resolvido custa 40 de estabilidade (era 25).",
        "bonus": 0.20, "base": true},
]

const MAX_MUTATORS := 2
## Cartas do Pacote 3: so entram no pool depois de desbloqueadas.
const GATED_CARDS := ["fome_slime", "combo_eterno", "bolso_fundo"]
## Cores base dos slimes (indices 0-5); 6-9 vem da trilha.
const BASE_SLIME_COLORS := 6


static func empty_stats() -> Dictionary:
    var stats := {}
    for key in STAT_KEYS:
        stats[key] = 0
    return stats


static func sanitize_stats(raw: Variant) -> Dictionary:
    var stats := empty_stats()
    if raw is Dictionary:
        for key in STAT_KEYS:
            var value: Variant = raw.get(key, 0)
            if value is int or value is float:
                stats[key] = clampi(int(value), 0, 100000000)
    return stats


static func unlock_by_id(id: String) -> Dictionary:
    for entry in UNLOCKS:
        if String(entry["id"]) == id:
            return entry
    return {}


static func mutator_by_id(id: String) -> Dictionary:
    for entry in MUTATORS:
        if String(entry["id"]) == id:
            return entry
    return {}


static func requirement_text(entry: Dictionary) -> String:
    return "%s: %d" % [String(METRIC_LABELS.get(
        String(entry["metric"]), String(entry["metric"]))),
        int(entry["goal"])]


static func progress_of(entry: Dictionary, stats: Dictionary) -> int:
    return mini(int(stats.get(String(entry["metric"]), 0)),
        int(entry["goal"]))


static func is_earned(entry: Dictionary, stats: Dictionary) -> bool:
    return int(stats.get(String(entry["metric"]), 0)) >= int(entry["goal"])


## Ids da trilha que as estatisticas ja provam (credito retroativo:
## veterano recebe tudo que o historico dele ja alcancou).
static func earned_ids(stats: Dictionary) -> Array[String]:
    var result: Array[String] = []
    for entry in UNLOCKS:
        if is_earned(entry, stats):
            result.append(String(entry["id"]))
    return result


## Proximo desbloqueio da trilha ainda nao conquistado, com progresso.
static func next_unlock(stats: Dictionary, owned: Array) -> Dictionary:
    for entry in UNLOCKS:
        if owned.has(String(entry["id"])):
            continue
        var next: Dictionary = entry.duplicate(true)
        next["progress"] = progress_of(entry, stats)
        return next
    return {}


static func mutator_unlocked(id: String, owned: Array) -> bool:
    var entry := mutator_by_id(id)
    if entry.is_empty():
        return false
    if bool(entry.get("base", false)):
        return true
    for unlock in UNLOCKS:
        if String(unlock["kind"]) == "mutador" \
                and String(unlock["ref"]) == id:
            return owned.has(String(unlock["id"]))
    return false


static func card_unlocked(id: String, owned: Array) -> bool:
    if not (id in GATED_CARDS):
        return true
    for unlock in UNLOCKS:
        if String(unlock["kind"]) == "carta" \
                and String(unlock["ref"]) == id:
            return owned.has(String(unlock["id"]))
    return false


static func slime_color_unlocked(index: int, owned: Array) -> bool:
    if index < BASE_SLIME_COLORS:
        return true
    for unlock in UNLOCKS:
        if String(unlock["kind"]) == "cor" \
                and int(String(unlock["ref"])) == index:
            return owned.has(String(unlock["id"]))
    return false


static func allowed_slime_colors(owned: Array) -> Array[int]:
    var result: Array[int] = []
    for index in range(BASE_SLIME_COLORS + 4):
        if slime_color_unlocked(index, owned):
            result.append(index)
    return result


## Bonus de moedas somado dos mutadores ativos (0.15 = +15%).
static func reward_bonus(active: Array) -> float:
    var total := 0.0
    for id in active:
        var entry := mutator_by_id(String(id))
        if not entry.is_empty():
            total += float(entry["bonus"])
    return total


static func sanitize_mutators(raw: Variant, owned: Array,
        require_unlocked: bool = true) -> Array[String]:
    var result: Array[String] = []
    if raw is Array:
        for item in raw:
            var id := String(item)
            if result.size() >= MAX_MUTATORS or result.has(id):
                continue
            if mutator_by_id(id).is_empty():
                continue
            if require_unlocked and not mutator_unlocked(id, owned):
                continue
            result.append(id)
    return result


## Mutador do dia: deterministico pela seed diaria (mesma data, mesmo
## mutador em qualquer maquina). Pode ser um ainda bloqueado.
static func daily_mutator_id(daily_seed_value: int) -> String:
    if MUTATORS.is_empty():
        return ""
    var index := absi(daily_seed_value * 31 + 17) % MUTATORS.size()
    return String(MUTATORS[index]["id"])


static func mutator_summary(active: Array) -> String:
    var parts: Array[String] = []
    for id in active:
        var entry := mutator_by_id(String(id))
        if not entry.is_empty():
            parts.append("%s %s" % [String(entry["icon"]),
                String(entry["name"])])
    return "  ·  ".join(parts)
