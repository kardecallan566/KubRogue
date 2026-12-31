extends SceneTree
## Pacote 3 na hub e na partida real: proximo desbloqueio, colecao,
## seletor de mutadores, mutador do dia, celebracao, mutadores
## alterando sistemas (dourados, relogio, escudo, fever, slimes,
## gigantes, penalidade, mao lenta) e registro na meta.
const Hub = preload("res://scripts/c13/hub_stage.gd")
const Game = preload("res://scripts/c12/game_stage.gd")
const Store = preload("res://scripts/c4/save_store.gd")
const MetaRules = preload("res://scripts/pacote3/meta_rules.gd")
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func check(ok: bool, reason: String) -> void:
    if not ok:
        failures += 1
        push_error("PACOTE3 STAGE FAIL: " + reason)


func _clean(path: String) -> void:
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(path + suffix))


func _run() -> void:
    var paths := {
        "wallet": "user://pacote3_money.json",
        "journal": "user://pacote3_journal.json",
        "daily": "user://pacote3_daily.json",
        "history": "user://pacote3_history.json",
        "meta": "user://pacote3_meta.json",
    }
    for key in paths:
        _clean(paths[key])
    var progress = get_root().get_node("KubeSession")
    var daily = get_root().get_node("KubeChallenge")
    var journal = get_root().get_node("KubeJournal")
    var history = get_root().get_node("KubeHistory")
    var meta = get_root().get_node("KubeMeta")
    progress.configure(Store.new(paths["wallet"]))
    daily.configure(Store.new(paths["daily"]))
    journal.configure(Store.new(paths["journal"]))
    history.configure(Store.new(paths["history"]))
    meta.configure(Store.new(paths["meta"]))
    daily.select_mode("normal")
    progress.set_setting("reduced_particles", false)
    progress.set_setting("screen_shake", false)
    # Veterano parcial: alguns marcos ja provados.
    meta.apply_retro_credit({
        "runs": 2, "wins": 1, "best_wave": 10, "best_combo": 9,
        "total_cubes": 120, "total_coins": 4000, "fevers": 6})
    for id in meta.pending_celebrations.duplicate():
        meta.dismiss_celebration(String(id))
    check(meta.has_unlock("mut_escudos")
        and meta.has_unlock("carta_fome_slime"),
        "credito retroativo na meta real")

    # --- Hub: proximo desbloqueio, mutador do dia, colecao, seletor.
    var hub: Hub = Hub.new()
    get_root().add_child(hub)
    await process_frame
    await process_frame
    check(hub.find_child("NextUnlockCard", true, false) != null,
        "card do proximo desbloqueio na hub")
    check(not hub.next_unlock_title.text.is_empty(),
        "proximo desbloqueio nomeado: " + hub.next_unlock_title.text)
    check(hub.daily_mutator_label.text.contains("MUTADOR DO DIA"),
        "mutador do dia no card do desafio")
    var daily_id := MetaRules.daily_mutator_id(
        daily.daily_seed(daily.utc_day()))
    check(hub.daily_mutator_label.text.contains(
        String(MetaRules.mutator_by_id(daily_id)["name"])),
        "mutador do dia bate com a seed de hoje")
    hub._show_collection()
    await process_frame
    var gallery := hub.dialog_box.find_child(
        "UnlockGallery", true, false) as GridContainer
    check(gallery != null
        and gallery.get_child_count() == MetaRules.UNLOCKS.size(),
        "colecao mostra a trilha inteira")
    hub._close_modal()
    hub._show_play_modes()
    await process_frame
    check(hub.dialog_box.find_child("MutatorGrid", true, false) != null,
        "seletor de mutadores no modal de jogar")
    check(hub.mutator_buttons.size() == MetaRules.MUTATORS.size(),
        "todos os mutadores no seletor")
    var locked_button: Button = hub.mutator_buttons["kubos_gigantes"]
    check(locked_button.disabled, "mutador bloqueado desabilitado")
    hub._toggle_mutator("chuva_dourados")
    hub._toggle_mutator("escudos_reforcados")
    check(meta.selected_mutators.size() == 2,
        "dois mutadores selecionados")
    hub._toggle_mutator("relogio_apertado")
    check(meta.selected_mutators.size() == 2,
        "terceiro mutador recusado (teto 2)")
    check(hub.mutator_status_label.text.contains("+30%"),
        "status mostra bonus somado")
    hub._close_modal()

    # Celebracao de desbloqueio com festa.
    meta.pending_celebrations.append("cor_turquesa")
    hub._maybe_show_celebration()
    await process_frame
    check(hub.celebration_dim.visible, "celebracao aparece na hub")
    check(hub.celebration_title.text.contains("Turquesa"),
        "celebracao nomeia o desbloqueio")
    check(hub.hub_juice.active_counts()["pieces"] > 0,
        "confete da dopamina na celebracao")
    hub._dismiss_celebration()
    check(not hub.celebration_dim.visible
        and meta.pending_celebrations.is_empty(),
        "celebracao dispensada e persistida")
    hub.queue_free()
    await process_frame

    # --- Partida: mutadores alteram sistemas de verdade.
    daily.select_mode("normal")
    daily.set_mutators(["chuva_dourados", "escudos_reforcados"])
    var game: Game = Game.new()
    get_root().add_child(game)
    await process_frame
    await process_frame
    check(game.active_mutators.size() == 2, "mutadores ativos na run")
    check(game.mutator_panel.visible
        and game.mutator_label.text.contains("Chuva de Dourados"),
        "chip de mutador visivel na HUD")
    var golden_wave2 := 0
    for kind in game.director.waves[1]["types"]:
        if String(kind) == "golden":
            golden_wave2 += 1
    check(golden_wave2 >= 3,
        "chuva de dourados: +2 dourados na onda 2 (%d)" % golden_wave2)
    game.director.wave_index = 2
    game._clear_actors()
    game._spawn_actor({"id": 701, "kind": "armored", "boss": false},
        Vector2(-1.0, 0.0))
    var shield = game.actors[701]["shield"]
    check(shield.clicks_required == 5,
        "escudos reforcados: 5 cliques")
    check(game.actors[701]["shield_pips"].size() == 5,
        "5 pips no escudo reforcado")

    game.active_mutators = ["relogio_apertado", "combo_selvagem"]
    game.restart_run()
    await process_frame
    check(game.director.time_left < 36.0,
        "relogio apertado encurta a onda (%.0fs)"
        % game.director.time_left)
    check(game.fever.start_at == 3, "combo selvagem: fever com 3")
    check(game.director.stability_cap
        == progress.stability_max() - 20,
        "combo selvagem: estabilidade maxima -20")

    game.active_mutators = ["slimes_famintos", "estabilidade_fragil"]
    game.restart_run()
    await process_frame
    check(is_equal_approx(
        game.slime_layer.assemble_speed_multiplier, 1.5),
        "slimes famintos montam 50% mais rapido")
    check(is_equal_approx(game.slime_team.drain_multiplier, 2.0),
        "slimes famintos drenam o dobro")
    check(game.director.missed_penalty == 40,
        "estabilidade fragil: penalidade 40")

    game.active_mutators = ["kubos_gigantes", "mao_lenta"]
    game.restart_run()
    await process_frame
    game._clear_actors()
    game._spawn_actor({"id": 702, "kind": "apprentice", "boss": false},
        Vector2(0.0, 0.0))
    check(float(game.actors[702]["base_scale"]) > 1.65 * 1.2,
        "kubos gigantes: escala +25%")
    game.solve_actor_move(702) # cooldown e definido antes do 1o await
    check(game.action_cooldown > 0.40,
        "mao lenta: cooldown maior (%.2fs)" % game.action_cooldown)

    # Cartas gated fora do pool; desbloqueada entra.
    check(not game.build.allowed_cards.has("bolso_fundo"),
        "carta bloqueada fora do pool da run")
    check(game.build.allowed_cards.has("fome_slime"),
        "carta desbloqueada no pool da run")
    check(game.slime_team.allowed_colors.size() == 8,
        "cores liberadas: 6 base + turquesa + coral")

    # Fim de run registra na meta e pode desbloquear.
    var runs_before := int(meta.stats["runs"])
    game.director.wallet.solved = 30
    game.director.wallet.coins = 1500
    game.best_combo_in_run = 7
    game._record_meta_finish(true)
    check(int(meta.stats["runs"]) == runs_before + 1,
        "run registrada na meta")
    check(int(meta.stats["wins"]) >= 2, "vitoria registrada")
    game._record_meta_finish(true)
    check(int(meta.stats["runs"]) == runs_before + 1,
        "registro de run idempotente")

    var audio = get_root().get_node("KubeAudio")
    check(audio.effects.has("unlock") and audio.effects.has("mutator"),
        "SFX novos de desbloqueio e mutador")

    print("PACOTE3 STAGE OK" if failures == 0
        else "PACOTE3 STAGE FAILURES %d" % failures)
    quit(0 if failures == 0 else 1)
