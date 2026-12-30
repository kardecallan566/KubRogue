extends SceneTree
## Pacote 3.5 na hub e na partida real: pilula de Estrelas, tela da
## arvore desenhada, compra de no com pulso, conquistas na colecao,
## bonus da arvore alterando sistemas, toast sem travar a partida e
## conquistas novas no resumo da run.
const Hub = preload("res://scripts/c13/hub_stage.gd")
const Game = preload("res://scripts/c12/game_stage.gd")
const Store = preload("res://scripts/c4/save_store.gd")
const Progress = preload("res://scripts/pacote35/progress_rules.gd")
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func check(ok: bool, reason: String) -> void:
    if not ok:
        failures += 1
        push_error("PACOTE35 STAGE FAIL: " + reason)


func _clean(path: String) -> void:
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(path + suffix))


func _run() -> void:
    var paths := {
        "wallet": "user://pacote35_money.json",
        "journal": "user://pacote35_journal.json",
        "daily": "user://pacote35_daily.json",
        "history": "user://pacote35_history.json",
        "meta": "user://pacote35_meta_game.json",
    }
    for key in paths:
        _clean(paths[key])
    var progress = get_root().get_node("KubeSession")
    var daily = get_root().get_node("KubeChallenge")
    var journal = get_root().get_node("KubeJournal")
    var history = get_root().get_node("KubeHistory")
    var meta = get_root().get_node("KubeMeta")
    var audio = get_root().get_node("KubeAudio")
    progress.configure(Store.new(paths["wallet"]))
    daily.configure(Store.new(paths["daily"]))
    journal.configure(Store.new(paths["journal"]))
    history.configure(Store.new(paths["history"]))
    meta.configure(Store.new(paths["meta"]))
    daily.select_mode("normal")
    daily.set_mutators([])
    progress.set_setting("reduced_particles", false)
    progress.set_setting("screen_shake", false)
    # Veterano com Estrelas para gastar na arvore.
    meta.apply_retro_credit({
        "runs": 8, "wins": 4, "best_wave": 10, "best_combo": 13,
        "total_cubes": 400, "total_coins": 10000, "fevers": 30,
        "daily_day_list": ["2026-12-27", "2026-12-28", "2026-12-29"]})
    for id in meta.pending_celebrations.duplicate():
        meta.dismiss_celebration(String(id))
    meta.drain_fresh_achievements()
    var stars_start: int = meta.stars_balance()
    check(stars_start >= 12,
        "retroativo rende Estrelas (%d)" % stars_start)
    check(audio.effects.has("achievement")
        and audio.effects.has("star")
        and audio.effects.has("tree_buy"),
        "3 SFX novos sintetizados")

    # --- Hub: Estrelas, colecao com conquistas, tela da arvore.
    var hub: Hub = Hub.new()
    get_root().add_child(hub)
    await process_frame
    await process_frame
    check(hub.find_child("StarsPill", true, false) != null
        and hub.stars_label.text.contains(str(stars_start)),
        "pilula de Estrelas na hub: " + hub.stars_label.text)
    check(hub.find_child("TreeButton", true, false) != null
        and hub.find_child("AchievementsButton", true, false) != null,
        "botoes arvore/conquistas na hub")
    hub._show_collection(true)
    await process_frame
    await process_frame
    var ach_gallery := hub.dialog_box.find_child(
        "AchievementGallery", true, false) as GridContainer
    check(ach_gallery != null
        and ach_gallery.get_child_count()
            == Progress.ACHIEVEMENTS.size(),
        "colecao mostra todas as conquistas")
    check(hub.dialog_box.find_child("Achievement_kubos_250",
        true, false) != null, "conquista conquistada na galeria")
    hub._close_modal()
    hub._show_tree()
    await process_frame
    await process_frame
    check(hub.tree_view != null and hub.tree_view.visible,
        "tela da arvore desenhada abre")
    check(hub.tree_stars_label.text.contains(str(stars_start)),
        "saldo de Estrelas na tela da arvore")
    hub._on_tree_node_selected("mao_2")
    check(hub.tree_buy_button.disabled,
        "no sem pre-requisito nao compravel na tela")
    hub._on_tree_node_selected("mao_1")
    check(not hub.tree_buy_button.disabled,
        "camada 1 compravel na tela")
    hub._buy_tree_node()
    await process_frame
    check(meta.tree_nodes.has("mao_1")
        and meta.stars_balance() == stars_start - 2,
        "compra pela tela debita Estrelas")
    check(hub.tree_buy_button.disabled
        and hub.tree_buy_button.text.contains("COMPRADO"),
        "botao vira comprado apos compra")
    hub._close_modal()
    hub.queue_free()
    await process_frame

    # Nos dos sistemas testados (compra ja provada acima e no
    # unitario; aqui o foco e o bonus alterando a partida real).
    meta.tree_nodes.assign(["mao_1", "mao_2", "mao_3", "slimes_1",
        "slimes_2", "slimes_3", "slimes_4", "economia_1",
        "economia_2", "economia_3", "economia_4", "fever_1",
        "fever_2", "fever_3", "fever_4"])
    meta._persist()
    check(meta.tree_nodes.has("slimes_4")
        and meta.tree_nodes.has("economia_4")
        and meta.tree_nodes.has("fever_4"),
        "topos de galho ativos para o teste")

    # --- Partida: bonus da arvore nos sistemas reais.
    var game: Game = Game.new()
    get_root().add_child(game)
    await process_frame
    await process_frame
    check(game.slime_team.count() == 1,
        "Slime de Estimacao comeca a run junto")
    check(game.fever.streak == 2,
        "Faisca Inicial: fever pela metade (combo x2)")
    check(game.build.offer_size == 4, "Mesa Cheia: oferta de 4 cartas")
    check(is_equal_approx(game.fever.duration_bonus, 2.0),
        "Fever Longo: +2 s de duracao")
    check(game.slime_layer.assemble_speed_multiplier > 1.1,
        "Gosma Acelerada monta mais rapido")
    check(game._weak_coins() == 25,
        "Olho no Ponto Fraco: 25 moedas")
    game._clear_actors()
    game.director.wave_index = 2
    game._spawn_actor({"id": 801, "kind": "armored", "boss": false},
        Vector2(-1.0, 0.0))
    check(game.actors[801]["shield"].clicks_required == 2,
        "Quebra-Escudos: escudo com 2 cliques")
    game._clear_actors()
    game._spawn_actor({"id": 802, "kind": "apprentice", "boss": false},
        Vector2(0.0, 0.0))
    game.solve_actor_move(802) # cooldown definido antes do 1o await
    check(game.action_cooldown < 0.34,
        "Dedos Ageis: cooldown menor (%.2fs)" % game.action_cooldown)
    await process_frame
    await process_frame

    # Toast de conquista nao trava a partida.
    check(game.achievement_toast != null, "toast existe na partida")
    check(game.achievement_toast.mouse_filter
        == Control.MOUSE_FILTER_IGNORE,
        "toast ignora o mouse")
    meta.stats["slime_collects"] = 9
    meta.record_slime_collect()
    game._drain_achievement_toasts()
    await process_frame
    check(game.achievement_toast.visible,
        "toast de conquista aparece")
    check(game.achievement_toast_detail.text.contains("Amigo de Gosma"),
        "toast nomeia a conquista: "
            + game.achievement_toast_detail.text)
    check(game.new_achievements_run.has("coletas_10"),
        "conquista registrada para o resumo")
    check(not game.paused, "toast nao pausa a partida")

    # Resumo da run lista conquistas novas com Estrelas.
    game.director.wallet.solved = 40
    game.director.wallet.coins = 1800
    game.best_combo_in_run = 11
    game.director.wave_index = 9
    game.director.time_left = 0.0
    game.director.bosses_resolved = 2
    game.director.stability = 90
    game._clear_actors()
    game.action_locked = false
    game.pending_credits.clear()
    game._finish_wave()
    await process_frame
    check(game.summary_body.text.contains("CONQUISTAS"),
        "resumo lista conquistas: " + game.summary_body.text)
    check(game.summary_body.text.contains("Estrelas"),
        "resumo mostra Estrelas ganhas")
    game.queue_free()
    await process_frame

    if failures == 0:
        print("PACOTE35 STAGE OK")
    quit(1 if failures > 0 else 0)
