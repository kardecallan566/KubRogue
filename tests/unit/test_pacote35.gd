extends SceneTree
## Pacote 3.5 (unitario): catalogo de conquistas, Estrelas uma vez
## so, credito retroativo, arvore (pre-requisito, saldo, reset) e
## bonus agregados. Balanceamento: 43 Estrelas ganhaveis, galho 27.
const Rules = preload("res://scripts/pacote3/meta_rules.gd")
const Progress = preload("res://scripts/pacote35/progress_rules.gd")
const Meta = preload("res://scripts/pacote3/meta_service.gd")
const Store = preload("res://scripts/c4/save_store.gd")
var failures := 0


func _initialize() -> void:
    call_deferred("_test")


func check(ok: bool, note: String) -> void:
    if not ok:
        failures += 1
        push_error("PACOTE35 UNIT FAIL: " + note)


func _clear(path: String) -> void:
    for suffix in ["", ".tmp", ".bak"]:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(path + suffix))


func _test() -> void:
    # Catalogos completos e balanceamento documentado.
    check(Progress.ACHIEVEMENTS.size() >= 24,
        "24+ conquistas (%d)" % Progress.ACHIEVEMENTS.size())
    check(Progress.NODES.size() == 16, "arvore 4 galhos x 4 camadas")
    check(Progress.BRANCHES.size() == 4, "4 galhos")
    for entry in Progress.ACHIEVEMENTS:
        check(Progress.TIER_STARS.has(String(entry["tier"]))
            and int(entry["goal"]) > 0
            and not String(entry["name"]).is_empty(),
            "conquista legivel: " + String(entry["id"]))
    var categories := {}
    for entry in Progress.ACHIEVEMENTS:
        categories[String(entry["category"])] = true
    for category in ["Combate", "Combo", "Slimes", "Fases",
            "Desafio", "Mutadores"]:
        check(categories.has(category), "categoria " + category)
    check(Progress.total_stars_earnable() == 43,
        "43 Estrelas ganhaveis (%d)" % Progress.total_stars_earnable())
    check(Progress.branch_cost("mao") == 27, "galho completo = 27")
    check(Progress.tree_total_cost() == 108, "arvore inteira = 108")
    check(float(Progress.total_stars_earnable())
        / float(Progress.branch_cost("mao")) < 1.75,
        "Estrelas fecham ~1 galho e meio, escolha de build")

    # Jogador novo: nada conquistado, nada compravel sem Estrelas.
    var fresh := Rules.empty_stats()
    check(Progress.earned_achievement_ids(fresh).is_empty(),
        "jogador novo sem conquista")
    check(not Progress.node_buyable("mao_1", [], 0),
        "sem Estrelas nao compra")
    check(Progress.node_buyable("mao_1", [], 2),
        "camada 1 compravel com saldo")
    check(not Progress.node_buyable("mao_2", [], 99),
        "camada 2 exige pre-requisito")
    check(Progress.node_buyable("mao_2", ["mao_1"], 4),
        "com pre-requisito e saldo compra")
    check(not Progress.node_buyable("mao_1", ["mao_1"], 99),
        "no comprado nao recompra")

    # Bonus agregados: padrao classico e galhos completos.
    var none := Progress.bonuses_for([])
    check(is_equal_approx(float(none["cooldown_mult"]), 1.0)
        and int(none["offer_size"]) == 3
        and not bool(none["free_start_slime"]),
        "sem nos = jogo classico")
    var mao := Progress.bonuses_for(
        ["mao_1", "mao_2", "mao_3", "mao_4"])
    check(float(mao["cooldown_mult"]) < 0.82
        and int(mao["weak_coins_bonus"]) == 25
        and int(mao["shield_clicks_delta"]) == -1,
        "galho Mao completo")
    var slimes := Progress.bonuses_for(
        ["slimes_1", "slimes_2", "slimes_3", "slimes_4"])
    check(bool(slimes["free_start_slime"])
        and float(slimes["slime_assemble_mult"]) > 1.1
        and float(slimes["slime_drain_mult"]) < 0.8,
        "galho Slimes completo")
    var eco := Progress.bonuses_for(
        ["economia_1", "economia_2", "economia_3", "economia_4"])
    check(int(eco["offer_size"]) == 4
        and int(eco["extra_rerolls"]) == 1
        and float(eco["coin_bonus"]) > 0.04,
        "galho Economia completo")
    var fever := Progress.bonuses_for(
        ["fever_1", "fever_2", "fever_3", "fever_4"])
    check(bool(fever["fever_head_start"])
        and float(fever["fever_duration_bonus"]) == 2.0
        and float(fever["combo_window_bonus"]) == 4.0,
        "galho Fever completo")
    check(not Progress.bonus_summary(["mao_1"]).is_empty(),
        "resumo de bonus legivel")
    check(Progress.bonus_summary([]).is_empty(),
        "sem nos sem resumo")

    # Servico: conquista paga Estrela uma vez so.
    var path := "user://pacote35_meta.json"
    _clear(path)
    var meta = Meta.new()
    meta.configure(Store.new(path))
    check(meta.stars_balance() == 0, "saldo inicial zero")
    meta.record_boss()
    check(meta.has_achievement("chefes_1"), "chefe concede conquista")
    check(meta.stars_balance() == 1, "bronze paga 1 Estrela")
    var drained := meta.drain_fresh_achievements()
    check(drained == ["chefes_1"], "fila de toast com a conquista")
    check(meta.drain_fresh_achievements().is_empty(),
        "fila drenada nao repete")
    meta.record_boss()
    check(meta.stars_balance() == 1,
        "conquista nao paga Estrela duas vezes")
    meta.drain_fresh_achievements()

    # Provisorio no meio da run nao grava estatistica parcial.
    var cubes_before := int(meta.stats["total_cubes"])
    var fresh_ach := meta.note_provisional(
        {"total_cubes": cubes_before + 60, "best_combo": 9})
    check(fresh_ach.has("kubos_50") and fresh_ach.has("combo_8"),
        "provisorio concede na hora")
    check(int(meta.stats["total_cubes"]) == cubes_before,
        "provisorio nao grava estatistica")
    check(meta.stars_balance() == 3, "Estrelas somam (1+1+1)")
    meta.drain_fresh_achievements()

    # Comprar no: saldo, pre-requisito e persistencia.
    check(not meta.buy_node("mao_2"), "sem pre-requisito nao compra")
    check(meta.buy_node("mao_1"), "compra camada 1 por 2 Estrelas")
    check(meta.stars_balance() == 1, "saldo debitado")
    check(not meta.buy_node("mao_2"), "sem saldo nao compra camada 2")
    var reloaded = Meta.new()
    reloaded.configure(Store.new(path))
    check(reloaded.tree_nodes == ["mao_1"]
        and reloaded.has_achievement("chefes_1")
        and reloaded.stars_balance() == 1,
        "arvore e conquistas persistem no save")

    # Reset gratis devolve tudo.
    check(reloaded.reset_tree() == 2, "reset devolve 2 Estrelas")
    check(reloaded.tree_nodes.is_empty()
        and reloaded.stars_balance() == 3,
        "saldo restaurado apos reset")

    # Retroativo: veterano recebe conquistas provadas, idempotente.
    var retro_path := "user://pacote35_retro.json"
    _clear(retro_path)
    var retro = Meta.new()
    retro.configure(Store.new(retro_path))
    retro.apply_retro_credit({
        "runs": 6, "wins": 3, "best_wave": 10, "best_combo": 13,
        "total_cubes": 320, "total_coins": 9000, "fevers": 30,
        "daily_day_list": ["2026-12-27", "2026-12-28", "2026-12-29"]})
    check(retro.has_achievement("kubos_250")
        and retro.has_achievement("combo_12")
        and retro.has_achievement("sequencia_3"),
        "retroativo concede conquistas provadas")
    check(int(retro.stats["bosses"]) == 6,
        "vitorias provam 2 chefes finais cada")
    check(retro.has_achievement("chefes_1"),
        "conquista de chefe no retroativo")
    var stars_once := retro.stars_balance()
    check(stars_once > 0, "retroativo paga Estrelas (%d)" % stars_once)
    retro.apply_retro_credit({"total_cubes": 320})
    check(retro.stars_balance() == stars_once,
        "retroativo idempotente, sem Estrela duplicada")
    retro.drain_fresh_achievements()

    # Fim de run: fase vencida e mutadores vitoriosos.
    retro.record_run({"victory": true, "wave": 10, "cubes": 80,
        "coins": 2000, "combo": 10, "fevers": 4, "mutators": 2,
        "phase": "oficina", "daily_date": "2026-12-30"})
    check(retro.has_achievement("fase_oficina")
        and retro.has_achievement("mutador_vitoria_1")
        and retro.has_achievement("mutador2_vitoria_1"),
        "vitoria registra fase e mutadores")
    check(int(retro.stats["daily_streak_best"]) >= 4,
        "sequencia do desafio atualizada")

    # Save adulterado: no sem pre-requisito sai da arvore.
    var bad_path := "user://pacote35_bad.json"
    _clear(bad_path)
    var store := Store.new(bad_path)
    store.write_json({"version": 1, "stats": {}, "unlocked": [],
        "pending": [], "selected_mutators": [], "daily_days": [],
        "achievements": {"inexistente": "2026-12-30"},
        "tree": ["mao_3", "no_falso"]})
    var bad = Meta.new()
    bad.configure(Store.new(bad_path))
    check(bad.tree_nodes.is_empty() and bad.achievements.is_empty(),
        "save adulterado saneado sem quebrar")

    if failures == 0:
        print("PACOTE35 UNIT OK")
    quit(1 if failures > 0 else 0)
