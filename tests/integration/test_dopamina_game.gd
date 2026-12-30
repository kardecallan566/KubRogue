extends SceneTree
## Pacote Dopamina na partida real C12: resolver explode com texto
## gigante e moedas voando, contador anima ate o saldo, chefe entra
## com nome gigante, carta voa para o HUD, Fever acende a camada e
## particulas reduzidas corta a festa. Economia/saves intactos:
## o saldo continua vindo de um unico credit_cube por cubo.
const Game = preload("res://scripts/c12/game_stage.gd")
const Store = preload("res://scripts/c4/save_store.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, reason: String) -> void:
    if not ok:
        failures += 1
        push_error("DOPAMINA STAGE FAIL: " + reason)

func _clean(path: String) -> void:
    for s in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(path + s))

func _run() -> void:
    var paths := {
        "wallet": "user://dopamina_money.json",
        "journal": "user://dopamina_journal.json",
        "daily": "user://dopamina_daily.json",
        "history": "user://dopamina_history.json",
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
    check(game.juice != null, "camada de festa existe na partida")
    check(game.juice.mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "festa nao captura clique")
    check(not game.actors.is_empty(), "partida com cubo em campo")

    # Cubos premium: adesivos glossy (shader) e sombra de contato.
    var first_id: int = game.actors.keys()[0]
    var cube = game.actors[first_id]["cube"]
    check(cube.sticker_nodes[0].material_override is ShaderMaterial,
        "adesivo com shader glossy")
    var root: Node3D = game.actors[first_id]["root"]
    check(root.get_node_or_null("ContactShadow") != null,
        "sombra de contato suave existe")
    check(game.actors[first_id].has("base_scale")
        and game.actors[first_id].has("hover"),
        "vida do cubo registrada (respira/hover/squash)")

    # Resolver de verdade: explosao, texto gigante, moedas, contador.
    var balance_before: int = progress.balance()
    var explosions_before: int = game.juice.total_explosions
    var guard := 0
    while game.actors.has(first_id) and guard < 12:
        await game.solve_actor_move(first_id)
        guard += 1
    check(not game.actors.has(first_id), "cubo resolvido sai de campo")
    check(progress.balance() > balance_before, "moedas salvas uma vez")
    check(game.juice.total_explosions == explosions_before + 1,
        "resolver disparou a explosao")
    check(game.juice.active_counts()["pieces"] > 0
        or game.juice.peak_counts()["pieces"] > 0,
        "pecas coloridas voaram")
    var saw_giant_text := false
    for entry in game.juice.texts:
        var label: Label = entry["label"]
        if label.text.begins_with("+") and label.get_theme_font_size("font_size") >= 46:
            saw_giant_text = true
    check(saw_giant_text, "texto +N gigante na tela")
    # Contador animado persegue o saldo e encaixa nele.
    var shown_before := game.displayed_coins
    check(shown_before <= float(progress.balance()),
        "contador nunca mostra mais que o saldo salvo")
    for n in range(180):
        await process_frame
        if game.displayed_coins == float(progress.balance()):
            break
    check(game.displayed_coins == float(progress.balance()),
        "contador encaixa no saldo salvo")
    check(game.bank_label.text.contains(str(progress.balance())),
        "pilula mostra o saldo final")

    # Fever acende a camada (bordas) e o medidor pega fogo.
    game.fever.streak = 8
    game.fever.last_solve_at = game.fever.clock
    game.fever.fever_remaining = 7.0
    await process_frame
    await process_frame
    check(game.juice.fever_on, "fever acende as bordas na camada de festa")
    check(game.juice.flame_level >= 2, "medidor de combo pegando fogo")
    game.fever.fever_remaining = 0.0
    game.fever.streak = 0

    # Chefe entra com nome gigante.
    var ticket: Dictionary = game.director.add_dynamic_actor("master5")
    ticket["boss"] = true
    game._spawn_actor(ticket, Vector2(0, 0))
    check(game.juice.boss_label.visible
        and game.juice.boss_label.text.contains("TITÃ"),
        "nome gigante do chefe na tela")
    var titan_id := int(ticket["id"])
    check(game.actors[titan_id]["accent"] != null,
        "tita com presenca especial (halo/aura/rotulo)")
    game._remove_actor(titan_id)
    game.director.active.erase(titan_id)

    # Carta escolhida voa para o HUD.
    game.build.pending = 1
    game._show_cards()
    check(game.offers_open, "oferta de carta aberta")
    if game.offers_open and not game.build.current_offer.is_empty():
        game._choose_card(0)
        check(game.juice.active_counts()["cards"] >= 1,
            "carta escolhida voando para o HUD")
        for n in range(80):
            game.juice.step(1.0 / 60.0)
        check(game.juice.active_counts()["cards"] == 0,
            "carta pousa no HUD e some")

    # Particulas reduzidas corta a festa da resolucao.
    progress.set_setting("reduced_particles", true)
    game.juice.clear_all()
    var reduced_counts: Dictionary = game.juice.explode(Vector2(640, 380), 110, 8)
    progress.set_setting("reduced_particles", false)
    game.juice.clear_all()
    var full_counts: Dictionary = game.juice.explode(Vector2(640, 380), 110, 8)
    check(int(reduced_counts["pieces"]) * 2 <= int(full_counts["pieces"]),
        "reduzido corta a festa na partida")

    # Vitoria: chuva de confete por cima do resumo.
    game._clear_actors()
    game.director.active.clear()
    game.director.wave_index = 9
    game.director.bosses_resolved = 2
    game.director.next_spawn_index = 999
    game.director.bosses_pending.clear()
    game.director.stability = 82
    game._finish_wave()
    check(game.summary_title.text.contains("VITÓRIA"), "resumo de vitoria")
    check(game.juice.active_counts()["pieces"] > 40,
        "chuva de confete na vitoria")
    game.queue_free()
    print("KubRogue Dopamina game integration: %d failures" % failures)
    quit(0 if failures == 0 else 1)
