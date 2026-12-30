extends SceneTree
## Pacote 3 (unitario): trilha de desbloqueios, credito retroativo,
## proximo desbloqueio, mutadores (catalogo, bonus, selecao, mutador
## do dia deterministico), cartas/cores gated e persistencia da meta.
const Rules = preload("res://scripts/pacote3/meta_rules.gd")
const Meta = preload("res://scripts/pacote3/meta_service.gd")
const Store = preload("res://scripts/c4/save_store.gd")
const Challenge = preload("res://scripts/c6/challenge_service.gd")
const Build = preload("res://scripts/c6/run_build.gd")
var failures := 0


func _initialize() -> void:
    call_deferred("_test")


func check(ok: bool, note: String) -> void:
    if not ok:
        failures += 1
        push_error("PACOTE3 UNIT FAIL: " + note)


func _clear(path: String) -> void:
    for suffix in ["", ".tmp", ".bak"]:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(path + suffix))


func _test() -> void:
    # Catalogos completos e coerentes.
    check(Rules.UNLOCKS.size() >= 12, "trilha com 12+ desbloqueios")
    check(Rules.MUTATORS.size() >= 6, "6+ mutadores")
    for entry in Rules.UNLOCKS:
        check(not String(entry["name"]).is_empty()
            and int(entry["goal"]) > 0
            and Rules.METRIC_LABELS.has(String(entry["metric"])),
            "desbloqueio legivel: " + String(entry["id"]))
    for entry in Rules.MUTATORS:
        check(float(entry["bonus"]) > 0.0
            and not String(entry["detail"]).is_empty(),
            "mutador risco/recompensa: " + String(entry["id"]))

    # Curva rapida: primeiro desbloqueio na 1a partida concluida.
    var fresh := Rules.empty_stats()
    check(Rules.earned_ids(fresh).is_empty(),
        "jogador novo comeca sem desbloqueio da trilha")
    check(Rules.mutator_unlocked("chuva_dourados", [])
        and Rules.mutator_unlocked("relogio_apertado", []),
        "dois mutadores nascem liberados")
    check(not Rules.mutator_unlocked("slimes_famintos", []),
        "mutador da trilha comeca bloqueado")
    fresh["runs"] = 1
    check(Rules.earned_ids(fresh) == ["mut_slimes_famintos"],
        "1a partida concluida desbloqueia Slimes Famintos")

    # Proximo desbloqueio correto, com progresso.
    var next := Rules.next_unlock(fresh, ["mut_slimes_famintos"])
    check(String(next.get("id", "")) == "carta_fome_slime",
        "proximo e a carta Fome de Slime")
    check(int(next.get("progress", -1)) == 0, "progresso inicial 0")
    fresh["best_wave"] = 3
    next = Rules.next_unlock(fresh, ["mut_slimes_famintos"])
    check(int(next.get("progress", -1)) == 3, "progresso parcial 3/5")
    var veteran := Rules.empty_stats()
    for key in veteran:
        veteran[key] = 100000
    check(Rules.next_unlock(veteran,
        Rules.earned_ids(veteran)).is_empty(),
        "trilha completa nao tem proximo")

    # Cartas e cores gated pela trilha; conteudo atual nunca trava.
    check(Rules.card_unlocked("pulso_agil", []),
        "carta classica nunca bloqueada")
    check(not Rules.card_unlocked("fome_slime", []),
        "carta nova bloqueada sem marco")
    check(Rules.card_unlocked("fome_slime", ["carta_fome_slime"]),
        "carta nova liberada com marco")
    check(Rules.slime_color_unlocked(5, []), "cor base liberada")
    check(not Rules.slime_color_unlocked(6, []), "turquesa bloqueada")
    check(Rules.slime_color_unlocked(6, ["cor_turquesa"]),
        "turquesa liberada com marco")
    check(Rules.allowed_slime_colors([]).size() == 6,
        "6 cores base sem desbloqueio")
    check(Rules.allowed_slime_colors(["cor_turquesa", "cor_coral",
        "cor_dourado", "cor_galaxia"]).size() == 10,
        "10 cores com a trilha de cores completa")

    # Bonus e selecao de mutadores (teto 2, sem repetir, so liberados).
    check(is_equal_approx(Rules.reward_bonus(
        ["chuva_dourados", "relogio_apertado"]), 0.25),
        "bonus soma +25%")
    check(Rules.sanitize_mutators(
        ["chuva_dourados", "relogio_apertado", "mao_lenta"],
        []).size() == 2, "selecao limitada a 2")
    check(Rules.sanitize_mutators(
        ["slimes_famintos"], []).is_empty(),
        "mutador bloqueado nao entra na selecao")
    check(Rules.sanitize_mutators(["slimes_famintos"],
        ["mut_slimes_famintos"]).size() == 1,
        "mutador desbloqueado entra")
    check(Rules.sanitize_mutators(["inexistente"], []).is_empty(),
        "mutador desconhecido descartado")

    # Mutador do dia deterministico pela seed diaria.
    var challenge = Challenge.new()
    var seed_a := challenge.daily_seed("2026-12-30")
    var seed_b := challenge.daily_seed("2026-12-31")
    check(Rules.daily_mutator_id(seed_a)
        == Rules.daily_mutator_id(seed_a),
        "mesma data, mesmo mutador do dia")
    var seen_daily := {}
    for day in range(1, 29):
        var date := "2027-01-%02d" % day
        seen_daily[Rules.daily_mutator_id(
            challenge.daily_seed(date))] = true
    check(seen_daily.size() >= 4,
        "mutador do dia varia ao longo do mes (%d distintos)"
        % seen_daily.size())
    check(not Rules.mutator_by_id(
        Rules.daily_mutator_id(seed_b)).is_empty(),
        "mutador do dia existe no catalogo")

    # Pool de cartas respeita o gate.
    var build = Build.new()
    build.reset(42)
    build.allowed_cards = []
    for card in build.CARDS:
        if Rules.card_unlocked(String(card["id"]), []):
            build.allowed_cards.append(String(card["id"]))
    build.pending = 30
    var offered_gated := false
    for round_index in range(10):
        build.current_offer.clear()
        for id in build.roll_offer():
            if id in Rules.GATED_CARDS:
                offered_gated = true
        build.pending = 30
    check(not offered_gated, "carta bloqueada nunca e oferecida")
    check(build.CARDS.size() == 17, "pool total 14 + 3 da trilha")

    # Servico: marcos concedem, persistem e celebram uma vez.
    var path := "user://pacote3_meta_unit.json"
    _clear(path)
    var meta = Meta.new()
    meta.configure(Store.new(path))
    check(meta.unlocked.is_empty(), "meta nova sem desbloqueios")
    var fresh_unlocks := meta.record_run({
        "victory": false, "wave": 5, "cubes": 40, "coins": 900,
        "combo": 6, "fevers": 2, "mutators": 1,
        "daily_date": "2026-12-30"})
    check(fresh_unlocks.has("mut_slimes_famintos")
        and fresh_unlocks.has("carta_fome_slime"),
        "marcos da partida concedem desbloqueio")
    check(meta.pending_celebrations.size() == fresh_unlocks.size(),
        "desbloqueio novo entra na fila de celebracao")
    check(int(meta.stats["daily_days"]) == 1, "dia de desafio contado")
    meta.dismiss_celebration(String(fresh_unlocks[0]))
    check(meta.pending_celebrations.size() == fresh_unlocks.size() - 1,
        "celebracao vista sai da fila")
    check(meta.toggle_mutator("slimes_famintos"),
        "seleciona mutador desbloqueado")
    check(not meta.toggle_mutator("kubos_gigantes"),
        "nao seleciona mutador bloqueado")
    var meta2 = Meta.new()
    meta2.configure(Store.new(path))
    check(meta2.unlocked.size() == meta.unlocked.size()
        and int(meta2.stats["total_cubes"]) == 40
        and meta2.selected_mutators.has("slimes_famintos"),
        "meta persiste no disco (stats, desbloqueios, selecao)")

    # Credito retroativo: veterano nao recomeca do zero.
    var retro_path := "user://pacote3_meta_retro.json"
    _clear(retro_path)
    var retro = Meta.new()
    retro.configure(Store.new(retro_path))
    var granted := retro.apply_retro_credit({
        "runs": 6, "wins": 2, "best_wave": 10, "best_combo": 9,
        "total_cubes": 260, "total_coins": 6500, "fevers": 7,
        "daily_day_list": ["2026-12-27", "2026-12-28", "2026-12-29"]})
    check(granted.size() >= 8,
        "credito retroativo concede a trilha provada (%d)" % granted.size())
    check(retro.has_unlock("carta_fome_slime")
        and retro.has_unlock("cor_dourado")
        and retro.has_unlock("mut_gigantes"),
        "veterano recebe carta, cor e mutador retroativos")
    check(not retro.has_unlock("logo_dourado"),
        "marco nao provado continua bloqueado")
    var granted_again := retro.apply_retro_credit({
        "runs": 6, "wins": 2, "best_wave": 10})
    check(granted_again.is_empty(), "credito retroativo idempotente")
    check(int(retro.stats["total_cubes"]) == 260,
        "credito retroativo nunca rebaixa estatistica")

    # Save incompativel e preservado, nunca sobrescrito.
    var bad_path := "user://pacote3_meta_bad.json"
    _clear(bad_path)
    var bad_store = Store.new(bad_path)
    bad_store.write_json({"version": 99, "stats": {"runs": 50}})
    var bad = Meta.new()
    bad.configure(Store.new(bad_path))
    check(not bad.writable, "meta incompativel nao e sobrescrita")
    check(int(Store.new(bad_path).read_json().get("version", 0)) == 99,
        "arquivo incompativel preservado")

    print("PACOTE3 UNIT OK" if failures == 0
        else "PACOTE3 UNIT FAILURES %d" % failures)
    quit(0 if failures == 0 else 1)
