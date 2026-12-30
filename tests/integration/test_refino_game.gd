extends SceneTree
## Refino visual/sonoro na cena real: arvore em tela cheia pintada,
## modal de jogar sem scroll em 1280x720 e kubo comido contido
## dentro do slime (escala imposta, sem vazar do corpo).
const Hub = preload("res://scripts/c13/hub_stage.gd")
const Game = preload("res://scripts/c12/game_stage.gd")
const Store = preload("res://scripts/c4/save_store.gd")
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error("REFINO STAGE FAIL: " + message)


func _clean(path: String) -> void:
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(path + suffix))


func _run() -> void:
    var paths := {
        "wallet": "user://refino_money.json",
        "journal": "user://refino_journal.json",
        "daily": "user://refino_daily.json",
        "history": "user://refino_history.json",
        "meta": "user://refino_meta_game.json",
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
    meta.tree_nodes.assign(["mao_1", "economia_1"])

    # Hub: modal de jogar inteiro visivel, sem rolar.
    var hub: Hub = Hub.new()
    get_root().add_child(hub)
    await process_frame
    await process_frame
    hub._show_play_modes()
    await process_frame
    await process_frame
    var bar := hub.modal_scroll.get_v_scroll_bar()
    check(bar.max_value <= bar.page + 1.0,
        "modal de jogar sem scroll (conteudo %d, janela %d)"
        % [int(bar.max_value), int(bar.page)])
    check(hub.dialog_box.find_child("ModeCards", true, false) != null
        and hub.dialog_box.find_child("MutatorGrid", true, false) != null,
        "fases, mutadores e modos no mesmo modal")

    # Arvore v2: overlay tela cheia com grafo e painel de detalhe.
    hub._show_tree()
    await process_frame
    await process_frame
    check(hub.tree_overlay != null and hub.tree_overlay.visible,
        "arvore abre em tela cheia")
    check(hub.tree_view.size.x >= 1200.0
        and hub.tree_view.size.y >= 680.0,
        "grafo da arvore cobre a tela: %s" % str(hub.tree_view.size))
    check(hub.find_child("TreeDetailPanel", true, false) != null
        and hub.find_child("TreeStarsPill", true, false) != null,
        "painel escuro e pilula de Estrelas")
    hub._close_modal()
    check(not hub.tree_overlay.visible, "voltar fecha a arvore")
    hub.queue_free()
    await process_frame

    # Slime: kubo grande comido fica contido dentro do corpo.
    progress.credit_cube(99001, 1500)
    var game: Game = Game.new()
    get_root().add_child(game)
    await process_frame
    await process_frame
    game.director.wallet.coins = 1500
    check(game.slime_team.hire(progress, 1500, game.workshop),
        "contrata slime")
    game.slime_layer.refresh_team()
    game.director.wave_index = 3
    game._clear_actors()
    game._spawn_actor({"id": 701, "kind": "elite", "boss": false},
        Vector2(-1.0, 0.0))
    game.director.active[701] = "elite"
    await process_frame
    check(game._slime_eat(0, 701), "slime devora a Elite")
    game.slime_layer._visuals[0]["carried"] = [
        {"id": 701, "channel": 0.0, "ready": false, "age": 1.0}]
    # Mesmo se algo restaurar a escala do campo, o tick impoe a
    # escala contida de novo (regressao do vazamento dos prints).
    (game.actors[701]["root"] as Node3D).scale = Vector3.ONE
    game.slime_layer._place_carried_cubes(game.actors)
    var root := game.actors[701]["root"] as Node3D
    var radius := float(game.slime_layer._visuals[0]["radius"])
    var cube_diameter := float(game.actors[701]["base_scale"]) \
        * root.scale.x
    check(cube_diameter < radius * 1.35,
        "kubo contido na gosma (diametro %.2f, raio %.2f)"
        % [cube_diameter, radius])
    check(root.position.length() < radius,
        "kubo centrado dentro do corpo")
    game.slime_layer._visuals[0]["state"] = "idle"
    game.slime_layer._visuals[0]["gulp"] = 0.0
    game.slime_layer._visuals[0]["celebrate"] = 0.0
    game.slime_layer._animate(0, game.slime_layer._visuals[0],
        0.016, false, true)
    var sprite := game.slime_layer._visuals[0]["sprite"] as Sprite3D
    check(sprite.texture != null
        and sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED,
        "slime personagem sprite de frente, nao disco 3D")
    check(sprite.scale.x > 0.5 and sprite.position.y > 0.5,
        "sprite com tamanho e altura de personagem")

    print("KubRogue Refino stage: %d failures" % failures)
    quit(0 if failures == 0 else 1)
