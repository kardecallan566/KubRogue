extends Node
## C5 + Pacote 2: entirely original synthesized audio. No downloaded music
## or sample licenses. Kept in one autoload so switching scenes never
## interrupts the background loop.
##
## Pacote 2 adds one synthesized theme per phase (hub/jardim, oficina,
## crepusculo), crossfade between two music players, a percussive intensity
## layer synced to the theme BPM (boss/fever/final seconds), loudness
## normalization across themes and SFX for the Pacote 1 mechanics and cards.
##
## Boot cost: only the hub theme is synthesized in _ready(). The other
## themes are prewarmed on a worker thread shortly after boot (and lazily
## synthesized on first use if requested before that), so a theme switch
## during a run never pays the synthesis cost. Rendering is event based:
## each note/drum hit is a cached waveform mixed into a float buffer, which
## is much cheaper than
## evaluating every voice for every sample of the loop.
const RATE := 22050
const POLYPHONY := 8
const CROSSFADE_SECONDS := 0.8
## Every theme is normalized to this RMS (perceived loudness) unless the
## peak ceiling would be exceeded, so switching phases never jumps volume.
const TARGET_RMS := 0.085
const INTENSITY_RMS := 0.075
const PEAK_CEILING := 0.91
const THEME_IDS := ["hub", "jardim", "oficina", "crepusculo"]
const THEME_DEFS := {
    # The hub reuses the garden theme (neutral/cheerful); switching between
    # "hub" and "jardim" only relabels the current theme, no restart.
    "hub": {"bpm": 132.0, "bars": 16, "canonical": "jardim"},
    "jardim": {"bpm": 132.0, "bars": 16, "canonical": "jardim"},
    "oficina": {"bpm": 112.0, "bars": 8, "canonical": "oficina"},
    "crepusculo": {"bpm": 84.0, "bars": 8, "canonical": "crepusculo"},
}
## Pacote Dopamina: pop pentatonico, explosao por faixa de valor e
## tilintar de moeda vivem em caches proprios (o dicionario effects
## continua com os 20 SFX classicos). Sintese preguicosa com cache:
## cada tom e gerado uma vez, na primeira vez que o combo o alcanca.
const DopamineRules = preload("res://scripts/dopamina/dopamine_rules.gd")
const SFX_KINDS := [
    "tap", "turn", "solved", "coins", "spawn", "level", "wave", "elite",
    "error", "victory",
    # Pacote 1 mechanics + cards.
    "fugitive_lock", "shield_crack", "shield_break", "weak_point", "split",
    "event", "freeze", "bomb", "mirror", "magnet",
    # Pacote Ajudantes: sons dos slimes (engolir, pronto, contratar, sono).
    "slime_gulp", "slime_ready", "slime_hire", "slime_sleep",
    # Pacote 3: desbloqueio e mutador.
    "unlock", "mutator",
    # Pacote 3.5: conquista, Estrela e compra de no da arvore.
    "achievement", "star", "tree_buy",
]

var music_player: AudioStreamPlayer
var intensity_player: AudioStreamPlayer
var voices: Array[AudioStreamPlayer] = []
var effects: Dictionary = {}
var voice_index := 0
var muted_for_test := false
## Milliseconds spent synthesizing audio inside _ready() (hub theme + SFX).
var boot_synth_ms := 0

var _players: Array[AudioStreamPlayer] = []
var _player_gain: Dictionary = {}
var _current_theme := "hub"
var _theme_cache: Dictionary = {}
var _theme_stats: Dictionary = {}
var _intensity_cache: Dictionary = {}
var _intensity_target := 0.0
var _intensity_current := 0.0
var _fade_from: AudioStreamPlayer
var _fade_to: AudioStreamPlayer
var _fade_t := -1.0
var _music_volume := 0.8
var _effects_volume := 0.85
var _pop_cache: Dictionary = {}
var _coin_cache: Dictionary = {}
var _explosion_cache: Dictionary = {}
var _prewarm_queue: Array[String] = []
var _prewarm_task := -1
var _prewarm_result: Dictionary = {}
## Refino de mixagem (30/12/2026): ganho relativo por SFX em dB.
## Antes todos tocavam no mesmo ganho de voz (picos classicos ~0,36,
## novos normalizados a 0,45, pop 0,52, explosao ate 0,79, moeda
## 0,34) — tap competia com bomba e moeda embolava em sequencia.
## Agora: UI sussurra, recompensa fala, momento grande manda.
const SFX_GAIN_DB := {
    "tap": -7.0, "turn": -4.0, "spawn": -5.0, "coins": -6.0,
    "solved": -2.0, "wave": -3.0, "level": -2.0, "elite": -1.0,
    "error": -4.0, "victory": 0.0,
    "fugitive_lock": -4.0, "shield_crack": -5.0, "shield_break": 0.0,
    "weak_point": -2.0, "split": -2.0, "event": -3.0,
    "freeze": -3.0, "bomb": 1.0, "mirror": -4.0, "magnet": -5.0,
    "slime_gulp": -3.0, "slime_ready": -2.0, "slime_hire": -1.0,
    "slime_sleep": -6.0, "unlock": 0.0, "mutator": -4.0,
    "achievement": -1.0, "star": -5.0, "tree_buy": -3.0,
}
## Momentos grandes abaixam a musica por um instante (ducking).
const DUCK_KINDS := {
    "victory": [-3.5, 0.7], "unlock": [-3.5, 0.6],
    "achievement": [-3.0, 0.5], "bomb": [-4.0, 0.55],
    "shield_break": [-2.5, 0.4], "level": [-2.5, 0.45],
}
var _voice_gain_db: Array[float] = []
var _duck_gain := 1.0
var _duck_target := 1.0
var _duck_hold := 0.0

func _ready() -> void:
    var boot_start := Time.get_ticks_msec()
    for i in range(2):
        var player := AudioStreamPlayer.new()
        player.name = "Music_%d" % i
        add_child(player)
        _players.append(player)
        _player_gain[player] = 1.0 if i == 0 else 0.0
    music_player = _players[0]
    intensity_player = AudioStreamPlayer.new()
    intensity_player.name = "IntensityLayer"
    add_child(intensity_player)
    for i in range(POLYPHONY):
        var voice := AudioStreamPlayer.new()
        voice.name = "SFX_%d" % i
        add_child(voice)
        voices.append(voice)
        _voice_gain_db.append(0.0)
    for kind in SFX_KINDS:
        effects[kind] = _synthesize_effect(kind)
    music_player.stream = synthesize_theme(_current_theme)
    var progress := get_node_or_null("/root/KubeSession")
    if progress != null:
        progress.progress_changed.connect(refresh_volumes)
    refresh_volumes()
    music_player.play()
    boot_synth_ms = Time.get_ticks_msec() - boot_start
    set_process(false)
    call_deferred("_prewarm_themes")

func _exit_tree() -> void:
    # Nunca deixar o worker de prewarm chamando metodos num objeto liberado:
    # espera a tarefa atual (no maximo o tempo de sintese de um tema).
    if _prewarm_task >= 0:
        WorkerThreadPool.wait_for_task_completion(_prewarm_task)
        _prewarm_task = -1

func _prewarm_themes() -> void:
    # Synthesize the remaining themes on a worker thread while the player is
    # still in the hub, one at a time, so neither boot nor a theme switch
    # during a run ever pays the synthesis cost on the main thread. If a
    # theme is requested before its prewarm finishes, synthesize_theme()
    # falls back to computing it synchronously and the worker result is
    # discarded on arrival.
    await get_tree().create_timer(1.0).timeout
    if not is_inside_tree():
        return
    for id in ["jardim", "oficina", "crepusculo"]:
        _prewarm_queue.append(id)
    _start_next_prewarm()

func _start_next_prewarm() -> void:
    while not _prewarm_queue.is_empty():
        var id: String = _prewarm_queue.pop_front()
        var canonical := String(THEME_DEFS[id]["canonical"])
        var need_theme := not _theme_cache.has(canonical)
        var need_intensity := not _intensity_cache.has(canonical)
        if not need_theme and not need_intensity:
            continue
        _prewarm_result = {}
        _prewarm_task = WorkerThreadPool.add_task(
            _prewarm_worker.bind(canonical, need_theme, need_intensity))
        set_process(true)
        return

func _prewarm_worker(canonical: String, need_theme: bool, need_intensity: bool) -> void:
    # Runs on a worker thread: only pure synthesis, no scene tree access.
    # The result dictionary is read on the main thread after the task is
    # reported completed.
    var result := {}
    if need_theme:
        result["theme"] = _render_theme_result(canonical)
    if need_intensity:
        result["intensity"] = _render_intensity_result(canonical)
    result["canonical"] = canonical
    _prewarm_result = result

func _poll_prewarm() -> bool:
    if _prewarm_task < 0:
        return false
    if not WorkerThreadPool.is_task_completed(_prewarm_task):
        return true
    WorkerThreadPool.wait_for_task_completion(_prewarm_task)
    _prewarm_task = -1
    var canonical := String(_prewarm_result.get("canonical", ""))
    if _prewarm_result.has("theme") and not _theme_cache.has(canonical):
        _install_theme_result(canonical, _prewarm_result["theme"])
    if _prewarm_result.has("intensity") and not _intensity_cache.has(canonical):
        _intensity_cache[canonical] = _prewarm_result["intensity"]
    _prewarm_result = {}
    _start_next_prewarm()
    return _prewarm_task >= 0

# ---------------------------------------------------------------- public API

func current_theme() -> String:
    return _current_theme

func theme_info(id: String) -> Dictionary:
    if not THEME_DEFS.has(id):
        return {}
    var def: Dictionary = THEME_DEFS[id]
    var canonical := String(def["canonical"])
    var info := {
        "id": id,
        "canonical": canonical,
        "bpm": float(def["bpm"]),
        "bars": int(def["bars"]),
        "loop_seconds": 60.0 / float(def["bpm"]) * 4.0 * float(def["bars"]),
        "cached": _theme_cache.has(canonical),
        "rms": -1.0,
        "peak": -1.0,
        "synth_ms": -1,
    }
    if _theme_stats.has(canonical):
        var stats: Dictionary = _theme_stats[canonical]
        info["rms"] = float(stats["rms"])
        info["peak"] = float(stats["peak"])
        info["synth_ms"] = int(stats["synth_ms"])
    return info

func music_loop_seconds() -> float:
    return float(theme_info(_current_theme)["loop_seconds"])

## Both music players (active first is not guaranteed; music_player is the
## active one). Exposed for tests/diagnostics of the crossfade.
func music_players() -> Array[AudioStreamPlayer]:
    return _players

## Synthesize (or fetch from cache) a theme loop. Works on an instance that
## is not inside the tree, so samples can be rendered offline.
func synthesize_theme(id: String) -> AudioStreamWAV:
    if not THEME_DEFS.has(id):
        push_warning("KubeAudio: unknown theme '%s'" % id)
        return null
    var canonical := String(THEME_DEFS[id]["canonical"])
    if _theme_cache.has(canonical):
        return _theme_cache[canonical]
    _install_theme_result(canonical, _render_theme_result(canonical))
    return _theme_cache[canonical]

## Pure synthesis (no tree/cache access), safe to run on a worker thread.
func _render_theme_result(canonical: String) -> Dictionary:
    var start := Time.get_ticks_msec()
    var encoded := _encode_normalized(_render_theme(canonical), TARGET_RMS)
    return {
        "wav": _wav(encoded["pcm"], true),
        "rms": encoded["rms"],
        "peak": encoded["peak"],
        "synth_ms": Time.get_ticks_msec() - start,
    }

func _install_theme_result(canonical: String, result: Dictionary) -> void:
    _theme_cache[canonical] = result["wav"]
    _theme_stats[canonical] = {
        "rms": result["rms"],
        "peak": result["peak"],
        "synth_ms": result["synth_ms"],
    }

## Percussive extra layer for a theme, two bars at the theme BPM.
func synthesize_intensity(id: String) -> AudioStreamWAV:
    if not THEME_DEFS.has(id):
        push_warning("KubeAudio: unknown theme '%s'" % id)
        return null
    var canonical := String(THEME_DEFS[id]["canonical"])
    if _intensity_cache.has(canonical):
        return _intensity_cache[canonical]
    var wav := _render_intensity_result(canonical)
    _intensity_cache[canonical] = wav
    return wav

func _render_intensity_result(canonical: String) -> AudioStreamWAV:
    var encoded := _encode_normalized(_render_intensity(canonical), INTENSITY_RMS)
    return _wav(encoded["pcm"], true)

## Switch theme with a short equal-power crossfade. Unknown ids are ignored;
## switching to the current theme (or its alias) never restarts the loop.
func set_theme(id: String) -> void:
    if not THEME_DEFS.has(id):
        push_warning("KubeAudio: unknown theme '%s'" % id)
        return
    if id == _current_theme and music_player != null and music_player.stream != null:
        return
    var stream := synthesize_theme(id)
    _current_theme = id
    if _players.is_empty():
        return
    if stream == music_player.stream:
        return  # hub <-> jardim alias: same audio, keep playing.
    _finish_fade()
    var from := music_player
    var to := _players[1] if from == _players[0] else _players[0]
    to.stream = stream
    _player_gain[from] = 1.0
    _player_gain[to] = 0.0
    to.play(0.0)
    music_player = to
    _fade_from = from
    _fade_to = to
    _fade_t = 0.0
    if _intensity_target > 0.0 or intensity_player.playing:
        # Restart the intensity layer aligned with the new theme's bar 1.
        intensity_player.stream = synthesize_intensity(id)
        intensity_player.play(0.0)
    refresh_volumes()
    set_process(true)

## Extra percussive layer level, 0..1, faded in/out. Intended for boss,
## fever and the final seconds of a wave.
func set_intensity(level: float) -> void:
    _intensity_target = clampf(level, 0.0, 1.0)
    if _intensity_target > 0.0:
        _ensure_intensity_playing()
    _apply_volumes()
    set_process(true)

func intensity_level() -> float:
    return _intensity_target

## Ramped gain actually applied right now (lags intensity_level() by the
## fade). Exposed for tests/diagnostics.
func intensity_gain() -> float:
    return _intensity_current

func _ensure_intensity_playing() -> void:
    if intensity_player == null:
        return
    var stream := synthesize_intensity(_current_theme)
    if intensity_player.stream == stream and intensity_player.playing:
        return
    intensity_player.stream = stream
    var offset := 0.0
    if music_player != null and music_player.playing:
        var loop_seconds := float(theme_info(_current_theme)["loop_seconds"])
        var layer_seconds := loop_seconds * 2.0 / float(theme_info(_current_theme)["bars"])
        offset = fmod(music_player.get_playback_position(), layer_seconds)
    intensity_player.play(offset)

func _finish_fade() -> void:
    if _fade_t < 0.0:
        return
    if _fade_from != null:
        _fade_from.stop()
        _player_gain[_fade_from] = 0.0
    if _fade_to != null:
        _player_gain[_fade_to] = 1.0
    _fade_from = null
    _fade_to = null
    _fade_t = -1.0

func _process(delta: float) -> void:
    var busy := _poll_prewarm()
    if _duck_hold > 0.0:
        _duck_hold -= delta
        busy = true
    else:
        _duck_target = 1.0
    if absf(_duck_gain - _duck_target) > 0.002:
        var rate := 14.0 if _duck_target < _duck_gain else 3.2
        _duck_gain = lerpf(_duck_gain, _duck_target,
            clampf(delta * rate, 0.0, 1.0))
        _apply_volumes()
        busy = true
    if _fade_t >= 0.0:
        _fade_t = minf(_fade_t + delta / CROSSFADE_SECONDS, 1.0)
        _player_gain[_fade_from] = cos(_fade_t * PI * 0.5)
        _player_gain[_fade_to] = sin(_fade_t * PI * 0.5)
        if _fade_t >= 1.0:
            _finish_fade()
        else:
            busy = true
        _apply_volumes()
    if absf(_intensity_current - _intensity_target) > 0.001:
        _intensity_current = move_toward(_intensity_current, _intensity_target, delta / 0.6)
        if _intensity_current <= 0.001 and _intensity_target <= 0.0:
            _intensity_current = 0.0
            if intensity_player != null:
                intensity_player.stop()
        else:
            busy = true
        _apply_volumes()
    if not busy:
        set_process(false)

# ------------------------------------------------------------------- volumes

func refresh_volumes() -> void:
    var progress := get_node_or_null("/root/KubeSession")
    if progress != null and not progress.data.is_empty():
        var settings: Dictionary = progress.data["settings"]
        _music_volume = clampf(float(settings.get("music_volume", 0.8)), 0.0, 1.0)
        _effects_volume = clampf(float(settings.get("effects_volume", 0.85)), 0.0, 1.0)
    _apply_volumes()

func _apply_volumes() -> void:
    var muted := _music_volume <= 0.001
    var base := _music_volume * 0.45 * _duck_gain
    for player in _players:
        var gain := float(_player_gain.get(player, 0.0))
        player.volume_db = linear_to_db(maxf(base * gain, 0.0001))
        player.stream_paused = muted
    if intensity_player != null:
        intensity_player.volume_db = linear_to_db(maxf(base * 0.9 * _intensity_current, 0.0001))
        intensity_player.stream_paused = muted
    for i in range(voices.size()):
        var voice := voices[i]
        var gain_db := _voice_gain_db[i] if i < _voice_gain_db.size() else 0.0
        voice.volume_db = linear_to_db(maxf(_effects_volume * 0.65, 0.0001)) \
            + gain_db
        # A not-yet-playing AudioStreamPlayer does not preserve stream_paused.
        # Actual SFX mute is gain -80 dB plus play_sfx() skipping new events.

func play_sfx(kind: String) -> void:
    if not effects.has(kind):
        return
    var duck: Array = DUCK_KINDS.get(kind, [0.0, 0.0])
    _play_stream(effects[kind], float(SFX_GAIN_DB.get(kind, 0.0)),
        float(duck[0]), float(duck[1]))


## Abaixa a musica (ducking) por um instante para o momento grande.
func duck_music(db: float, seconds: float) -> void:
    if db >= 0.0 or seconds <= 0.0:
        return
    _duck_target = minf(_duck_target, pow(10.0, db / 20.0))
    _duck_hold = maxf(_duck_hold, seconds)
    set_process(true)


func duck_gain() -> float:
    return _duck_gain

## Volume das configuracoes manda em tudo: mudo de efeitos cala
## tambem pop/explosao/tilintar, e o ganho das vozes e o mesmo.
func _play_stream(stream: AudioStreamWAV, gain_db: float = 0.0,
        duck_db: float = 0.0, duck_seconds: float = 0.0) -> void:
    if stream == null or voices.is_empty() or muted_for_test:
        return
    var progress := get_node_or_null("/root/KubeSession")
    if progress != null and not progress.data.is_empty():
        if float(progress.data["settings"].get("effects_volume", 0.85)) <= 0.001:
            return
    # Voz livre primeiro: sequencia de moedas nao rouba o pop.
    var chosen := -1
    for offset in range(voices.size()):
        var candidate := (voice_index + offset) % voices.size()
        if not voices[candidate].playing:
            chosen = candidate
            break
    if chosen < 0:
        chosen = voice_index
    voice_index = (chosen + 1) % voices.size()
    _voice_gain_db[chosen] = gain_db
    var voice := voices[chosen]
    voice.volume_db = linear_to_db(maxf(_effects_volume * 0.65, 0.0001)) \
        + gain_db
    voice.stop()
    voice.stream = stream
    voice.play()
    duck_music(duck_db, duck_seconds)

## Pop de resolucao: o tom sobe a escala pentatonica com o combo
## (DopamineRules.pop_midi), entao encadear cubos vira melodia.
func play_pop(combo: int, value: int = 10) -> void:
    _play_stream(pop_stream(combo, value), -1.0)

func pop_stream(combo: int, value: int = 10) -> AudioStreamWAV:
    var midi := DopamineRules.pop_midi(combo)
    var tier := DopamineRules.tier_for_value(value)
    var key := "%d|%d" % [midi, tier]
    if not _pop_cache.has(key):
        _pop_cache[key] = _synthesize_pop(midi, tier)
    return _pop_cache[key]

## Explosao maior para cubo caro: tier 0 e um estalo curto, tier 3
## (elite/mestre/tita) e um boom com rumble.
func play_explosion(value: int) -> void:
    var tier := DopamineRules.tier_for_value(value)
    _play_stream(explosion_stream(value), 0.0,
        -4.0 if tier >= 2 else (-2.5 if tier == 1 else 0.0),
        0.55 if tier >= 2 else 0.35)

func explosion_stream(value: int) -> AudioStreamWAV:
    var tier := DopamineRules.tier_for_value(value)
    if not _explosion_cache.has(tier):
        _explosion_cache[tier] = _synthesize_explosion(tier)
    return _explosion_cache[tier]

## Tilintar de cada moeda chegando na pilula, subindo com o indice.
func play_coin_tink(index: int) -> void:
    _play_stream(coin_stream(index), -7.0)

func coin_stream(index: int) -> AudioStreamWAV:
    var midi := DopamineRules.coin_midi(index)
    if not _coin_cache.has(midi):
        _coin_cache[midi] = _synthesize_coin(midi)
    return _coin_cache[midi]

func _synthesize_pop(midi: int, tier: int) -> AudioStreamWAV:
    var duration := 0.20 + float(tier) * 0.035
    var count := int(RATE * duration)
    var buffer := PackedFloat32Array()
    buffer.resize(count)
    var freq := _midi(midi)
    var phase := 0.0
    var state := (midi * 7919 + tier * 104729) & 0x7fffffff
    var previous_noise := 0.0
    for i in count:
        var t := float(i) / float(RATE)
        var p := float(i) / float(count)
        # Bend de pitch para cima: o "pop" classico de casual game.
        phase += TAU * freq * (0.72 + 0.55 * p) / float(RATE)
        state = (state * 1103515245 + 12345) & 0x7fffffff
        var noise := float(state & 32767) / 16384.0 - 1.0
        var click := (noise - previous_noise) * exp(-190.0 * t)
        previous_noise = noise
        buffer[i] = (sin(phase) + 0.32 * sin(phase * 2.0)
            + 0.10 * sin(phase * 3.0)) * minf(1.0, t / 0.004) \
            * pow(1.0 - p, 1.6) + click * 0.35
    return _encode_peak(buffer, 0.52)

func _synthesize_explosion(tier: int) -> AudioStreamWAV:
    var duration := 0.30 + float(tier) * 0.16
    var count := int(RATE * duration)
    var buffer := PackedFloat32Array()
    buffer.resize(count)
    var state := (tier * 31 + 7) * 2654435761 & 0x7fffffff
    var rumble := 0.0
    var phase := 0.0
    for i in count:
        var t := float(i) / float(RATE)
        var p := float(i) / float(count)
        state = (state * 1103515245 + 12345) & 0x7fffffff
        var noise := float(state & 32767) / 16384.0 - 1.0
        # Ruido filtrado por integracao = rumble grave da explosao.
        rumble += (noise - rumble) * (0.16 - float(tier) * 0.025)
        var boom_freq := 42.0 + (150.0 + float(tier) * 40.0) * exp(-13.0 * t)
        phase += TAU * boom_freq / float(RATE)
        buffer[i] = sin(phase) * exp(-5.0 * t) * (0.55 + float(tier) * 0.16) \
            + rumble * 2.4 * exp(-7.5 * t) \
            + noise * 0.30 * exp(-46.0 * t) \
            + sin(TAU * (660.0 + float(tier) * 220.0) * t) * 0.12 \
                * exp(-16.0 * t) * (1.0 - p)
    return _encode_peak(buffer, 0.58 + float(tier) * 0.07)

func _synthesize_coin(midi: int) -> AudioStreamWAV:
    var duration := 0.20
    var count := int(RATE * duration)
    var buffer := PackedFloat32Array()
    buffer.resize(count)
    var freq := _midi(midi)
    for i in count:
        var t := float(i) / float(RATE)
        buffer[i] = (sin(TAU * freq * t) + 0.42 * sin(TAU * freq * 2.76 * t)
            + 0.16 * sin(TAU * freq * 5.4 * t)) \
            * minf(1.0, t / 0.003) * exp(-17.0 * t)
    return _encode_peak(buffer, 0.34)

## Normaliza pelo pico e codifica 16-bit, como os SFX do Pacote 1.
func _encode_peak(buffer: PackedFloat32Array, ceiling: float) -> AudioStreamWAV:
    var peak := 0.0
    for value in buffer:
        peak = maxf(peak, absf(value))
    var gain := ceiling / maxf(peak, 0.00001)
    var pcm := PackedByteArray()
    pcm.resize(buffer.size() * 2)
    for i in buffer.size():
        pcm.encode_s16(i * 2, int(clampf(buffer[i] * gain, -0.91, 0.91) * 32767.0))
    return _wav(pcm)

# ------------------------------------------------------------ WAV primitives

func _wav(samples: PackedByteArray, looping: bool = false) -> AudioStreamWAV:
    var wave := AudioStreamWAV.new()
    wave.format = AudioStreamWAV.FORMAT_16_BITS
    wave.mix_rate = RATE
    wave.stereo = false
    wave.data = samples
    if looping:
        wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wave.loop_begin = 0
        wave.loop_end = samples.size() / 2
    return wave

func _midi(note: int) -> float:
    return 440.0 * pow(2.0, (float(note) - 69.0) / 12.0)

func _at(seconds: float) -> int:
    return int(round(seconds * float(RATE)))

## Normalize a float mix buffer to a common RMS (peak capped) and encode it
## as 16-bit PCM, measuring the true RMS/peak of what was encoded.
func _encode_normalized(buffer: PackedFloat32Array, target_rms: float) -> Dictionary:
    var count := buffer.size()
    var sum_squares := 0.0
    var peak_estimate := 0.0
    var i := 0
    while i < count:
        var value := buffer[i]
        sum_squares += value * value
        peak_estimate = maxf(peak_estimate, absf(value))
        i += 2
    var rms_estimate := sqrt(sum_squares / float(count / 2))
    var gain := 1.0
    if rms_estimate > 0.00001:
        gain = minf(target_rms / rms_estimate, PEAK_CEILING / maxf(peak_estimate * 1.02, 0.00001))
    var pcm := PackedByteArray()
    pcm.resize(count * 2)
    var encoded_squares := 0.0
    var peak := 0.0
    for n in count:
        var sample := clampf(buffer[n] * gain, -PEAK_CEILING, PEAK_CEILING)
        encoded_squares += sample * sample
        peak = maxf(peak, absf(sample))
        pcm.encode_s16(n * 2, int(sample * 32767.0))
    return {
        "pcm": pcm,
        "rms": sqrt(encoded_squares / float(count)),
        "peak": peak,
    }

## Add a waveform into the loop buffer at a sample offset, wrapping tails
## around the loop boundary so ringing notes stay seamless.
func _mix(buffer: PackedFloat32Array, wave: PackedFloat32Array, start: int, gain: float) -> void:
    if gain == 0.0 or wave.is_empty():
        return
    var size := buffer.size()
    var offset := ((start % size) + size) % size
    var first := mini(wave.size(), size - offset)
    for i in first:
        buffer[offset + i] += wave[i] * gain
    var rest := mini(wave.size() - first, size)
    for i in rest:
        buffer[i] += wave[first + i] * gain

func _cached_wave(cache: Dictionary, kind: String, midi_note: int, seconds: float) -> PackedFloat32Array:
    var samples := maxi(int(round(seconds * float(RATE))), 1)
    var key := "%s|%d|%d" % [kind, midi_note, samples]
    if cache.has(key):
        return cache[key]
    var wave := _make_wave(kind, _midi(midi_note) if midi_note > 0 else 0.0, samples, key.hash())
    cache[key] = wave
    return wave

func _cached_chord(cache: Dictionary, kind: String, notes: Array, seconds: float) -> PackedFloat32Array:
    var samples := maxi(int(round(seconds * float(RATE))), 1)
    var note_key := ""
    for note in notes:
        note_key += "%d," % int(note)
    var key := "%s|%s|%d" % [kind, note_key, samples]
    if cache.has(key):
        return cache[key]
    var wave := PackedFloat32Array()
    wave.resize(samples)
    if kind == "pad":
        # Long swell chords are generated in a single pass over all tones;
        # one wave per tone plus a summing pass cost over a second here.
        var angular: Array[float] = []
        for note in notes:
            angular.append(TAU * _midi(int(note)) / float(RATE))
        var inv_samples := 1.0 / float(samples)
        for i in samples:
            var p := float(i) * inv_samples
            var edge := clampf(minf(p / 0.18, (1.0 - p) / 0.18), 0.0, 1.0)
            var swell := edge * edge * (3.0 - 2.0 * edge)
            var total := 0.0
            for w in angular:
                var phase := w * float(i)
                total += sin(phase) + 0.5 * sin(phase * 1.003) + 0.22 * sin(phase * 2.0)
            wave[i] = total * swell
    else:
        for note in notes:
            var tone := _make_wave(kind, _midi(int(note)), samples, key.hash() + int(note))
            for i in samples:
                wave[i] += tone[i]
    cache[key] = wave
    return wave

## One cached instrument hit. Deterministic noise (seeded LCG) avoids RNG
## state; every timbre is original synthesis, no samples. Each kind has its
## own tight loop: a per-sample match/noise computation made the long pad
## and bell waves of the night theme cost seconds.
func _make_wave(kind: String, freq: float, samples: int, seed_value: int) -> PackedFloat32Array:
    var wave := PackedFloat32Array()
    wave.resize(samples)
    var w := TAU * freq / float(RATE)
    var inv_samples := 1.0 / float(samples)
    match kind:
        "pluck":  # bright garden lead
            for i in samples:
                var p := float(i) * inv_samples
                var phase := w * float(i)
                wave[i] = (sin(phase) + 0.24 * sin(phase * 2.0)
                    + 0.11 * sin(phase * 3.0)) * minf(1.0, float(i) / 88.0) * pow(1.0 - p, 2.0)
        "bass":
            for i in samples:
                var p := float(i) * inv_samples
                var phase := w * float(i)
                wave[i] = (sin(phase) + 0.24 * sin(phase * 2.0)) \
                    * minf(1.0, float(i) / 88.0) * pow(1.0 - p, 1.7)
        "stab":  # short chord tone
            for i in samples:
                var p := float(i) * inv_samples
                var phase := w * float(i)
                wave[i] = (sin(phase) + 0.3 * sin(phase * 2.0)) \
                    * minf(1.0, float(i) / 88.0) * exp(-5.0 * p)
        "square":  # workshop lead, odd harmonics
            for i in samples:
                var p := float(i) * inv_samples
                var phase := w * float(i)
                wave[i] = (sin(phase) + 0.33 * sin(phase * 3.0)
                    + 0.18 * sin(phase * 5.0)) * minf(1.0, float(i) / 88.0) * exp(-3.0 * p)
        "bell":  # inharmonic partials, long ring
            for i in samples:
                var p := float(i) * inv_samples
                var phase := w * float(i)
                wave[i] = (sin(phase) + 0.45 * sin(phase * 2.76)
                    + 0.18 * sin(phase * 5.4)
                    + 0.06 * sin(phase * 8.9)) * minf(1.0, float(i) / 66.0) * exp(-3.4 * p)
        "pad":  # slow swell chord tone with a detuned twin
            for i in samples:
                var p := float(i) * inv_samples
                var edge := clampf(minf(p / 0.18, (1.0 - p) / 0.18), 0.0, 1.0)
                var phase := w * float(i)
                wave[i] = (sin(phase) + 0.5 * sin(phase * 1.003)
                    + 0.22 * sin(phase * 2.0)) * edge * edge * (3.0 - 2.0 * edge)
        "kick":
            var phase := 0.0
            for i in samples:
                var t := float(i) / float(RATE)
                phase += TAU * (45.0 + 70.0 * exp(-22.0 * t)) / float(RATE)
                wave[i] = sin(phase) * exp(-16.0 * t)
        "pulse":  # soft low thump for the night theme
            var pulse_w := TAU * 58.0 / float(RATE)
            for i in samples:
                var t := float(i) / float(RATE)
                wave[i] = sin(pulse_w * float(i)) * minf(1.0, float(i) / 88.0) * exp(-7.0 * t)
        "hammer", "clank":  # metallic tool hits: inharmonic partials + click
            var base := freq if freq > 0.0 else 1560.0
            var base_w := TAU * base / float(RATE)
            var decay := 26.0 if kind == "hammer" else 42.0
            var state := seed_value & 0x7fffffff
            if state == 0:
                state = 123456789
            var previous_noise := 0.0
            for i in samples:
                var t := float(i) / float(RATE)
                var phase := base_w * float(i)
                state = (state * 1103515245 + 12345) & 0x7fffffff
                var noise := float(state & 32767) / 16384.0 - 1.0
                var bright_noise := noise - previous_noise
                previous_noise = noise
                wave[i] = (0.5 * sin(phase) + 0.35 * sin(phase * 1.48)
                    + 0.25 * sin(phase * 2.09)
                    + 0.15 * sin(phase * 2.94)) * exp(-decay * t) \
                    + bright_noise * 0.35 * exp(-160.0 * t)
        _:  # noise-based drums: snare, clap, hat, shaker, tambourine
            var state := seed_value & 0x7fffffff
            if state == 0:
                state = 123456789
            var previous_noise := 0.0
            for i in samples:
                var t := float(i) / float(RATE)
                var p := float(i) * inv_samples
                state = (state * 1103515245 + 12345) & 0x7fffffff
                var noise := float(state & 32767) / 16384.0 - 1.0
                var bright_noise := noise - previous_noise
                previous_noise = noise
                match kind:
                    "snare":
                        wave[i] = (noise * 0.8 + 0.35 * sin(TAU * 185.0 * t)) * exp(-18.0 * t)
                    "clap":
                        wave[i] = noise * exp(-13.0 * t) * (0.65 + 0.35 * sin(TAU * 32.0 * t))
                    "hat":
                        wave[i] = bright_noise * 0.6 * exp(-55.0 * t)
                    "shaker":
                        wave[i] = bright_noise * 0.55 * sin(PI * p) * exp(-9.0 * t)
                    "tambourine":
                        wave[i] = (bright_noise * 0.5 + 0.22 * sin(TAU * 6300.0 * t)
                            + 0.16 * sin(TAU * 8500.0 * t)) * exp(-24.0 * t)
    return wave

# -------------------------------------------------------------------- themes

func _theme_buffer(canonical: String, bars_override: int = -1) -> PackedFloat32Array:
    var def: Dictionary = THEME_DEFS[canonical]
    var bars := int(def["bars"]) if bars_override < 0 else bars_override
    var seconds := 60.0 / float(def["bpm"]) * 4.0 * float(bars)
    var buffer := PackedFloat32Array()
    buffer.resize(int(round(seconds * float(RATE))))
    return buffer

func _render_theme(canonical: String) -> PackedFloat32Array:
    match canonical:
        "oficina":
            return _render_oficina()
        "crepusculo":
            return _render_crepusculo()
        _:
            return _render_jardim()

func _render_intensity(canonical: String) -> PackedFloat32Array:
    var def: Dictionary = THEME_DEFS[canonical]
    var bpm := float(def["bpm"])
    var buffer := _theme_buffer(canonical, 2)
    var cache := {}
    var beat := 60.0 / bpm
    var eighth := beat * 0.5
    for bar in range(2):
        var bar_start := float(bar) * beat * 4.0
        match canonical:
            "oficina":
                for step in [0, 3, 4, 6]:
                    _mix(buffer, _cached_wave(cache, "hammer", 91, 0.18),
                        _at(bar_start + float(step) * eighth), 0.17)
                for step in range(8):
                    _mix(buffer, _cached_wave(cache, "kick", 0, 0.2),
                        _at(bar_start + float(step) * eighth), 0.16 if step % 2 == 0 else 0.07)
                    _mix(buffer, _cached_wave(cache, "clank", 103, 0.1),
                        _at(bar_start + float(step) * eighth + eighth * 0.5), 0.05)
                _mix(buffer, _cached_wave(cache, "clank", 108, 0.14),
                    _at(bar_start + 7.0 * eighth), 0.11)
            "crepusculo":
                for step in [0, 4]:
                    _mix(buffer, _cached_wave(cache, "pulse", 0, 0.4),
                        _at(bar_start + float(step) * eighth), 0.30)
                    _mix(buffer, _cached_wave(cache, "pulse", 0, 0.4),
                        _at(bar_start + float(step) * eighth + eighth * 0.75), 0.14)
                for step in range(8):
                    _mix(buffer, _cached_wave(cache, "shaker", 0, 0.12),
                        _at(bar_start + float(step) * eighth), 0.055)
            _:  # jardim / hub
                for step in range(16):
                    _mix(buffer, _cached_wave(cache, "shaker", 0, 0.09),
                        _at(bar_start + float(step) * eighth * 0.5),
                        0.10 if step % 2 == 1 else 0.06)
                for step in [2, 6]:
                    _mix(buffer, _cached_wave(cache, "tambourine", 0, 0.16),
                        _at(bar_start + float(step) * eighth), 0.13)
                    _mix(buffer, _cached_wave(cache, "clap", 0, 0.18),
                        _at(bar_start + float(step) * eighth), 0.09)
                for step in [3, 6]:
                    _mix(buffer, _cached_wave(cache, "kick", 0, 0.2),
                        _at(bar_start + float(step) * eighth), 0.18)
    return buffer

## Jardim Vivo / hub: cheerful 16-bar loop at 132 BPM (the original 8-bar
## theme, evolved with a second half, shaker layer and sparkle counterline).
const JARDIM_MELODY := [
    72, 76, 79, 76, 74, 76, 79, -1,
    76, 79, 84, 79, 76, 74, 72, -1,
    72, 77, 81, 77, 76, 74, 72, -1,
    77, 81, 84, 81, 79, 77, 76, -1,
    69, 72, 76, 72, 69, 76, 79, -1,
    72, 76, 81, 79, 76, 72, 69, -1,
    71, 74, 79, 74, 71, 74, 77, -1,
    74, 79, 83, 79, 76, 74, 72, -1,
    77, 81, 84, 81, 79, 77, 74, -1,
    72, 77, 81, 84, 81, 77, 76, -1,
    76, 79, 84, 79, 81, 79, 76, -1,
    72, 76, 79, 76, 74, 72, 71, -1,
    74, 77, 81, 77, 74, 77, 81, -1,
    81, 79, 77, 76, 74, 72, 69, -1,
    71, 74, 79, 83, 79, 74, 77, -1,
    79, 76, 74, 76, 72, -1, -1, -1,
]
const JARDIM_CHORDS := [
    [60, 64, 67], [60, 64, 67], [65, 69, 72], [65, 69, 72],
    [57, 60, 64], [57, 60, 64], [67, 71, 74], [67, 71, 74],
    [65, 69, 72], [65, 69, 72], [60, 64, 67], [60, 64, 67],
    [62, 65, 69], [62, 65, 69], [67, 71, 74], [60, 64, 67],
]

func _render_jardim() -> PackedFloat32Array:
    var buffer := _theme_buffer("jardim")
    var cache := {}
    var beat := 60.0 / 132.0
    var eighth := beat * 0.5
    for step in JARDIM_MELODY.size():
        var note := int(JARDIM_MELODY[step])
        var start := _at(float(step) * eighth)
        var bar := step / 8
        if note >= 0:
            _mix(buffer, _cached_wave(cache, "pluck", note, eighth), start, 0.20)
            if bar >= 12 and step % 4 == 2:
                _mix(buffer, _cached_wave(cache, "pluck", note + 12, eighth), start, 0.045)
        if step % 2 == 1:
            _mix(buffer, _cached_chord(cache, "stab", JARDIM_CHORDS[bar], eighth), start, 0.030)
        _mix(buffer, _cached_wave(cache, "hat", 0, 0.06), start, 0.055 if step % 2 == 1 else 0.038)
        if bar >= 8:
            _mix(buffer, _cached_wave(cache, "shaker", 0, 0.09),
                _at(float(step) * eighth + eighth * 0.5), 0.035)
    # Passarinhos do jardim: dois sininhos agudos a cada 4 compassos.
    for bar in [2, 6, 10, 14]:
        var chirp_at := float(bar) * beat * 4.0 + beat * 2.5
        _mix(buffer, _cached_wave(cache, "bell", 91, 0.30),
            _at(chirp_at), 0.035)
        _mix(buffer, _cached_wave(cache, "bell", 93, 0.30),
            _at(chirp_at + eighth * 0.5), 0.028)
    for beat_index in range(64):
        var start := _at(float(beat_index) * beat)
        var root := int(JARDIM_CHORDS[beat_index / 4][0]) - 24
        _mix(buffer, _cached_wave(cache, "bass", root, beat * 0.85), start, 0.17)
        _mix(buffer, _cached_wave(cache, "kick", 0, 0.2), start, 0.22)
        if beat_index % 4 == 1 or beat_index % 4 == 3:
            _mix(buffer, _cached_wave(cache, "snare", 0, 0.15), start, 0.13)
    return buffer

## Oficina Arcade: workbench groove at 112 BPM. Driving octave bass, hammer
## hits on 2 and 4, metallic clanks, square-wave lead stabs in D minor.
const OFICINA_MELODY := [
    62, -1, 65, -1, 69, -1, 65, 62,
    62, -1, 65, 69, -1, 72, 69, 65,
    70, -1, 69, 65, -1, 62, 65, -1,
    69, -1, 68, -1, 64, 61, 64, -1,
    74, -1, 72, 69, -1, 65, 69, -1,
    70, -1, 74, 70, -1, 67, 62, -1,
    69, 72, 74, 72, 69, 65, 62, 65,
    64, 68, 73, 76, 73, 68, 64, -1,
]
const OFICINA_CHORDS := [
    [62, 65, 69], [62, 65, 69], [58, 62, 65], [57, 61, 64],
    [62, 65, 69], [55, 58, 62], [62, 65, 69], [57, 61, 64],
]
const OFICINA_BASS := [38, 38, 46, 45, 38, 43, 38, 45]
const OFICINA_BASS_PATTERN := [0, 0, 12, 0, 0, 12, 7, 12]

func _render_oficina() -> PackedFloat32Array:
    var buffer := _theme_buffer("oficina")
    var cache := {}
    var beat := 60.0 / 112.0
    var eighth := beat * 0.5
    for step in OFICINA_MELODY.size():
        var bar := step / 8
        var step_in_bar := step % 8
        var start := _at(float(step) * eighth)
        var note := int(OFICINA_MELODY[step])
        if note >= 0:
            _mix(buffer, _cached_wave(cache, "square", note, eighth * 0.92), start, 0.15)
        if step_in_bar == 2 or step_in_bar == 5:
            _mix(buffer, _cached_chord(cache, "stab", OFICINA_CHORDS[bar], eighth * 0.6), start, 0.045)
        var bass_note := int(OFICINA_BASS[bar]) + int(OFICINA_BASS_PATTERN[step_in_bar])
        _mix(buffer, _cached_wave(cache, "bass", bass_note, eighth), start, 0.21)
        if note >= 0 and bar >= 4:
            _mix(buffer, _cached_wave(cache, "square", note + 12,
                eighth * 0.5), start + _at(eighth * 0.5), 0.035)
        if step_in_bar in [0, 3, 6]:
            var clank_note := 98 if (step_in_bar + bar) % 2 == 0 else 95
            _mix(buffer, _cached_wave(cache, "clank", clank_note, 0.1), start, 0.075)
        for sixteenth in range(2):
            _mix(buffer, _cached_wave(cache, "hat", 0, 0.05),
                _at(float(step) * eighth + float(sixteenth) * eighth * 0.5),
                0.040 if sixteenth == 1 else 0.026)
    for beat_index in range(32):
        var bar := beat_index / 4
        var beat_in_bar := beat_index % 4
        var start := _at(float(beat_index) * beat)
        if beat_in_bar == 0 or beat_in_bar == 2:
            _mix(buffer, _cached_wave(cache, "kick", 0, 0.2), start, 0.27)
        if beat_in_bar == 1 or beat_in_bar == 3:
            _mix(buffer, _cached_wave(cache, "hammer", 90, 0.18), start, 0.21)
            _mix(buffer, _cached_wave(cache, "snare", 0, 0.13), start, 0.07)
        if bar == 3 or bar == 7:
            _mix(buffer, _cached_wave(cache, "hammer", 93, 0.16),
                _at(float(beat_index) * beat + beat * 1.5), 0.13)
    for bar in range(8):
        _mix(buffer, _cached_wave(cache, "kick", 0, 0.2),
            _at((float(bar) * 4.0 + 3.5) * beat), 0.20)
        # Bigorna assinando o fim dos compassos pares.
        if bar % 2 == 1:
            _mix(buffer, _cached_wave(cache, "clank", 105, 0.22),
                _at((float(bar) * 4.0 + 3.75) * beat), 0.085)
    return buffer

## Crepusculo Magico: calm night loop at 84 BPM. Swelling minor pads, sparse
## bells with long rings, soft root/fifth bass, faint pulse and shaker.
const CREPUSCULO_MELODY := [
    76, -1, -1, -1, 72, -1, -1, -1,
    77, -1, -1, 76, -1, -1, -1, -1,
    79, -1, -1, -1, 76, -1, 74, -1,
    74, -1, -1, -1, 71, -1, -1, -1,
    72, -1, -1, 76, -1, -1, 81, -1,
    81, -1, -1, 77, -1, -1, 74, -1,
    80, -1, -1, 76, -1, -1, 71, -1,
    72, -1, -1, -1, -1, -1, -1, -1,
]
const CREPUSCULO_CHORDS := [
    [57, 60, 64], [57, 60, 65], [60, 64, 67], [59, 62, 67],
    [57, 60, 64], [57, 62, 65], [56, 59, 64], [57, 60, 64],
]
const CREPUSCULO_BASS := [45, 41, 48, 43, 45, 50, 40, 45]

func _render_crepusculo() -> PackedFloat32Array:
    var buffer := _theme_buffer("crepusculo")
    var cache := {}
    var beat := 60.0 / 84.0
    var eighth := beat * 0.5
    var bar_seconds := beat * 4.0
    for bar in range(8):
        var bar_start := float(bar) * bar_seconds
        _mix(buffer, _cached_chord(cache, "pad", CREPUSCULO_CHORDS[bar], bar_seconds),
            _at(bar_start), 0.060)
        _mix(buffer, _cached_wave(cache, "bass", int(CREPUSCULO_BASS[bar]), beat * 1.6),
            _at(bar_start), 0.15)
        _mix(buffer, _cached_wave(cache, "bass", int(CREPUSCULO_BASS[bar]) + 7, beat),
            _at(bar_start + beat * 2.0), 0.085)
        _mix(buffer, _cached_wave(cache, "pulse", 0, 0.4), _at(bar_start), 0.07)
        if bar >= 4:
            for step in range(8):
                _mix(buffer, _cached_wave(cache, "shaker", 0, 0.12),
                    _at(bar_start + float(step) * eighth), 0.018)
    for step in CREPUSCULO_MELODY.size():
        var note := int(CREPUSCULO_MELODY[step])
        if note >= 0:
            _mix(buffer, _cached_wave(cache, "bell", note, beat * 2.2),
                _at(float(step) * eighth), 0.24)
    # Coruja ao longe (dois sinos graves) + brilho de vaga-lume.
    for bar in [3, 7]:
        var owl_at := float(bar) * bar_seconds + beat * 2.0
        _mix(buffer, _cached_wave(cache, "bell", 57, beat * 1.4),
            _at(owl_at), 0.10)
        _mix(buffer, _cached_wave(cache, "bell", 57, beat * 1.8),
            _at(owl_at + beat * 0.75), 0.085)
    _mix(buffer, _cached_wave(cache, "bell", 88, beat),
        _at(5.0 * bar_seconds + beat * 3.5), 0.045)
    return buffer

# ----------------------------------------------------------------------- SFX

func _synthesize_effect(kind: String) -> AudioStreamWAV:
    match kind:
        "fugitive_lock", "shield_crack", "shield_break", "weak_point", "split", \
        "event", "freeze", "bomb", "mirror", "magnet", \
        "slime_gulp", "slime_ready", "slime_hire", "slime_sleep", \
        "unlock", "mutator", "achievement", "star", "tree_buy":
            return _synthesize_new_effect(kind)
    var duration := 0.34 if kind == "victory" else (0.45 if kind == "level" else 0.19)
    var count := int(RATE * duration)
    var pcm := PackedByteArray()
    pcm.resize(count * 2)
    var base := 420.0
    match kind:
        "tap": base = 640.0
        "turn": base = 385.0
        "solved": base = 660.0
        "coins": base = 980.0
        "spawn": base = 290.0
        "level": base = 580.0
        "wave": base = 460.0
        "elite": base = 185.0
        "error": base = 155.0
        "victory": base = 523.25
    for i in range(count):
        var t := float(i) / float(RATE)
        var normalized := float(i) / float(count)
        var attack := minf(1.0, normalized * 45.0)
        var tail := pow(1.0 - normalized, 2.0)
        var bend := 1.0 + (0.18 if kind == "solved" or kind == "coins" else -0.12) * normalized
        var fundamental := sin(TAU * base * bend * t)
        var overtone := 0.24 * sin(TAU * base * 2.02 * t)
        var sound := (fundamental + overtone) * attack * tail * 0.29
        pcm.encode_s16(i * 2, int(clampf(sound, -0.99, 0.99) * 32767.0))
    return _wav(pcm)

## Pacote 1 mechanics + card SFX, each with a distinct synthesized character.
## Peak-normalized to a common ceiling so none of them jumps out.
func _synthesize_new_effect(kind: String) -> AudioStreamWAV:
    var duration := 0.3
    match kind:
        "fugitive_lock": duration = 0.24
        "shield_crack": duration = 0.14
        "shield_break": duration = 0.42
        "weak_point": duration = 0.38
        "split": duration = 0.32
        "event": duration = 0.48
        "freeze": duration = 0.55
        "bomb": duration = 0.65
        "mirror": duration = 0.48
        "magnet": duration = 0.42
        "slime_gulp": duration = 0.36
        "slime_ready": duration = 0.46
        "slime_hire": duration = 0.52
        "slime_sleep": duration = 0.58
        "unlock": duration = 0.72
        "mutator": duration = 0.5
        "achievement": duration = 0.66
        "star": duration = 0.34
        "tree_buy": duration = 0.5
    var count := int(RATE * duration)
    var buffer := PackedFloat32Array()
    buffer.resize(count)
    var state := kind.hash() & 0x7fffffff
    var previous_noise := 0.0
    var phase := 0.0
    var phase_b := 0.0
    for i in count:
        var t := float(i) / float(RATE)
        var p := float(i) / float(count)
        state = (state * 1103515245 + 12345) & 0x7fffffff
        var noise := float(state & 32767) / 16384.0 - 1.0
        var bright_noise := noise - previous_noise
        previous_noise = noise
        var attack := minf(1.0, t / 0.003)
        var value := 0.0
        match kind:
            "fugitive_lock":
                # Two ascending lock-on blips ending in a click.
                var freq := 880.0 if p < 0.45 else 1560.0
                phase += TAU * freq / float(RATE)
                var gate := 1.0 if (p < 0.38 or p > 0.5) else 0.0
                value = (sin(phase) + 0.3 * sin(phase * 3.0)) * gate * attack \
                    * (1.0 - p * 0.55) + bright_noise * 0.4 * exp(-90.0 * maxf(t - duration * 0.5, 0.0)) \
                    * (1.0 if p > 0.5 else 0.0)
            "shield_crack":
                # Short high crack: bright noise burst + sharp metallic ping.
                value = bright_noise * 0.9 * exp(-55.0 * t) \
                    + (0.5 * sin(TAU * 2450.0 * t) + 0.3 * sin(TAU * 3670.0 * t)) * exp(-70.0 * t)
            "shield_break":
                # Crack, then shards falling in pitch with a low thud.
                var shard_freq := 1900.0 - 1300.0 * p
                phase += TAU * shard_freq / float(RATE)
                value = bright_noise * 0.85 * exp(-38.0 * t) \
                    + (0.45 * sin(phase) + 0.25 * sin(phase * 1.51)) * exp(-7.0 * t) \
                    + 0.5 * sin(TAU * 110.0 * t) * exp(-11.0 * t)
            "weak_point":
                # Bright crit ding with a fast click on top.
                value = (sin(TAU * 1568.0 * t) + 0.5 * sin(TAU * 3136.0 * t)
                    + 0.22 * sin(TAU * 4700.0 * t)) * attack * exp(-9.0 * t) \
                    + bright_noise * 0.35 * exp(-140.0 * t)
            "split":
                # Pop, then two tones diverging up and down.
                phase += TAU * (520.0 + 640.0 * p) / float(RATE)
                phase_b += TAU * (520.0 - 300.0 * p) / float(RATE)
                value = (0.55 * sin(phase) + 0.55 * sin(phase_b)) * attack \
                    * pow(1.0 - p, 1.4) + noise * 0.5 * exp(-60.0 * t)
            "event":
                # Two-note chime (E5 -> A5), triangle-ish.
                var freq := 659.25 if p < 0.42 else 880.0
                var local := t if p < 0.42 else t - duration * 0.42
                phase += TAU * freq / float(RATE)
                value = (sin(phase) + 0.18 * sin(phase * 3.0)) * attack \
                    * exp(-4.5 * local) * (0.75 if p < 0.42 else 1.0)
            "freeze":
                # Icy bell gliding down with sparkling partials.
                var freq := 2093.0 * pow(0.5, p * 1.15)
                phase += TAU * freq / float(RATE)
                value = (sin(phase) + 0.45 * sin(phase * 2.76)
                    + 0.2 * sin(phase * 5.4)) * attack * exp(-3.2 * t) \
                    + bright_noise * 0.12 * exp(-6.0 * t)
            "bomb":
                # Deep boom: pitch-dropping sine plus noise rumble.
                var freq := 42.0 + 125.0 * exp(-14.0 * t)
                phase += TAU * freq / float(RATE)
                value = sin(phase) * exp(-5.5 * t) \
                    + noise * 0.55 * exp(-9.0 * t) \
                    + bright_noise * 0.3 * exp(-45.0 * t)
            "mirror":
                # Glassy shimmer swelling up and back, with tremolo.
                var freq := 1046.0 * (1.0 + 0.5 * sin(PI * p))
                phase += TAU * freq / float(RATE)
                value = (sin(phase) + 0.4 * sin(phase * 2.02)
                    + 0.18 * sin(phase * 3.98)) * sin(PI * p) \
                    * (0.8 + 0.2 * sin(TAU * 11.0 * t))
            "magnet":
                # Wobbling metallic hum, pulled in pulses.
                var freq := 310.0 + 90.0 * sin(TAU * 6.0 * t)
                phase += TAU * freq / float(RATE)
                value = (sin(phase) + 0.35 * sin(phase * 2.0)
                    + 0.15 * sin(phase * 4.16)) * attack \
                    * (0.55 + 0.45 * sin(TAU * 6.0 * t - PI * 0.5)) * pow(1.0 - p, 0.7)
            "slime_gulp":
                # Glup fofo de engolir: dois pulsos gelatinosos caindo.
                var bark_t := t if p < 0.48 else t - duration * 0.52
                var bark_gate := 1.0 if (p < 0.40 or p > 0.52) else 0.0
                var bark_freq := 720.0 - 260.0 * clampf(bark_t / 0.12, 0.0, 1.0)
                phase += TAU * bark_freq / float(RATE)
                value = (sin(phase) + 0.35 * sin(phase * 2.0)
                    + 0.18 * sin(phase * 3.1)) * bark_gate * attack \
                    * exp(-16.0 * maxf(bark_t, 0.0)) \
                    + bright_noise * 0.22 * exp(-60.0 * maxf(bark_t, 0.0)) * bark_gate
            "slime_ready":
                # Sino brilhante de kubo montado: tres blips subindo.
                var bubble := int(p * 3.0)
                var bubble_t := t - float(bubble) * duration / 3.0
                var bubble_freq := (520.0 + 190.0 * float(bubble)) \
                    * (1.0 + 0.55 * clampf(bubble_t / 0.09, 0.0, 1.0))
                phase += TAU * bubble_freq / float(RATE)
                value = sin(phase) * attack * exp(-20.0 * maxf(bubble_t, 0.0)) \
                    + bright_noise * 0.05 * exp(-30.0 * maxf(bubble_t, 0.0))
            "slime_hire":
                # Arpejo de boas-vindas (C5 E5 G5 C6) com brilho.
                var notes := [523.25, 659.25, 783.99, 1046.5]
                var note_index := mini(3, int(p * 4.0))
                var note_t := t - float(note_index) * duration / 4.0
                phase += TAU * float(notes[note_index]) / float(RATE)
                value = (sin(phase) + 0.25 * sin(phase * 2.0)) * attack \
                    * exp(-7.0 * maxf(note_t, 0.0))
            "unlock":
                # Fanfarra curta de desbloqueio: arpejo maior subindo
                # com sino final brilhante (C5 E5 G5 C6 E6).
                var unlock_notes := [523.25, 659.25, 783.99, 1046.5, 1318.5]
                var unlock_index := mini(4, int(p * 5.0))
                var unlock_t := t - float(unlock_index) * duration / 5.0
                phase += TAU * float(unlock_notes[unlock_index]) / float(RATE)
                value = (sin(phase) + 0.3 * sin(phase * 2.0)
                    + 0.12 * sin(phase * 3.0)) * attack \
                    * exp(-5.0 * maxf(unlock_t, 0.0)) \
                    + bright_noise * 0.06 * exp(-25.0 * maxf(unlock_t, 0.0))
            "mutator":
                # Varredura de regra nova: whoosh subindo com pulso grave.
                var sweep := 240.0 + 980.0 * p * p
                phase += TAU * sweep / float(RATE)
                phase_b += TAU * 98.0 / float(RATE)
                value = (0.7 * sin(phase) + 0.45 * sin(phase_b)) \
                    * sin(PI * p) * attack \
                    + bright_noise * 0.18 * sin(PI * p)
            "achievement":
                # Arpejo curto de sino (E6 G6 C7) com brilho macio:
                # celebra sem competir com a musica.
                var ach_notes := [1318.5, 1568.0, 2093.0]
                var ach_index := mini(2, int(p * 3.0))
                var ach_t := t - float(ach_index) * duration / 3.0
                phase += TAU * float(ach_notes[ach_index]) / float(RATE)
                phase_b += TAU * float(ach_notes[ach_index]) * 2.0 \
                    / float(RATE)
                value = (sin(phase) + 0.22 * sin(phase_b)) * attack \
                    * exp(-6.5 * maxf(ach_t, 0.0)) \
                    + bright_noise * 0.04 * exp(-30.0 * maxf(ach_t, 0.0))
            "star":
                # Tilintar de Estrela: dois sininhos agudos descendo.
                var star_freq := 2637.0 if p < 0.4 else 1975.5
                phase += TAU * star_freq / float(RATE)
                value = (sin(phase) + 0.3 * sin(phase * 2.0)) * attack \
                    * exp(-11.0 * t)
            "tree_buy":
                # Pop de madeira + farfalhar de folhas + sino final.
                var wood_freq := 320.0 * pow(0.62, p)
                phase += TAU * wood_freq / float(RATE)
                phase_b += TAU * 1568.0 / float(RATE)
                var leaf := bright_noise * 0.16 * sin(PI * p) \
                    * exp(-4.0 * t)
                var bell := sin(phase_b) * 0.5 \
                    * exp(-9.0 * maxf(t - duration * 0.45, 0.0)) \
                    * (1.0 if p > 0.45 else 0.0)
                value = sin(phase) * attack * exp(-10.0 * t) + leaf + bell
            "slime_sleep":
                # Bocejo descendente sonolento com respiro de ruido.
                var yawn_freq := 620.0 * pow(0.52, p)
                phase += TAU * yawn_freq / float(RATE)
                value = (sin(phase) + 0.14 * sin(phase * 2.0)) \
                    * sin(PI * p) * 0.85 + noise * 0.05 * sin(PI * p)
        buffer[i] = value
    var peak := 0.0
    for value in buffer:
        peak = maxf(peak, absf(value))
    var gain := 0.45 / maxf(peak, 0.00001)
    var pcm := PackedByteArray()
    pcm.resize(count * 2)
    for i in count:
        pcm.encode_s16(i * 2, int(clampf(buffer[i] * gain, -0.91, 0.91) * 32767.0))
    return _wav(pcm)
