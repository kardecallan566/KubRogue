extends SceneTree
## Pacote Dopamina (unit): regras da festa, camada de juice com
## tetos, texto flutuante, contador animado, pop pentatonico e
## configuracoes reduzindo a festa. Sem save/economia envolvidos.
const Rules = preload("res://scripts/dopamina/dopamine_rules.gd")
const Juice = preload("res://scripts/dopamina/juice_layer.gd")
const Store = preload("res://scripts/c4/save_store.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error("DOPAMINA UNIT FAIL: " + message)

func _run() -> void:
    # Faixas de festa pelo valor real dos cubos.
    check(Rules.tier_for_value(10) == 0, "aprendiz tier 0")
    check(Rules.tier_for_value(18) == 1, "reforcado tier 1")
    check(Rules.tier_for_value(32) == 2, "dourado tier 2")
    check(Rules.tier_for_value(110) == 3, "tita tier 3")
    var small: Dictionary = Rules.explosion_counts(10, 1, false)
    var big: Dictionary = Rules.explosion_counts(110, 8, false)
    check(int(big["pieces"]) > int(small["pieces"]) * 2,
        "explosao escala com valor e combo")
    check(int(big["coins"]) > int(small["coins"]), "mais moedas voando no cubo caro")
    # Particulas reduzidas corta a festa >= metade.
    var reduced: Dictionary = Rules.explosion_counts(110, 8, true)
    check(int(reduced["pieces"]) * 2 <= int(big["pieces"]),
        "reduzido corta pecas pela metade ou mais")
    check(int(reduced["sparks"]) * 2 <= int(big["sparks"]),
        "reduzido corta faiscas pela metade ou mais")
    check(int(reduced["coins"]) * 2 <= int(big["coins"]),
        "reduzido corta moedas pela metade ou mais")
    check(int(reduced["pieces"]) >= 8, "reduzido mantem minimo legivel")

    # Texto flutuante gigante escala com valor/combo, com teto.
    check(Rules.floating_text_size(10, 1) >= 46, "+10 ja nasce grande")
    check(Rules.floating_text_size(110, 8) > Rules.floating_text_size(10, 1) + 30,
        "+110 grita bem mais que +10")
    check(Rules.floating_text_size(9999, 99) <= 96, "texto tem teto")

    # Contador animado: sobe sem passar do alvo e encaixa no saldo.
    var shown := 100.0
    var steps := 0
    while shown != 180.0 and steps < 240:
        var next := Rules.counter_step(shown, 180.0, 1.0 / 60.0)
        check(next >= shown and next <= 180.0, "contador nunca passa do saldo")
        shown = next
        steps += 1
    check(shown == 180.0, "contador encaixa no saldo salvo")
    check(steps >= 10 and steps <= 90, "contador leva ~0.2-1.5 s (%d frames)" % steps)
    check(Rules.counter_step(50.0, 50.0, 0.016) == 50.0, "contador parado no alvo")

    # Pop pentatonico: sobe com o combo, semitons da escala maior.
    var last_midi := 0
    for combo in range(1, 16):
        var midi := Rules.pop_midi(combo)
        check(midi > last_midi, "pop sobe com combo %d" % combo)
        check((midi - Rules.POP_BASE_MIDI) % 12 in Rules.PENTATONIC,
            "pop %d dentro da pentatonica" % combo)
        last_midi = midi
    check(Rules.pop_frequency(6) > Rules.pop_frequency(1) * 1.9,
        "combo 6 soa uma oitava acima do combo 1")
    check(Rules.coin_midi(4) > Rules.coin_midi(0), "tilintar sobe com o indice")

    # Hit-stop: micro sem tremor, maior com tremor, sempre curto.
    check(Rules.hit_stop_seconds(110, false) <= 0.045,
        "sem tremor o hit-stop e so micro")
    check(Rules.hit_stop_seconds(110, true) > Rules.hit_stop_seconds(110, false),
        "com tremor o hit-stop cresce")
    check(Rules.hit_stop_seconds(110, true) <= 0.09, "hit-stop nunca passa de 90 ms")
    check(Rules.hit_stop_seconds(10, true) < Rules.hit_stop_seconds(110, true),
        "hit-stop escala com o valor")

    # Chama do combo e urgencia dos ultimos 10 s.
    check(Rules.flame_level(1, false) == 0, "combo 1 sem chama")
    check(Rules.flame_level(3, false) == 1, "combo 3 faisca")
    check(Rules.flame_level(4, true) == 2, "fever pega fogo")
    check(Rules.flame_level(9, true) == 3, "fever combo 9 inferno")
    check(Rules.urgency(30.0) == 0.0 and Rules.urgency(10.0) == 0.0,
        "sem urgencia fora dos 10 s")
    check(Rules.urgency(5.0) > 0.45 and Rules.urgency(0.0) == 1.0,
        "urgencia aperta ate o zero")

    # Camada de juice: explosao real, tetos e pool de textos.
    var progress = get_root().get_node("KubeSession")
    progress.configure(Store.new("user://dopamina_test_options.json"))
    progress.set_setting("reduced_particles", false)
    var juice: Juice = Juice.new()
    get_root().add_child(juice)
    await process_frame
    check(juice.mouse_filter == Control.MOUSE_FILTER_IGNORE,
        "festa nunca captura clique")
    var counts: Dictionary = juice.explode(Vector2(640, 380), 80, 6)
    check(int(counts["pieces"]) >= 60, "explosao do elite cospe pecas")
    var label := juice.floating_text(Vector2(640, 380), "+80", 80)
    check(label.visible and label.text == "+80", "texto flutuante +80 visivel")
    check(label.get_theme_font_size("font_size") == 80, "texto no tamanho gigante")
    var coins_spawned := juice.fly_coins(Vector2(640, 380), Vector2(560, 36), 11)
    check(coins_spawned == 11, "moedas em arco lancadas")
    # Estresse: 40 explosoes seguidas nao passam dos tetos.
    for n in range(40):
        juice.explode(Vector2(200 + n * 20, 300), 110, 12)
        juice.floating_text(Vector2(640, 300), "+110", 90)
        juice.fly_coins(Vector2(640, 380), Vector2(560, 36), 12)
    var active: Dictionary = juice.active_counts()
    check(int(active["pieces"]) <= Rules.MAX_PIECES, "teto de pecas respeitado")
    check(int(active["sparks"]) <= Rules.MAX_SPARKS, "teto de faiscas respeitado")
    check(int(active["coins"]) <= Rules.MAX_COINS, "teto de moedas respeitado")
    check(int(active["texts"]) <= Rules.MAX_TEXTS, "teto de textos respeitado")
    var peaks: Dictionary = juice.peak_counts()
    print("DOPAMINA picos pecas=", peaks["pieces"], " faiscas=", peaks["sparks"],
        " moedas=", peaks["coins"])
    # Performance da simulacao no teto: 600 passos de festa cheia.
    var start := Time.get_ticks_usec()
    for n in range(600):
        if n % 20 == 0:
            juice.explode(Vector2(640, 380), 110, 12)
        juice.step(1.0 / 60.0)
    var elapsed_ms := float(Time.get_ticks_usec() - start) / 1000.0
    print("DOPAMINA sim 600 passos festa cheia: ", snappedf(elapsed_ms, 0.1),
        " ms total, ", snappedf(elapsed_ms / 600.0, 0.001), " ms/passo")
    check(elapsed_ms / 600.0 < 4.0, "passo da festa bem abaixo do frame de 16 ms")
    check(juice.active_counts()["pieces"] <= Rules.MAX_PIECES,
        "sem vazamento apos 600 passos")
    # Moedas chegam e emitem o sinal (pilula pulsa/tilinta).
    juice.clear_all()
    var arrived := [0]
    juice.coin_arrived.connect(func(_i: int, _t: int) -> void: arrived[0] += 1)
    juice.fly_coins(Vector2(640, 380), Vector2(560, 36), 5)
    for n in range(90):
        juice.step(1.0 / 60.0)
    check(arrived[0] == 5, "todas as moedas chegam na pilula")
    # Reduzido na camada: mesma explosao, festa cortada.
    juice.clear_all()
    progress.set_setting("reduced_particles", true)
    var reduced_counts: Dictionary = juice.explode(Vector2(640, 380), 110, 8)
    progress.set_setting("reduced_particles", false)
    juice.clear_all()
    var full_counts: Dictionary = juice.explode(Vector2(640, 380), 110, 8)
    check(int(reduced_counts["pieces"]) * 2 <= int(full_counts["pieces"]),
        "configuracao reduzida corta a explosao na camada")
    juice.queue_free()

    # Audio: pop/explosao/moeda sintetizados, cache e volume mandando.
    var sound = get_root().get_node("KubeAudio")
    check(sound.effects.size() == 29, "29 SFX (20 classicos + 4 slimes + 2 pacote3 + 3 pacote35)")
    var pop1: AudioStreamWAV = sound.pop_stream(1, 10)
    var pop6: AudioStreamWAV = sound.pop_stream(6, 32)
    check(pop1 != null and pop1.data.size() > 4000, "pop sintetizado")
    check(pop1.data != pop6.data, "pop muda de tom com o combo")
    check(sound.pop_stream(1, 10) == pop1, "pop reusado do cache")
    var boom_small: AudioStreamWAV = sound.explosion_stream(10)
    var boom_big: AudioStreamWAV = sound.explosion_stream(110)
    check(boom_big.data.size() > boom_small.data.size(),
        "explosao do tita dura mais que a do aprendiz")
    check(sound.coin_stream(0).data != sound.coin_stream(3).data,
        "tilintar muda com o indice")
    progress.set_setting("effects_volume", 0.0)
    sound.play_pop(3, 32)
    sound.play_explosion(110)
    sound.play_coin_tink(2)
    progress.set_setting("effects_volume", 0.85)
    sound.muted_for_test = true
    sound.play_pop(3, 32)
    sound.muted_for_test = false

    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(
            "user://dopamina_test_options.json" + suffix))
    print("KubRogue Dopamina unit: %d failures" % failures)
    quit(0 if failures == 0 else 1)
