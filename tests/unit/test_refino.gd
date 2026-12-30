extends SceneTree
## Refino visual/sonoro (unit): curva de pulo dos slimes, geometria
## do grafo da arvore de habilidades, mixagem por SFX
## com ducking e timing escalonado da explosao. So apresentacao.
const SlimeLayer = preload("res://scripts/ajudantes/slime_layer.gd")
const TreeView = preload("res://scripts/pacote35/tree_view.gd")
const Progress = preload("res://scripts/pacote35/progress_rules.gd")
const Juice = preload("res://scripts/dopamina/juice_layer.gd")
var failures := 0


func _initialize() -> void:
    call_deferred("_run")


func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error("REFINO UNIT FAIL: " + message)


func _run() -> void:
    # Pulo: antecipacao agacha, voo estica, aterrissagem achata.
    var crouch := SlimeLayer.hop_curve(0.16)
    var flight := SlimeLayer.hop_curve(0.41)
    var landing := SlimeLayer.hop_curve(0.71)
    check(crouch.x == 0.0 and crouch.y < 0.85,
        "antecipacao agacha antes de pular")
    check(flight.x > 0.9 and flight.y > 1.15,
        "voo estica a gosma")
    check(landing.x == 0.0 and landing.y < 0.8,
        "aterrissagem achata")
    check(SlimeLayer.hop_curve(0.95).y > 0.95,
        "recuperacao elastica volta ao normal")

    # Arvore v2: grafo de habilidades — raiz embaixo, 16 nos
    # dentro da tela e a esquerda do painel, camadas subindo.
    var view := TreeView.new()
    view.size = Vector2(1280, 720)
    get_root().add_child(view)
    await process_frame
    var seen := {}
    for entry in Progress.NODES:
        var at := view.node_position(entry)
        check(at.x > 60.0 and at.x < 900.0 and at.y > 60.0
            and at.y < 660.0, "no no grafo, fora do painel: "
            + String(entry["id"]))
        var key := "%d,%d" % [int(at.x / 40.0), int(at.y / 40.0)]
        check(not seen.has(key), "nos nao se sobrepoem: " + key)
        seen[key] = true
    for branch in Progress.BRANCHES:
        var first := view.node_position(
            {"branch": String(branch["id"]), "layer": 1})
        var top := view.node_position(
            {"branch": String(branch["id"]), "layer": 4})
        check(top.y < first.y, "camada 4 no alto do galho "
            + String(branch["id"]))
        check(first.y < TreeView.ROOT_SPOT.y * 720.0,
            "raiz abaixo da camada 1")
    var mao_top := view.node_position({"branch": "mao", "layer": 4})
    var fever_top := view.node_position({"branch": "fever", "layer": 4})
    check(fever_top.x - mao_top.x > 500.0,
        "galhos se abrem em leque a partir da raiz")
    view.queue_free()

    # Mixagem: tabela cobre os 29 SFX, UI abaixo dos momentos
    # grandes, ducking abaixa e recupera a musica.
    var audio = get_root().get_node("KubeAudio")
    check(audio.SFX_GAIN_DB.size() == 29,
        "ganho definido para os 29 SFX")
    for kind in audio.SFX_KINDS:
        check(audio.SFX_GAIN_DB.has(kind), "ganho de " + kind)
    check(float(audio.SFX_GAIN_DB["tap"])
        < float(audio.SFX_GAIN_DB["unlock"]) - 5.0,
        "tap sussurra, desbloqueio manda")
    check(float(audio.SFX_GAIN_DB["slime_sleep"])
        < float(audio.SFX_GAIN_DB["slime_ready"]),
        "bocejo abaixo do sino de pronto")
    audio.duck_music(-4.0, 0.05)
    check(audio._duck_target < 0.7, "ducking mira -4 dB")
    await create_timer(0.6).timeout
    check(audio.duck_gain() > 0.9, "musica recupera apos o ducking")

    # Explosao: pecas nascem escalonadas (flash antecipa a festa).
    var juice := Juice.new()
    get_root().add_child(juice)
    await process_frame
    juice.set_reduced_override(0)
    juice.explode(Vector2(640, 360), 80, 5)
    var staggered := 0
    for piece in juice.pieces:
        if float(piece["age"]) < 0.0:
            staggered += 1
    check(staggered > 10, "pecas escalonadas no nascimento")
    for i in range(30):
        juice.step(0.016)
    var born := 0
    for piece in juice.pieces:
        if float(piece["age"]) >= 0.0:
            born += 1
    check(born > 20, "festa inteira nasceu apos o escalonamento")
    juice.queue_free()

    print("KubRogue Refino unit: %d failures" % failures)
    quit(0 if failures == 0 else 1)
