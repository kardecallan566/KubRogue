extends SceneTree
## Pacote Ajudantes/Slimes na partida real C12: contratar na oficina,
## devorar kubo (some do campo, monta dentro), clique do jogador
## estoura a recompensa, capacidade por nivel, Blindado com escudo e
## chefe nunca comidos, cor alteravel, energia dorme/acorda.
const Game = preload("res://scripts/c12/game_stage.gd")
const Store = preload("res://scripts/c4/save_store.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, reason: String) -> void:
    if not ok:
        failures += 1
        push_error("AJUDANTES STAGE FAIL: " + reason)

func _clean(path: String) -> void:
    for s in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(path + s))

func _run() -> void:
    var paths := {
        "wallet": "user://ajudantes_money.json",
        "journal": "user://ajudantes_journal.json",
        "daily": "user://ajudantes_daily.json",
        "history": "user://ajudantes_history.json",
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
    progress.set_setting("reduced_particles", false)
    progress.set_setting("screen_shake", false)

    var game: Game = Game.new()
    get_root().add_child(game)
    await process_frame
    check(game.slime_team != null and game.slime_layer != null,
        "equipe de slimes existe na partida")
    check(game.slime_team.count() == 0, "run comeca sem slimes")
    check(game.workshop_team_rows.size() == 3, "oficina com 3 vagas de slime")

    # Contrata e upa pelo bolso da run.
    check(progress.credit_cube(9001, 1200), "credita moedas da run")
    game.director.wallet.coins = 1200
    check(game.slime_team.hire(progress, 1200, game.workshop),
        "contrata slime")
    check(game.slime_team.upgrade(0, progress, 1200, game.workshop),
        "cresce para NV2 (capacidade 2)")
    game.slime_layer.refresh_team()
    await process_frame
    var slime_root: Node3D = game.slime_layer._visuals[0]["root"]
    check(slime_root.visible, "slime visivel em campo")
    var sprite: Sprite3D = game.slime_layer._visuals[0]["sprite"]
    check(sprite.texture != null
        and sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED,
        "slime sprite ilustrado billboard de frente")

    # Cor alteravel na oficina e persistida.
    var color_before: int = game.slime_team.color_index(0)
    game.workshop_open = true
    game._cycle_slime_color(0)
    check(game.slime_team.color_index(0) != color_before, "cor trocou")
    check(int(progress.data["settings"]["slime_colors"][0])
        == game.slime_team.color_index(0), "cor salva no settings")
    game.workshop_open = false

    # Devorar: kubo sai do campo e monta dentro.
    game.director.wave_index = 3
    game._clear_actors()
    game._spawn_actor({"id": 501, "kind": "apprentice", "boss": false},
        Vector2(-1.0, 0.0))
    game._spawn_actor({"id": 502, "kind": "armored", "boss": false},
        Vector2(2.0, 0.5))
    game.director.active[501] = "apprentice"
    game.director.active[502] = "armored"
    await process_frame
    check(not game._slime_eat(0, 502),
        "Blindado com escudo nao e comido")
    check(game._slime_eat(0, 501), "slime devora o Aprendiz")
    check(bool(game.actors[501]["eaten"]), "kubo marcado dentro do slime")
    check((game.actors[501]["root"] as Node3D).get_parent() == slime_root,
        "kubo real dentro do corpo do slime")
    check(game._find_target(Vector3(-1, 0, 0)) != 501,
        "kubo comido nao e alvo do jogador")
    # Simula a montagem dentro ate ficar pronto.
    game.slime_layer._visuals[0]["carried"].append(
        {"id": 501, "channel": 0.0, "ready": false})
    var guard := 0
    while not game.actors[501]["cube"].is_solved() and guard < 12:
        await game._slime_assemble_turn(501)
        guard += 1
    check(game.actors[501]["cube"].is_solved(), "kubo montou dentro")
    game.slime_layer.tick(0.05, game.actors, 3, false, true,
        game.animation_clock)
    check(game.slime_layer.ready_ids(0) == [501], "slime pronto brilhando")
    var balance_before: int = progress.balance()
    await game._slime_collect(0)
    check(not game.actors.has(501), "coleta remove o kubo")
    check(progress.balance() > balance_before,
        "clique do jogador estourou a recompensa")

    # Capacidade NV2: dois kubos dentro ao mesmo tempo.
    game._spawn_actor({"id": 503, "kind": "apprentice", "boss": false},
        Vector2(-2.0, 0.5))
    game._spawn_actor({"id": 504, "kind": "reinforced", "boss": false},
        Vector2(0.5, -1.0))
    await process_frame
    check(game._slime_eat(0, 503) and game._slime_eat(0, 504),
        "NV2 devora dois kubos")
    game.slime_layer._visuals[0]["carried"] = [
        {"id": 503, "channel": 0.0, "ready": false},
        {"id": 504, "channel": 0.0, "ready": false}]
    check(game.slime_layer.carried_ids(0).size() == 2,
        "dois kubos montando dentro")

    # Chefe nunca e comido; torcida na borda.
    game._clear_actors()
    game.slime_layer._visuals[0]["carried"] = []
    game.director.wave_index = 9
    game._spawn_actor({"id": 601, "kind": "master5", "boss": true},
        Vector2(0.0, 0.0))
    game._spawn_actor({"id": 602, "kind": "elite", "boss": true},
        Vector2(3.0, 0.5))
    await process_frame
    check(not game._slime_eat(0, 601), "Tita chefe nao e comido")
    check(not game._slime_eat(0, 602), "Elite chefe nao e comida")
    game.slime_layer.tick(0.1, game.actors, 9, false, true,
        game.animation_clock)
    check(game.slime_layer.state_of(0) == "cheer",
        "slime torcendo na onda do chefe")

    # Energia: drena ate dormir, dormir recarrega.
    game.director.wave_index = 3
    game._clear_actors()
    game._spawn_actor({"id": 701, "kind": "apprentice", "boss": false},
        Vector2(4.4, 2.2))
    await process_frame
    game.slime_team.set_energy(0, 2.0)
    var steps := 0
    while not game.slime_team.is_sleeping(0) and steps < 900:
        game.slime_layer.tick(0.1, game.actors, 3, false, true,
            game.animation_clock)
        steps += 1
    check(game.slime_team.is_sleeping(0), "slime cansou e dormiu")
    steps = 0
    while game.slime_team.is_sleeping(0) and steps < 200:
        game.slime_layer.tick(0.5, game.actors, 3, false, true,
            game.animation_clock)
        steps += 1
    check(not game.slime_team.is_sleeping(0),
        "dormir recarregou e ele acordou")

    # Sons dos slimes sintetizados.
    var audio = get_root().get_node("KubeAudio")
    for kind in ["slime_gulp", "slime_ready", "slime_hire", "slime_sleep"]:
        check(audio.effects.has(kind), "SFX existe: " + kind)
        if audio.effects.has(kind):
            check(audio.effects[kind].data.size() > 2000, "PCM " + kind)
    check(audio.effects.size() == 29, "29 SFX no total (pacote35 +3)")

    game.queue_free()
    await process_frame
    for key in paths:
        _clean(paths[key])
    print("KubRogue ajudantes stage: %d failures" % failures)
    quit(0 if failures == 0 else 1)
