extends SceneTree
## Pacote 2 (audio): temas por fase, crossfade, camada de intensidade,
## normalizacao de loudness e SFX das mecanicas/cartas.
const Store = preload("res://scripts/c4/save_store.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error("PACOTE2 AUDIO FAIL: " + message)

func _run() -> void:
    var sound = get_root().get_node("KubeAudio")
    var progress = get_root().get_node("KubeSession")
    var store_path := "user://pacote2_test_audio_options.json"
    progress.configure(Store.new(store_path))
    progress.set_setting("music_volume", 0.8)
    progress.set_setting("effects_volume", 0.85)
    print("PACOTE2 boot_synth_ms=", sound.boot_synth_ms)

    # Temas existem, com BPM/compassos proprios; hub e o tema do jardim.
    var expected := {
        "hub": [132.0, 16], "jardim": [132.0, 16],
        "oficina": [112.0, 8], "crepusculo": [84.0, 8],
    }
    for id in expected:
        var info: Dictionary = sound.theme_info(id)
        check(not info.is_empty(), "theme_info existe para " + id)
        check(float(info["bpm"]) == float(expected[id][0]), "bpm de " + id)
        check(int(info["bars"]) == int(expected[id][1]), "compassos de " + id)
        check(float(info["loop_seconds"]) > 10.0, "loop longo de " + id)
    check(sound.theme_info("desconhecido").is_empty(), "tema desconhecido sem info")
    check(sound.synthesize_theme("desconhecido") == null, "tema desconhecido sem stream")
    check(sound.current_theme() == "hub", "boot comeca no hub")
    check(sound.music_loop_seconds() > 28.0 and sound.music_loop_seconds() < 30.0,
        "loop do hub/jardim tem 16 compassos a 132 BPM")

    # Sintese fora da arvore (amostras) e dados diferentes entre temas.
    var streams := {}
    var rms_values: Array[float] = []
    for id in ["jardim", "oficina", "crepusculo"]:
        var wav: AudioStreamWAV = sound.synthesize_theme(id)
        streams[id] = wav
        var info: Dictionary = sound.theme_info(id)
        print("PACOTE2 tema ", id, " bpm=", info["bpm"], " bars=", info["bars"],
            " loop=", snappedf(float(info["loop_seconds"]), 0.01),
            " rms=", snappedf(float(info["rms"]), 0.0001),
            " peak=", snappedf(float(info["peak"]), 0.0001),
            " synth_ms=", info["synth_ms"], " bytes=", wav.data.size())
        check(wav != null and wav.loop_mode == AudioStreamWAV.LOOP_FORWARD,
            "stream em loop de " + id)
        check(wav.mix_rate == 22050 and wav.data.size() > 500000, "PCM completo de " + id)
        check(float(info["peak"]) <= 0.91 and float(info["peak"]) > 0.25,
            "pico normalizado de " + id)
        check(float(info["rms"]) > 0.06 and float(info["rms"]) < 0.11,
            "RMS na faixa alvo de " + id)
        rms_values.append(float(info["rms"]))
    check(streams["jardim"].data.size() != streams["oficina"].data.size()
        and streams["oficina"].data.size() != streams["crepusculo"].data.size()
        and streams["jardim"].data.size() != streams["crepusculo"].data.size(),
        "loops com duracoes diferentes")
    check(streams["oficina"].data != streams["crepusculo"].data,
        "oficina e crepusculo nao sao o mesmo audio")
    var rms_min: float = rms_values.min()
    var rms_max: float = rms_values.max()
    check(rms_max / rms_min < 1.4, "loudness parecida entre temas (RMS)")
    check(sound.synthesize_theme("hub") == streams["jardim"], "hub reusa o tema do jardim")

    # Crossfade: troca current_theme/stream e nao deixa dois players altos.
    sound.set_theme("oficina")
    check(sound.current_theme() == "oficina", "set_theme troca o tema atual")
    check(sound.music_player.stream == streams["oficina"],
        "music_player e o player ativo do novo tema")
    check(absf(sound.music_loop_seconds() - float(sound.theme_info("oficina")["loop_seconds"])) < 0.01,
        "music_loop_seconds segue o tema atual")
    await create_timer(1.05).timeout
    for player in sound.music_players():
        if player != sound.music_player:
            check(not player.playing or player.volume_db < -40.0,
                "crossfade nao deixa o tema antigo tocando alto")
    check(sound.music_player.volume_db > -20.0, "tema novo no volume das configuracoes")
    sound.set_theme("desconhecido")
    check(sound.current_theme() == "oficina", "tema desconhecido nao troca nada")
    sound.set_theme("crepusculo")
    check(sound.current_theme() == "crepusculo", "troca para o crepusculo")
    await create_timer(1.05).timeout
    check(sound.music_player.stream == streams["crepusculo"], "stream do crepusculo ativo")
    sound.set_theme("jardim")
    await create_timer(1.05).timeout
    var jardim_stream: AudioStreamWAV = sound.music_player.stream
    sound.set_theme("hub")
    check(sound.current_theme() == "hub" and sound.music_player.stream == jardim_stream,
        "hub/jardim sao alias e nao reiniciam o loop")

    # Intensidade: sobe com fade, desce e para.
    check(sound.intensity_level() == 0.0, "intensidade comeca zerada")
    sound.set_intensity(0.85)
    check(absf(sound.intensity_level() - 0.85) < 0.001, "set_intensity registra o nivel")
    check(sound.intensity_player.stream == sound.synthesize_intensity("hub"),
        "camada de intensidade do tema atual")
    await create_timer(0.85).timeout
    check(sound.intensity_gain() > 0.7, "intensidade sobe com fade")
    check(sound.intensity_player.volume_db > -20.0 and sound.intensity_player.volume_db < -5.0,
        "volume da intensidade escala com music_volume")
    sound.set_intensity(2.0)
    check(sound.intensity_level() == 1.0, "intensidade limitada a 1")
    sound.set_intensity(0.0)
    await create_timer(0.85).timeout
    check(sound.intensity_gain() < 0.05, "intensidade desce com fade")
    check(not sound.intensity_player.playing, "camada para ao zerar")

    # SFX novos das mecanicas/cartas, mantendo os dez antigos.
    check(sound.effects.size() == 29, "29 SFX sintetizados (20 classicos + 4 slimes + 2 pacote3 + 3 pacote35)")
    for kind in ["fugitive_lock", "shield_crack", "shield_break", "weak_point",
            "split", "event", "freeze", "bomb", "mirror", "magnet"]:
        check(sound.effects.has(kind), "SFX novo existe: " + kind)
        var wav: AudioStreamWAV = sound.effects[kind]
        check(wav.mix_rate == 22050 and wav.data.size() > 2000, "PCM do SFX " + kind)
    check(sound.effects["shield_crack"].data != sound.effects["shield_break"].data,
        "rachadura e quebra tem sons diferentes")
    check(sound.effects["freeze"].data != sound.effects["bomb"].data,
        "congelar e bomba tem sons diferentes")
    sound.play_sfx("shield_break")
    sound.play_sfx("desconhecido")

    # Volumes/mute afetam musica, intensidade e vozes.
    sound.set_intensity(0.5)
    await create_timer(0.45).timeout
    check(progress.set_setting("music_volume", 0.0), "mute de musica salvo")
    check(sound.music_player.stream_paused, "mute pausa a musica")
    check(sound.intensity_player.stream_paused, "mute pausa a intensidade")
    check(progress.set_setting("music_volume", 0.8), "desmute salvo")
    check(not sound.music_player.stream_paused, "musica retoma apos desmute")
    check(not sound.intensity_player.stream_paused, "intensidade retoma apos desmute")
    sound.set_intensity(0.0)
    check(progress.set_setting("effects_volume", 0.0), "mute de efeitos salvo")
    check(sound.voices[0].volume_db <= -75.0, "efeitos mudos no ganho")
    check(progress.set_setting("effects_volume", 0.85), "efeitos restaurados")
    check(sound.voices[0].volume_db > -40.0, "efeitos retomam no ganho salvo")
    await create_timer(0.7).timeout

    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path + suffix))
    print("KubRogue Pacote 2 audio: %d failures" % failures)
    quit(0 if failures == 0 else 1)
