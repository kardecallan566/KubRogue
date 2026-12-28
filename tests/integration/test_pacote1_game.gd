extends SceneTree
## Pacote 1 na cena atual C12: HUD 10 ondas, fugitivo, escudo, ponto
## fraco, divisao, eventos e vitoria de 10 ondas com saves isolados.
const Game = preload("res://scripts/c12/game_stage.gd")
const Store = preload("res://scripts/c4/save_store.gd")
const Rules = preload("res://scripts/c7/special_director.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, reason: String) -> void:
    if not ok:
        failures += 1
        push_error("PACOTE1 STAGE FAIL: " + reason)

func _clean(path: String) -> void:
    for s in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(path + s))

func _find_kind(game: Game, kind: String) -> int:
    for id in game.actors:
        if String(game.actors[id]["kind"]) == kind:
            return int(id)
    return -1

func _spawn_until(game: Game, kind: String) -> int:
    for attempt in range(6):
        var found := _find_kind(game, kind)
        if found >= 0:
            return found
        game.director.tick(2.2)
        game._spawn_one_if_possible()
    return _find_kind(game, kind)

func _run() -> void:
    var paths := {
        "wallet": "user://pacote1_money.json",
        "journal": "user://pacote1_journal.json",
        "daily": "user://pacote1_daily.json",
        "history": "user://pacote1_history.json",
    }
    for key in paths:
        _clean(paths[key])
    var progress = get_root().get_node("KubeSession")
    var daily = get_root().get_node("KubeChallenge")
    var journal = get_root().get_node("KubeJournal")
    var history = get_root().get_node("KubeHistory")
    progress.configure(Store.new(paths["wallet"]))
    daily.configure(Store.new(paths["daily"]))
    journal.configure(Store.new(paths["journal"]))
    history.configure(Store.new(paths["history"]))
    daily.select_mode("normal")

    var game: Game = Game.new()
    get_root().add_child(game)
    await process_frame
    check(game.save_ready and game.director.waves.size() == 10,
        "partida atual tem 10 ondas")
    check(game.wave_label.text.contains("ONDA 1/10"), "HUD mostra ONDA 1/10")
    check(game.banner_panel != null and game.eclipse_dim != null
        and game.fever_border != null, "banner, eclipse e borda de Fever existem")
    check(game.event_scheduler != null
        and game.event_scheduler.event_for(4).is_empty()
        and game.event_scheduler.event_for(9).is_empty(),
        "eventos sorteados sem chefe")

    # Fugitivo (onda 2): primeiro clique trava, depois gira.
    game.director.wave_index = 1
    game.director.next_spawn_index = 0
    game.director.active.clear()
    game._clear_actors()
    var gold_id := _spawn_until(game, "golden")
    check(gold_id >= 0, "dourado surge na onda 2")
    if gold_id >= 0:
        var gold_cube = game.actors[gold_id]["cube"]
        var moves_before: int = gold_cube.moves_remaining()
        await game.solve_actor_move(gold_id)
        check(float(game.actors[gold_id]["locked_until"]) > game.animation_clock,
            "clique trava o fugitivo")
        check(gold_cube.moves_remaining() == moves_before,
            "clique de travar nao gira o cubo")
        await game.solve_actor_move(gold_id)
        check(gold_cube.moves_remaining() == moves_before - 1,
            "travado, o giro vale")
        game.actors[gold_id]["locked_until"] = 0.0
        check(game._needs_click_action(gold_id),
            "janela vencida: volta a fugir e pede novo clique")

    # Escudo (onda 3): 3 cliques quebram, o quarto gira.
    game.director.wave_index = 2
    game.director.next_spawn_index = 0
    game.director.active.clear()
    game._clear_actors()
    var armored_id := _spawn_until(game, "armored")
    check(armored_id >= 0, "blindado surge na onda 3")
    if armored_id >= 0:
        var armored_cube = game.actors[armored_id]["cube"]
        var moves_before: int = armored_cube.moves_remaining()
        await game.solve_actor_move(armored_id)
        await game.solve_actor_move(armored_id)
        check(armored_cube.moves_remaining() == moves_before,
            "giros nao valem com escudo de pe")
        await game.solve_actor_move(armored_id)
        check(game.actors[armored_id]["shield"].broken,
            "terceiro clique quebra o escudo")
        await game.solve_actor_move(armored_id)
        check(armored_cube.moves_remaining() == moves_before - 1,
            "escudo quebrado libera os giros")

    # Ponto fraco (onda 4): marca um cubo e paga +15 ao clicar.
    game.director.wave_index = 3
    game.weak_timer = 99.0
    game._tick_mechanics(0.1, null)
    check(game.weak_target_id >= 0 and game.weak_marker != null,
        "ponto fraco marca um cubo em campo")
    var balance_before: int = progress.balance()
    game._collect_weak_point()
    check(progress.balance() == balance_before + 15,
        "ponto fraco paga +15 moedas uma vez")
    check(game.weak_target_id == -1, "ponto fraco some ao coletar")

    # Eventos: eclipse escurece, gigante surge no centro, chuva paga.
    game.event_scheduler.plan = {3: "eclipse"}
    game._start_wave_effects()
    check(game.current_event == "eclipse" and game.eclipse_dim.visible,
        "eclipse escurece o campo")
    game.event_scheduler.plan = {3: "gigante"}
    game._start_wave_effects()
    game._tick_mechanics(3.0, null)
    var giant_id := -1
    for id in game.actors:
        if bool(game.actors[id].get("giant", false)):
            giant_id = int(id)
    check(giant_id >= 0, "cubo gigante surge no centro")
    game.current_event = "chuva_moedas"
    game._spawn_rain_coin()
    check(game.rain_coins.size() == 1, "moeda da chuva em campo")
    game._clear_rain_coins()
    game.current_event = "ventania"
    game.gust_clock = 0.0
    game.gust_direction = 1.0
    var any_id: int = int(game.actors.keys()[0])
    var x_before: float = game.actors[any_id]["root"].position.x
    game._tick_mechanics(0.5, null)
    check(game.actors[any_id]["root"].position.x > x_before,
        "ventania empurra os cubos")

    # Divisao (Ato 2): resolver o Mestre gera 2 cubinhos e a onda nao fecha.
    game.current_event = ""
    game.eclipse_dim.visible = false
    game.director.wave_index = 5
    game.director.phase = Rules.Phase.RUNNING
    game.director.time_left = 60.0
    game.director.wave_start_duration = 60.0
    game.director.active.clear()
    game._clear_actors()
    var ticket: Dictionary = game.director.add_dynamic_actor("master4")
    game._spawn_actor(ticket, Vector2(0, 0))
    var master_id := int(ticket["id"])
    var guard := 0
    while game.actors.has(master_id) and guard < 16:
        await game.solve_actor_move(master_id)
        if game.build.pending > 0:
            game.build.discard_pending()
            game.offers_open = false
            game.card_overlay.visible = false
            game.card_center.visible = false
        guard += 1
    var children := 0
    for id in game.actors:
        if bool(game.actors[id].get("child", false)):
            children += 1
    check(children == 2, "mestre resolvido racha em 2 cubinhos")
    check(game.director.active.size() >= 2 and not game.director.ready_to_finish(),
        "onda so fecha depois dos filhos")

    # Vitoria de 10 ondas com os dois chefes resolvidos.
    game._clear_actors()
    game.director.active.clear()
    game.director.wave_index = 9
    game.director.phase = Rules.Phase.RUNNING
    game.director.time_left = 0.0
    game.director.next_spawn_index = game.director.waves[9]["types"].size()
    game.director.bosses_pending.clear()
    game.director.bosses_resolved = 2
    game.director.stability = 72
    game.best_combo_in_run = 7
    game._finish_wave()
    check(game.director.phase == Rules.Phase.VICTORY, "vitoria na onda 10")
    check(game.summary_title.text.contains("10 ONDAS"),
        "resumo anuncia vitoria de 10 ondas")
    check(history.latest()["wave"] == 10, "historico guarda onda 10")

    game.queue_free()
    await process_frame
    for key in paths:
        _clean(paths[key])
    print("KubRogue Pacote1 game integration: %d failures" % failures)
    quit(0 if failures == 0 else 1)
