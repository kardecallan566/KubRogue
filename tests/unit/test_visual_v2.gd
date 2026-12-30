extends SceneTree
## Visual v2 (unit): sprites ilustrados dos slimes nas 10 cores
## (acordado/dormindo, bytes crus) e geometria do grafo da arvore
## de habilidades. So apresentacao; regras intactas.
const SlimeLayer = preload("res://scripts/ajudantes/slime_layer.gd")
const SlimeRules = preload("res://scripts/ajudantes/slime_rules.gd")
const TreeView = preload("res://scripts/pacote35/tree_view.gd")
const Progress = preload("res://scripts/pacote35/progress_rules.gd")
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error("VISUAL V2 UNIT FAIL: " + message)


func _run() -> void:
    # 10 cores x acordado/dormindo carregam dos bytes crus, com
    # transparencia de verdade (personagem recortado, nao retangulo).
    for color_index in range(SlimeRules.COLORS.size()):
        for sleeping in [false, true]:
            var texture := SlimeLayer.slime_texture(
                color_index, sleeping)
            check(texture != null, "sprite cor %d dormindo=%s" % [
                color_index, str(sleeping)])
            if texture != null:
                var image := texture.get_image()
                check(image.get_width() == 384,
                    "sprite 384px cor %d" % color_index)
                check(image.get_pixel(2, 2).a < 0.1,
                    "canto transparente cor %d" % color_index)
                check(image.get_pixel(192, image.get_height() / 2).a
                    > 0.9, "corpo opaco cor %d" % color_index)
    check(SlimeLayer.slime_texture(0, false)
        != SlimeLayer.slime_texture(1, false),
        "cores geram texturas distintas")
    check(SlimeLayer.slime_texture(10, false)
        == SlimeLayer.slime_texture(0, false),
        "indice de cor da volta sem quebrar")

    # Grafo: raiz embaixo no centro, camadas sobem, galhos abrem
    # em leque e nenhum no invade o painel de detalhe da direita.
    var view := TreeView.new()
    view.size = Vector2(1280, 720)
    get_root().add_child(view)
    await process_frame
    var root_y := TreeView.ROOT_SPOT.y * 720.0
    var tops: Array[float] = []
    for branch in Progress.BRANCHES:
        var branch_id := String(branch["id"])
        var previous_y := root_y
        for layer in range(1, 5):
            var at := view.node_position(
                {"branch": branch_id, "layer": layer})
            check(at.y < previous_y,
                "camada %d acima da anterior (%s)" % [layer, branch_id])
            check(at.x < 880.0, "no fora do painel: %s_%d" % [
                branch_id, layer])
            previous_y = at.y
        tops.append(view.node_position(
            {"branch": branch_id, "layer": 4}).x)
    check(tops[0] < tops[1] and tops[1] < tops[2]
        and tops[2] < tops[3], "ordem dos galhos no leque")
    view.queue_free()

    print("KubRogue Visual v2 unit: %d failures" % failures)
    quit(0 if failures == 0 else 1)
