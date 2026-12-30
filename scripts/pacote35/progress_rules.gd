extends RefCounted
## Pacote 3.5 (30/12/2026): conquistas + arvore de progressao.
## Regras puras, sem IO. Tres sistemas conversando: desbloqueio
## (Pacote 3) = conteudo novo; conquista = reconhecimento + Estrelas;
## arvore = gastar Estrelas em poder permanente do seu jeito.
## Estatisticas vem da meta do Pacote 3 (fonte unica, sem duplicar).

## Medalha por nivel: bronze 1 Estrela, prata 2, ouro 3.
const TIER_STARS := {"bronze": 1, "prata": 2, "ouro": 3}
const TIER_NAMES := {"bronze": "Bronze", "prata": "Prata", "ouro": "Ouro"}
const TIER_COLORS := {
    "bronze": Color("#cd7f32"), "prata": Color("#c0c8d0"),
    "ouro": Color("#ffd75e"),
}

## Conquistas ligadas as estatisticas meta. "metric" e chave de
## stats (ou derivada: phases_won). Total de Estrelas ganhaveis:
## 43 — fecha ~1 galho e meio da arvore (galho completo = 27),
## forcando escolha de build. Resetar a arvore e gratis.
const ACHIEVEMENTS := [
    # Combate
    {"id": "kubos_50", "category": "Combate", "tier": "bronze",
        "name": "Primeiros Kubos", "icon": "■",
        "detail": "Resolva 50 kubos no total.",
        "metric": "total_cubes", "goal": 50},
    {"id": "kubos_250", "category": "Combate", "tier": "prata",
        "name": "Montador Nato", "icon": "■",
        "detail": "Resolva 250 kubos no total.",
        "metric": "total_cubes", "goal": 250},
    {"id": "kubos_1000", "category": "Combate", "tier": "ouro",
        "name": "Lenda dos Kubos", "icon": "■",
        "detail": "Resolva 1.000 kubos no total.",
        "metric": "total_cubes", "goal": 1000},
    {"id": "chefes_1", "category": "Combate", "tier": "bronze",
        "name": "Caçador de Chefes", "icon": "⚔",
        "detail": "Derrote 1 chefe (mini-chefe ou chefe final).",
        "metric": "bosses", "goal": 1},
    {"id": "chefes_10", "category": "Combate", "tier": "prata",
        "name": "Terror dos Titãs", "icon": "⚔",
        "detail": "Derrote 10 chefes no total.",
        "metric": "bosses", "goal": 10},
    {"id": "vitoria_1", "category": "Combate", "tier": "bronze",
        "name": "Primeira Vitória", "icon": "★",
        "detail": "Vença uma partida de 10 ondas.",
        "metric": "wins", "goal": 1},
    {"id": "vitorias_5", "category": "Combate", "tier": "ouro",
        "name": "Campeão do Jardim", "icon": "★",
        "detail": "Vença 5 partidas.",
        "metric": "wins", "goal": 5},
    # Combo
    {"id": "combo_8", "category": "Combo", "tier": "bronze",
        "name": "Em Chamas", "icon": "♨",
        "detail": "Alcance combo x8 numa partida.",
        "metric": "best_combo", "goal": 8},
    {"id": "combo_12", "category": "Combo", "tier": "prata",
        "name": "Inferno Colorido", "icon": "♨",
        "detail": "Alcance combo x12 numa partida.",
        "metric": "best_combo", "goal": 12},
    {"id": "combo_16", "category": "Combo", "tier": "ouro",
        "name": "Sol em Forma de Kubo", "icon": "♨",
        "detail": "Alcance combo x16 numa partida.",
        "metric": "best_combo", "goal": 16},
    {"id": "fevers_10", "category": "Combo", "tier": "bronze",
        "name": "Febre Alta", "icon": "✦",
        "detail": "Ative o Fever 10 vezes no total.",
        "metric": "fevers", "goal": 10},
    {"id": "fevers_50", "category": "Combo", "tier": "prata",
        "name": "Febre Permanente", "icon": "✦",
        "detail": "Ative o Fever 50 vezes no total.",
        "metric": "fevers", "goal": 50},
    # Slimes
    {"id": "coletas_10", "category": "Slimes", "tier": "bronze",
        "name": "Amigo de Gosma", "icon": "◉",
        "detail": "Colete 10 recompensas clicando nos slimes.",
        "metric": "slime_collects", "goal": 10},
    {"id": "coletas_75", "category": "Slimes", "tier": "prata",
        "name": "Sócio dos Slimes", "icon": "◉",
        "detail": "Colete 75 recompensas clicando nos slimes.",
        "metric": "slime_collects", "goal": 75},
    {"id": "equipe_3", "category": "Slimes", "tier": "bronze",
        "name": "Equipe Completa", "icon": "◉",
        "detail": "Tenha 3 slimes ao mesmo tempo numa partida.",
        "metric": "slime_team_best", "goal": 3},
    {"id": "slime_nv3", "category": "Slimes", "tier": "prata",
        "name": "Slime Gigante", "icon": "◉",
        "detail": "Cresça um slime até o nível 3.",
        "metric": "slime_level_best", "goal": 3},
    # Fases
    {"id": "fase_jardim", "category": "Fases", "tier": "bronze",
        "name": "Dono do Jardim", "icon": "❀",
        "detail": "Vença uma partida no Jardim Vivo.",
        "metric": "wins_jardim", "goal": 1},
    {"id": "fase_oficina", "category": "Fases", "tier": "bronze",
        "name": "Mestre da Oficina", "icon": "⚙",
        "detail": "Vença uma partida na Oficina Arcade.",
        "metric": "wins_oficina", "goal": 1},
    {"id": "fase_crepusculo", "category": "Fases", "tier": "bronze",
        "name": "Senhor do Crepúsculo", "icon": "☾",
        "detail": "Vença uma partida no Crepúsculo Mágico.",
        "metric": "wins_crepusculo", "goal": 1},
    {"id": "fases_todas", "category": "Fases", "tier": "ouro",
        "name": "Três Mundos", "icon": "◈",
        "detail": "Vença nas três fases.",
        "metric": "phases_won", "goal": 3},
    # Desafio
    {"id": "desafio_1", "category": "Desafio", "tier": "bronze",
        "name": "Desafiante", "icon": "◈",
        "detail": "Jogue o Desafio do Dia 1 vez.",
        "metric": "daily_days", "goal": 1},
    {"id": "desafio_7", "category": "Desafio", "tier": "prata",
        "name": "Ritual Diário", "icon": "◈",
        "detail": "Jogue o Desafio do Dia em 7 dias diferentes.",
        "metric": "daily_days", "goal": 7},
    {"id": "sequencia_3", "category": "Desafio", "tier": "prata",
        "name": "Três Dias Seguidos", "icon": "◈",
        "detail": "Jogue o Desafio do Dia 3 dias seguidos.",
        "metric": "daily_streak_best", "goal": 3},
    # Mutadores
    {"id": "mutador_vitoria_1", "category": "Mutadores", "tier": "bronze",
        "name": "Risco Calculado", "icon": "◆",
        "detail": "Vença uma partida com mutador ativo.",
        "metric": "mutator_wins", "goal": 1},
    {"id": "mutador2_vitoria_1", "category": "Mutadores", "tier": "ouro",
        "name": "Sem Medo", "icon": "◆",
        "detail": "Vença uma partida com 2 mutadores ativos.",
        "metric": "mutator2_wins", "goal": 1},
]

## Arvore de progressao: 4 galhos x 4 camadas. Custo por camada
## 2/4/7/14 = 27 por galho, 108 no total; Estrelas ganhaveis = 43.
## Cada no exige o anterior do galho. Topo = no grande que muda a run.
const BRANCHES := [
    {"id": "mao", "name": "Mão", "icon": "✋", "color": Color("#ff8a3d"),
        "detail": "Sua mão gira mais rápido e acerta mais forte."},
    {"id": "slimes", "name": "Slimes", "icon": "◉", "color": Color("#58c96b"),
        "detail": "Sua equipe de gosma trabalha mais e custa menos."},
    {"id": "economia", "name": "Economia", "icon": "✦",
        "color": Color("#f6c945"),
        "detail": "Mais moedas, oficina barata e cartas melhores."},
    {"id": "fever", "name": "Fever", "icon": "♨", "color": Color("#ef5b4d"),
        "detail": "Combo dura mais e o Fever paga melhor."},
]

const NODES := [
    {"id": "mao_1", "branch": "mao", "layer": 1, "cost": 2, "icon": "⚡",
        "name": "Dedos Ágeis",
        "detail": "Intervalo entre giros -8%."},
    {"id": "mao_2", "branch": "mao", "layer": 2, "cost": 4, "icon": "◎",
        "name": "Olho no Ponto Fraco",
        "detail": "Ponto fraco paga +10 moedas (25 no total)."},
    {"id": "mao_3", "branch": "mao", "layer": 3, "cost": 7, "icon": "⬢",
        "name": "Quebra-Escudos",
        "detail": "Escudo do Blindado pede 1 clique a menos (mín. 2)."},
    {"id": "mao_4", "branch": "mao", "layer": 4, "cost": 14, "icon": "✋",
        "name": "Mão Lendária",
        "detail": "Intervalo entre giros -12% a mais e ponto fraco +15 moedas."},
    {"id": "slimes_1", "branch": "slimes", "layer": 1, "cost": 2,
        "icon": "◉", "name": "Gosma Acelerada",
        "detail": "Slimes montam kubos 15% mais rápido."},
    {"id": "slimes_2", "branch": "slimes", "layer": 2, "cost": 4,
        "icon": "✦", "name": "Contrato Amigo",
        "detail": "Contratar e crescer slimes custa 15% menos."},
    {"id": "slimes_3", "branch": "slimes", "layer": 3, "cost": 7,
        "icon": "♥", "name": "Energia de Gosma",
        "detail": "Slimes drenam 25% menos energia trabalhando."},
    {"id": "slimes_4", "branch": "slimes", "layer": 4, "cost": 14,
        "icon": "★", "name": "Slime de Estimação",
        "detail": "Comece toda partida já com 1 slime NV1 grátis."},
    {"id": "economia_1", "branch": "economia", "layer": 1, "cost": 2,
        "icon": "✦", "name": "Bolso Furado Não",
        "detail": "+5% de moedas em toda recompensa."},
    {"id": "economia_2", "branch": "economia", "layer": 2, "cost": 4,
        "icon": "⚙", "name": "Cliente da Oficina",
        "detail": "Oficina 10% mais barata (soma com a fase)."},
    {"id": "economia_3", "branch": "economia", "layer": 3, "cost": 7,
        "icon": "↻", "name": "Segunda Chance",
        "detail": "+1 troca de cartas (reroll) por partida."},
    {"id": "economia_4", "branch": "economia", "layer": 4, "cost": 14,
        "icon": "◆", "name": "Mesa Cheia",
        "detail": "Oferta de cartas com 4 opções em vez de 3."},
    {"id": "fever_1", "branch": "fever", "layer": 1, "cost": 2,
        "icon": "♨", "name": "Fever Longo",
        "detail": "Fever dura +2 segundos."},
    {"id": "fever_2", "branch": "fever", "layer": 2, "cost": 4,
        "icon": "⏱", "name": "Combo Paciente",
        "detail": "Janela do combo +4 segundos."},
    {"id": "fever_3", "branch": "fever", "layer": 3, "cost": 7,
        "icon": "✦", "name": "Fever de Ouro",
        "detail": "Bônus de moedas do Fever +10% (30% no total)."},
    {"id": "fever_4", "branch": "fever", "layer": 4, "cost": 14,
        "icon": "★", "name": "Faísca Inicial",
        "detail": "Comece a partida com o Fever já pela metade (combo x2)."},
]


static func achievement_by_id(id: String) -> Dictionary:
    for entry in ACHIEVEMENTS:
        if String(entry["id"]) == id:
            return entry
    return {}


static func node_by_id(id: String) -> Dictionary:
    for entry in NODES:
        if String(entry["id"]) == id:
            return entry
    return {}


static func branch_by_id(id: String) -> Dictionary:
    for entry in BRANCHES:
        if String(entry["id"]) == id:
            return entry
    return {}


static func stars_of(entry: Dictionary) -> int:
    return int(TIER_STARS.get(String(entry.get("tier", "bronze")), 1))


static func total_stars_earnable() -> int:
    var total := 0
    for entry in ACHIEVEMENTS:
        total += stars_of(entry)
    return total


static func tree_total_cost() -> int:
    var total := 0
    for entry in NODES:
        total += int(entry["cost"])
    return total


static func branch_cost(branch_id: String) -> int:
    var total := 0
    for entry in NODES:
        if String(entry["branch"]) == branch_id:
            total += int(entry["cost"])
    return total


## Valor de uma metrica nas estatisticas (inclui derivadas).
static func metric_value(metric: String, stats: Dictionary) -> int:
    if metric == "phases_won":
        var won := 0
        for key in ["wins_jardim", "wins_oficina", "wins_crepusculo"]:
            if int(stats.get(key, 0)) > 0:
                won += 1
        return won
    return int(stats.get(metric, 0))


static func achievement_progress(entry: Dictionary,
        stats: Dictionary) -> int:
    return mini(metric_value(String(entry["metric"]), stats),
        int(entry["goal"]))


static func achievement_earned(entry: Dictionary,
        stats: Dictionary) -> bool:
    return metric_value(String(entry["metric"]), stats) \
        >= int(entry["goal"])


## Ids de conquistas que as estatisticas ja provam (retroativo).
static func earned_achievement_ids(stats: Dictionary) -> Array[String]:
    var result: Array[String] = []
    for entry in ACHIEVEMENTS:
        if achievement_earned(entry, stats):
            result.append(String(entry["id"]))
    return result


static func stars_earned(owned_achievements: Array) -> int:
    var total := 0
    for id in owned_achievements:
        var entry := achievement_by_id(String(id))
        if not entry.is_empty():
            total += stars_of(entry)
    return total


static func stars_spent(owned_nodes: Array) -> int:
    var total := 0
    for id in owned_nodes:
        var entry := node_by_id(String(id))
        if not entry.is_empty():
            total += int(entry["cost"])
    return total


static func stars_balance(owned_achievements: Array,
        owned_nodes: Array) -> int:
    return stars_earned(owned_achievements) - stars_spent(owned_nodes)


## Pre-requisito: no anterior do mesmo galho (camada 1 nao exige nada).
static func node_requirement(id: String) -> String:
    var entry := node_by_id(id)
    if entry.is_empty() or int(entry["layer"]) <= 1:
        return ""
    for other in NODES:
        if String(other["branch"]) == String(entry["branch"]) \
                and int(other["layer"]) == int(entry["layer"]) - 1:
            return String(other["id"])
    return ""


static func node_buyable(id: String, owned_nodes: Array,
        balance: int) -> bool:
    var entry := node_by_id(id)
    if entry.is_empty() or owned_nodes.has(id):
        return false
    var requirement := node_requirement(id)
    if not requirement.is_empty() and not owned_nodes.has(requirement):
        return false
    return balance >= int(entry["cost"])


## Bonus agregados dos nos comprados. Padroes = jogo classico.
static func bonuses_for(owned_nodes: Array) -> Dictionary:
    var bonus := {
        "cooldown_mult": 1.0,
        "weak_coins_bonus": 0,
        "shield_clicks_delta": 0,
        "slime_assemble_mult": 1.0,
        "slime_price_discount": 0.0,
        "slime_drain_mult": 1.0,
        "free_start_slime": false,
        "coin_bonus": 0.0,
        "workshop_discount": 0.0,
        "extra_rerolls": 0,
        "offer_size": 3,
        "fever_duration_bonus": 0.0,
        "combo_window_bonus": 0.0,
        "fever_coin_bonus": 0.0,
        "fever_head_start": false,
    }
    for id in owned_nodes:
        match String(id):
            "mao_1":
                bonus["cooldown_mult"] *= 0.92
            "mao_2":
                bonus["weak_coins_bonus"] += 10
            "mao_3":
                bonus["shield_clicks_delta"] -= 1
            "mao_4":
                bonus["cooldown_mult"] *= 0.88
                bonus["weak_coins_bonus"] += 15
            "slimes_1":
                bonus["slime_assemble_mult"] *= 1.15
            "slimes_2":
                bonus["slime_price_discount"] += 0.15
            "slimes_3":
                bonus["slime_drain_mult"] *= 0.75
            "slimes_4":
                bonus["free_start_slime"] = true
            "economia_1":
                bonus["coin_bonus"] += 0.05
            "economia_2":
                bonus["workshop_discount"] += 0.10
            "economia_3":
                bonus["extra_rerolls"] += 1
            "economia_4":
                bonus["offer_size"] = 4
            "fever_1":
                bonus["fever_duration_bonus"] += 2.0
            "fever_2":
                bonus["combo_window_bonus"] += 4.0
            "fever_3":
                bonus["fever_coin_bonus"] += 0.10
            "fever_4":
                bonus["fever_head_start"] = true
    return bonus


## Resumo legivel dos bonus ativos (hub pre-partida e ⓘ da partida).
static func bonus_summary(owned_nodes: Array) -> Array[String]:
    var lines: Array[String] = []
    if owned_nodes.is_empty():
        return lines
    var bonus := bonuses_for(owned_nodes)
    if float(bonus["cooldown_mult"]) < 1.0:
        lines.append("Giros %d%% mais rápidos" % int(round(
            (1.0 - float(bonus["cooldown_mult"])) * 100.0)))
    if int(bonus["weak_coins_bonus"]) > 0:
        lines.append("Ponto fraco +%d moedas" % int(
            bonus["weak_coins_bonus"]))
    if int(bonus["shield_clicks_delta"]) < 0:
        lines.append("Escudo com %d clique a menos" % absi(int(
            bonus["shield_clicks_delta"])))
    if float(bonus["slime_assemble_mult"]) > 1.0:
        lines.append("Slimes montam %d%% mais rápido" % int(round(
            (float(bonus["slime_assemble_mult"]) - 1.0) * 100.0)))
    if float(bonus["slime_price_discount"]) > 0.0:
        lines.append("Slimes %d%% mais baratos" % int(round(
            float(bonus["slime_price_discount"]) * 100.0)))
    if float(bonus["slime_drain_mult"]) < 1.0:
        lines.append("Slimes drenam %d%% menos energia" % int(round(
            (1.0 - float(bonus["slime_drain_mult"])) * 100.0)))
    if bool(bonus["free_start_slime"]):
        lines.append("1 slime grátis no início da partida")
    if float(bonus["coin_bonus"]) > 0.0:
        lines.append("+%d%% moedas em tudo" % int(round(
            float(bonus["coin_bonus"]) * 100.0)))
    if float(bonus["workshop_discount"]) > 0.0:
        lines.append("Oficina %d%% mais barata" % int(round(
            float(bonus["workshop_discount"]) * 100.0)))
    if int(bonus["extra_rerolls"]) > 0:
        lines.append("+%d troca de cartas" % int(bonus["extra_rerolls"]))
    if int(bonus["offer_size"]) > 3:
        lines.append("Oferta com %d cartas" % int(bonus["offer_size"]))
    if float(bonus["fever_duration_bonus"]) > 0.0:
        lines.append("Fever dura +%d s" % int(
            bonus["fever_duration_bonus"]))
    if float(bonus["combo_window_bonus"]) > 0.0:
        lines.append("Janela do combo +%d s" % int(
            bonus["combo_window_bonus"]))
    if float(bonus["fever_coin_bonus"]) > 0.0:
        lines.append("Bônus do Fever +%d%%" % int(round(
            float(bonus["fever_coin_bonus"]) * 100.0)))
    if bool(bonus["fever_head_start"]):
        lines.append("Fever começa pela metade")
    return lines
