extends SceneTree
## Pacote 2: 6 cartas novas (14 no pool), helpers por rank, oferta sem
## rank maximo, sem repetir o mesmo trio em ofertas consecutivas,
## determinismo por seed e reroll intacto.
const Build = preload("res://scripts/c6/run_build.gd")
const SkillIcon = preload("res://scripts/c8/skill_icon.gd")
var failures := 0

const NEW_CARDS := ["chuva_moedas", "mao_dupla", "congelar_tempo",
    "cubo_bomba", "ima_cubos", "espelho_magico"]

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, detail: String) -> void:
    if not ok:
        failures += 1
        push_error("PACOTE2 CARTAS FAIL: " + detail)

func _same_trio(a: Array, b: Array) -> bool:
    if a.size() != 3 or b.size() != 3:
        return false
    for id in a:
        if not b.has(id):
            return false
    return true

func _run() -> void:
    # --- Pool de 17 cartas completas e com icone proprio ---
    check(Build.CARDS.size() == 17, "17 cartas no pool (14 + 3 da trilha)")
    var seen_ids: Array[String] = []
    for card in Build.CARDS:
        var id: String = String(card["id"])
        check(not seen_ids.has(id), "id unico: " + id)
        seen_ids.append(id)
        for field in ["name", "tag", "description", "value"]:
            check(not String(card[field]).is_empty(),
                "carta %s tem %s" % [id, field])
        check(SkillIcon.CATEGORIES.has(id), "icone proprio p/ " + id)
    for id in NEW_CARDS:
        check(seen_ids.has(id), "carta nova presente: " + id)

    var build: Build = Build.new()
    build.reset(4242)

    # --- Helpers por rank (0 = carta ausente, sem efeito) ---
    check(build.rain_coins_per_solve() == 0, "chuva rank 0 = 0 moedas")
    check(build.double_hand_every() == 0, "mao dupla rank 0 desligada")
    check(not build.record_double_hand_turn(), "mao dupla rank 0 nunca dispara")
    check(build.freeze_seconds() == 0.0, "congelar rank 0 = 0s")
    check(build.bomb_turns() == 0, "bomba rank 0 = 0 giros")
    check(build.magnet_strength() == 0.0 and build.magnet_radius() == 0.0,
        "ima rank 0 desligado")
    check(build.mirror_charges_per_wave() == 0, "espelho rank 0 = 0 cargas")

    var expected_rain := [0, 1, 2, 3]
    var expected_every := [0, 6, 5, 4]
    var expected_freeze := [0.0, 2.0, 3.0, 4.0]
    var expected_bomb := [0, 1, 2, 3]
    var expected_strength := [0.0, 0.55, 0.85, 1.15]
    var expected_radius := [0.0, 2.2, 2.6, 3.0]
    for rank_value in range(4):
        build.ranks["chuva_moedas"] = rank_value
        build.ranks["mao_dupla"] = rank_value
        build.ranks["congelar_tempo"] = rank_value
        build.ranks["cubo_bomba"] = rank_value
        build.ranks["ima_cubos"] = rank_value
        build.ranks["espelho_magico"] = rank_value
        check(build.rain_coins_per_solve() == expected_rain[rank_value],
            "chuva rank %d" % rank_value)
        check(build.double_hand_every() == expected_every[rank_value],
            "mao dupla rank %d" % rank_value)
        check(is_equal_approx(build.freeze_seconds(), expected_freeze[rank_value]),
            "congelar rank %d" % rank_value)
        check(build.bomb_turns() == expected_bomb[rank_value],
            "bomba rank %d" % rank_value)
        check(is_equal_approx(build.magnet_strength(), expected_strength[rank_value]),
            "ima forca rank %d" % rank_value)
        check(is_equal_approx(build.magnet_radius(), expected_radius[rank_value]),
            "ima raio rank %d" % rank_value)
        check(build.mirror_charges_per_wave() == rank_value,
            "espelho cargas/onda rank %d" % rank_value)
    check(build.bomb_radius() > 0.0, "bomba tem raio positivo")
    # Ima rank 3 quase cancela a fuga do Dourado (1.7), sem supera-la.
    check(build.magnet_strength() < 1.7, "ima nao supera a fuga do Dourado")

    # --- Mao dupla: dispara exatamente a cada N giros do jogador ---
    build.reset(7)
    build.ranks["mao_dupla"] = 2 # a cada 5
    for turn in range(1, 16):
        check(build.record_double_hand_turn() == (turn % 5 == 0),
            "mao dupla rank 2 giro %d" % turn)
    build.ranks["mao_dupla"] = 3 # a cada 4; escolher a carta zera o ciclo
    build.double_hand_count = 0
    var fired_at := -1
    for turn in range(1, 6):
        if build.record_double_hand_turn():
            fired_at = turn
            break
    check(fired_at == 4, "mao dupla rank 3 dispara no 4o giro seguinte")

    # --- Espelho: carga ao escolher, renova por onda, consome uma vez ---
    build.reset(99)
    for card in Build.CARDS:
        build.ranks[String(card["id"])] = 3
    build.ranks["espelho_magico"] = 0
    build.ranks["chuva_moedas"] = 0
    build.ranks["ima_cubos"] = 0
    build.pending = 1
    var mirror_offer: Array[String] = build.roll_offer()
    check(mirror_offer.size() == 3 and mirror_offer.has("espelho_magico"),
        "oferta forcada inclui o espelho")
    check(build.select_card("espelho_magico"), "escolher espelho")
    check(build.rank("espelho_magico") == 1 and build.mirror_charges == 1,
        "espelho rank 1 ja entra com 1 carga")
    check(build.consume_mirror() and build.mirror_charges == 0,
        "consumir carga do espelho")
    check(not build.consume_mirror(), "sem carga, sem dobro")
    build.refill_mirror_charges()
    check(build.mirror_charges == 1, "carga renova na onda seguinte")
    build.pending = 1
    build.roll_offer()
    check(build.select_card("espelho_magico"), "subir espelho p/ rank 2")
    check(build.mirror_charges == 2, "upgrade soma carga imediata")
    build.mirror_charges = 0
    build.refill_mirror_charges()
    check(build.mirror_charges == 2, "rank 2 renova com 2 cargas/onda")

    # --- Pool sem rank maximo e oferta de 3 distintas ---
    build.reset(1234)
    for card in Build.CARDS:
        build.ranks[String(card["id"])] = 3
    build.ranks["chuva_moedas"] = 2
    build.ranks["cubo_bomba"] = 1
    build.ranks["ima_cubos"] = 0
    build.pending = 1
    var tail_offer: Array[String] = build.roll_offer()
    check(tail_offer.size() == 3, "oferta final tem 3 cartas")
    for id in tail_offer:
        check(build.rank(id) < Build.MAX_RANK, "sem rank maximo na oferta: " + id)
    check(tail_offer.has("chuva_moedas") and tail_offer.has("cubo_bomba")
        and tail_offer.has("ima_cubos"), "oferta = exatamente o pool restante")
    build.ranks["chuva_moedas"] = 3
    build.ranks["cubo_bomba"] = 3
    build.current_offer.clear()
    var last_offer: Array[String] = build.roll_offer()
    check(last_offer == ["ima_cubos"], "pool de 1 carta oferta so ela")

    # --- 10 escolhas por run e determinismo por seed ---
    var first: Build = Build.new()
    var second: Build = Build.new()
    first.reset(2026)
    second.reset(2026)
    first.register_xp(999)
    second.register_xp(999)
    check(first.pending == 10, "10 limiares = 10 escolhas na run")
    var deterministic := true
    var distinct := true
    var previous_trio: Array = []
    var repeated_trio := false
    while first.pending > 0:
        var offer_a: Array[String] = first.roll_offer()
        var offer_b: Array[String] = second.roll_offer()
        if offer_a != offer_b:
            deterministic = false
        if offer_a.size() == 3 and (offer_a[0] == offer_a[1]
                or offer_a[1] == offer_a[2] or offer_a[0] == offer_a[2]):
            distinct = false
        if _same_trio(offer_a, previous_trio):
            repeated_trio = true
        previous_trio = offer_a.duplicate()
        first.select_card(offer_a[0])
        second.select_card(offer_b[0])
    check(deterministic, "mesma seed = mesmas ofertas e escolhas")
    check(distinct, "toda oferta tem 3 cartas distintas")
    check(not repeated_trio, "nunca repete o mesmo trio em sequencia")
    check(first.offers_taken == 10 and first.ranks == second.ranks,
        "10 escolhas aplicadas igual nas duas builds")

    # Anti-repeticao em varias seeds, enquanto houver alternativa no pool.
    var anti_repeat_ok := true
    for seed_value in range(1, 41):
        var seeded: Build = Build.new()
        seeded.reset(seed_value * 977)
        seeded.register_xp(999)
        var prev: Array = []
        while seeded.pending > 0:
            var pool_size := 0
            for card in Build.CARDS:
                if seeded.rank(String(card["id"])) < Build.MAX_RANK:
                    pool_size += 1
            var offer: Array[String] = seeded.roll_offer()
            if pool_size > 3 and _same_trio(offer, prev):
                anti_repeat_ok = false
            prev = offer.duplicate()
            seeded.select_card(offer[offer.size() - 1])
    check(anti_repeat_ok, "anti-repeticao vale em 40 seeds x 10 ofertas")

    # --- Reroll continua: troca o trio, 1x por run, deterministico ---
    var reroll_a: Build = Build.new()
    var reroll_b: Build = Build.new()
    reroll_a.reset(555)
    reroll_b.reset(555)
    reroll_a.register_xp(5)
    reroll_b.register_xp(5)
    var before: Array[String] = reroll_a.roll_offer()
    reroll_b.roll_offer()
    check(reroll_a.reroll_offer() and reroll_b.reroll_offer(), "reroll funciona")
    check(reroll_a.current_offer == reroll_b.current_offer,
        "reroll deterministico na mesma seed")
    check(not _same_trio(reroll_a.current_offer, before),
        "reroll troca o trio")
    for id in reroll_a.current_offer:
        check(not before.has(id), "reroll traz cartas novas: " + id)
    check(reroll_a.rerolls_remaining == 0 and not reroll_a.reroll_offer(),
        "so 1 reroll por run")
    check(reroll_a.select_card(reroll_a.current_offer[0]),
        "escolha apos reroll funciona")

    # --- Reset limpa estado das cartas novas ---
    reroll_a.reset(555)
    check(reroll_a.mirror_charges == 0 and reroll_a.double_hand_count == 0
        and reroll_a.last_offer.is_empty() and reroll_a.rerolls_remaining == 1,
        "reset limpa espelho/mao dupla/anti-repeticao/reroll")

    print("KubRogue Pacote2 cartas unit tests: %d failures" % failures)
    quit(0 if failures == 0 else 1)
