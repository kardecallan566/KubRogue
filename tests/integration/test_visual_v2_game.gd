extends SceneTree
## Visual v2 na cena real: arvore de habilidades em grafo abre na
## hub com painel de detalhe, e o slime em campo e sprite ilustrado
## billboard que troca de cor e dorme de olhos fechados.
const Hub = preload("res://scripts/c13/hub_stage.gd")
const Game = preload("res://scripts/c12/game_stage.gd")
const Store = preload("res://scripts/c4/save_store.gd")
const SlimeLayer = preload("res://scripts/ajudantes/slime_layer.gd")
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error("VISUAL V2 STAGE FAIL: " + message)


func _clean(path: String) -> void:
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(
            ProjectSettings.globalize_path(path + suffix))


func _run() -> void:
    var paths := {
        "wallet": "user://visual_v2_money.json",
        "journal": "user://visual_v2_journal.json",
        "daily": "user://visual_v2_daily.json",
        "history": "user://visual_v2_history.json",
        "meta": "user://visual_v2_meta_game.json",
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
    meta.tree_nodes.assign(["mao_1", "slimes_1", "economia_1"])

    # Hub: grafo da arvore abre em tela cheia com detalhe lateral.
    var hub: Hub = Hub.new()
    get_root().add_child(hub)
    await process_frame
    await process_frame
    hub._show_tree()
    await process_frame
    await process_frame
    check(hub.tree_overlay != null and hub.tree_overlay.visible,
        "arvore de habilidades abre")
    check(hub.tree_view.size.x >= 1200.0
        and hub.tree_view.size.y >= 680.0,
        "grafo cobre a tela: %s" % str(hub.tree_view.size))
    check(hub.find_child("TreeDetailPanel", true, false) != null,
        "painel de detalhe lateral presente")
    hub.tree_view.trigger_pulse("mao_1")
    await process_frame
    hub._close_modal()
    hub.queue_free()
    await process_frame

    # Partida: slime sprite de frente, cor troca a textura e
    # dormindo usa a arte de olhos fechados.
    progress.credit_cube(99002, 1500)
    var game: Game = Game.new()
    get_root().add_child(game)
    await process_frame
    await process_frame
    game.director.wallet.coins = 1500
    check(game.slime_team.hire(progress, 1500, game.workshop),
        "contrata slime")
    game.slime_layer.refresh_team()
    await process_frame
    var visual: Dictionary = game.slime_layer._visuals[0]
    var sprite := visual["sprite"] as Sprite3D
    check(sprite.texture == SlimeLayer.slime_texture(
        game.slime_team.color_index(0), false),
        "sprite acordado na cor escolhida")
    check(sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED,
        "billboard sempre de frente para a camera")
    var before := sprite.texture
    game.workshop_open = true
    game._cycle_slime_color(0)
    game.workshop_open = false
    game.slime_layer.refresh_team()
    check(sprite.texture != before, "trocar a cor troca o sprite")
    game.slime_team.slimes[0]["sleeping"] = true
    game.slime_layer._animate(0, visual, 0.016, false, true)
    check(sprite.texture == SlimeLayer.slime_texture(
        game.slime_team.color_index(0), true),
        "dormindo usa sprite de olhos fechados")
    check((visual["zzz"] as Label3D).visible, "Zzz visivel dormindo")
    game.queue_free()
    await process_frame

    print("KubRogue Visual v2 stage: %d failures" % failures)
    quit(0 if failures == 0 else 1)
