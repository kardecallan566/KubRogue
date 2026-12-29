extends "res://scripts/c2/wave_director.gd"
class_name KubRogueC3Director
## Pacote 1 (28/12/2026): partida de 10 ondas em dois atos.
## Ato 1 (ondas 1-4) apresenta os cubos aos poucos; a onda 5 e o mini-chefe
## (elite 3x3 obrigatorio); o Ato 2 (ondas 6-9) aperta com combinacoes e a
## onda 10 e o chefe final obrigatorio. Na cena atual (C7+) o chefe final e
## Tita 5x5 + elite; neste diretor base (cenas antigas C3-C6) e elite 3x3.
## Chefes tem slot reservado: antes de surgirem, so tres comuns ocupam o campo.
## Tipos especiais (Dourado/Blindado/Mestre/Tita) entram pelo overlay do
## diretor C7; aqui a fila so tem Aprendiz/Reforcado, como antes.
const Build = preload("res://scripts/c3/run_build.gd")
const C3_WAVES := [
    {"duration":40.0, "types":["apprentice","apprentice","apprentice","apprentice","apprentice"]},
    {"duration":50.0, "types":["apprentice","reinforced","reinforced","apprentice","reinforced","apprentice","apprentice"]},
    {"duration":55.0, "types":["apprentice","reinforced","reinforced","apprentice","reinforced","reinforced","apprentice","reinforced"]},
    {"duration":60.0, "types":["apprentice","reinforced","apprentice","reinforced","reinforced","reinforced","reinforced","apprentice","apprentice"]},
    {"duration":75.0, "types":["apprentice","reinforced","reinforced","apprentice","reinforced","reinforced","apprentice","reinforced"]},
    {"duration":65.0, "types":["reinforced","apprentice","reinforced","reinforced","reinforced","reinforced","apprentice","reinforced","reinforced"]},
    {"duration":70.0, "types":["apprentice","reinforced","reinforced","reinforced","apprentice","reinforced","reinforced","reinforced","reinforced"]},
    {"duration":75.0, "types":["reinforced","reinforced","apprentice","reinforced","reinforced","apprentice","reinforced","reinforced","reinforced"]},
    {"duration":80.0, "types":["apprentice","reinforced","reinforced","reinforced","reinforced","reinforced","reinforced","apprentice","reinforced","reinforced"]},
    {"duration":90.0, "types":["reinforced","apprentice","reinforced","reinforced","reinforced","apprentice","reinforced","reinforced"]}
]
## Compatibilidade: BOSS_WAVE continua sendo a onda do mini-chefe (indice 4).
const BOSS_WAVE := 4
const FINAL_WAVE := 9
const MINI_BOSS_DUE := 15.0
const FINAL_BOSS_DUES := [18.0, 45.0]
## Respiro entre atos: vencer o mini-chefe devolve estabilidade (sem passar do teto).
const ACT_BREAK_HEAL := 20
var build: Build
var elite_spawned := false
var elite_resolved := false
var boss_actor_id := -1
var wave_start_duration := 0.0
var stability_cap := INITIAL_STABILITY
## Plano de chefes por indice de onda; o diretor C7 troca o chefe final.
var boss_plan: Dictionary = {BOSS_WAVE: ["elite"], FINAL_WAVE: ["elite"]}
var bosses_pending: Array[String] = []
var bosses_spawned := 0
var bosses_resolved := 0
var boss_ids: Dictionary = {}
## Cubos dinamicos (filhos da divisao, Cubo Gigante de evento): ja nascem
## ativos, contam no total da onda e penalizam se ficarem sem resolver.
var dynamic_expected := 0

func _init(upgrades = null) -> void:
    waves = C3_WAVES.duplicate(true)
    build = upgrades if upgrades != null else Build.new()
    build.reset()

func start_run() -> void:
    super.start_run()
    stability = stability_cap
    elite_spawned = false
    elite_resolved = false
    boss_actor_id = -1
    bosses_pending.clear()
    bosses_spawned = 0
    bosses_resolved = 0
    boss_ids.clear()
    dynamic_expected = 0

func is_boss_wave(index: int = -1) -> bool:
    return boss_plan.has(wave_index if index < 0 else index)

func boss_kinds(index: int = -1) -> Array:
    return boss_plan.get(wave_index if index < 0 else index, [])

func begin_next_wave() -> bool:
    var result: bool = super.begin_next_wave()
    if result:
        elite_spawned = false
        elite_resolved = false
        boss_actor_id = -1
        bosses_spawned = 0
        bosses_resolved = 0
        boss_ids.clear()
        dynamic_expected = 0
        bosses_pending.clear()
        for kind in boss_kinds():
            bosses_pending.append(String(kind))
        # The time card only affects waves that start AFTER selection.
        if wave_index > 0:
            time_left += build.time_bonus()
        wave_start_duration = time_left
    return result

func total_expected() -> int:
    return super.total_expected() + boss_kinds().size() + dynamic_expected

func pending_count() -> int:
    var normal_total: int = super.total_expected()
    return maxi(0, normal_total - next_spawn_index) + bosses_pending.size()

func _boss_due_at(elapsed: float) -> bool:
    if bosses_pending.is_empty():
        return false
    var due := MINI_BOSS_DUE
    if wave_index == FINAL_WAVE:
        var slot := mini(bosses_spawned, FINAL_BOSS_DUES.size() - 1)
        due = float(FINAL_BOSS_DUES[slot])
    return elapsed >= due

func _boss_due() -> bool:
    if bosses_pending.is_empty():
        return false
    return _boss_due_at(wave_start_duration - time_left)

func can_spawn() -> bool:
    if phase != Phase.RUNNING or time_left <= 0.0:
        return false
    var elapsed: float = wave_start_duration - time_left
    if _boss_due():
        # Chefe atrasado nao espera o intervalo comum: entra assim que ha vaga.
        var latest := (MINI_BOSS_DUE + 5.0) if wave_index == BOSS_WAVE else 50.0
        return active.size() < MAX_ACTIVE and (spawn_clock >= SPAWN_INTERVAL or elapsed >= latest)
    var max_common := 3 if not bosses_pending.is_empty() else MAX_ACTIVE
    return spawn_clock >= SPAWN_INTERVAL and active.size() < max_common and next_spawn_index < super.total_expected()

func spawn_next() -> Dictionary:
    if not can_spawn():
        return {}
    if _boss_due():
        var kind: String = bosses_pending.pop_front()
        var boss_id := next_actor_id
        next_actor_id += 1
        active[boss_id] = kind
        wave_spawned += 1
        spawn_clock = 0.0
        bosses_spawned += 1
        boss_ids[boss_id] = kind
        boss_actor_id = boss_id
        if kind == "elite":
            elite_spawned = true
        return {"id": boss_id, "kind": kind, "boss": true}
    # Parent checks virtual can_spawn, and normal queue ordering remains stable.
    return super.spawn_next()

## Registra um cubo fora da fila (filho da divisao ou Cubo Gigante). Ele ja
## nasce ativo: a onda so fecha quando ele for resolvido ou o tempo acabar.
func add_dynamic_actor(kind: String) -> Dictionary:
    if phase != Phase.RUNNING:
        return {}
    var id := next_actor_id
    next_actor_id += 1
    active[id] = kind
    wave_spawned += 1
    dynamic_expected += 1
    return {"id": id, "kind": kind, "dynamic": true}

func resolve_cube(id: int) -> Dictionary:
    if phase != Phase.RUNNING or not active.has(id):
        return {}
    var kind: String = active[id]
    var reward: Dictionary = wallet.award(id, kind, money_modifier)
    if reward.is_empty():
        return {}
    active.erase(id)
    wave_resolved += 1
    if boss_ids.has(id):
        bosses_resolved += 1
        if kind == "elite":
            elite_resolved = true
    return reward

var money_modifier := 0.0

func finish_wave() -> Dictionary:
    var result: Dictionary = super.finish_wave()
    if result.is_empty():
        return result
    # Death at stability 0 wins over recovery. Only surviving runs can heal.
    var heal := 0
    if stability > 0:
        heal = mini(maxi(0, stability_cap - stability), build.stability_heal())
        if wave_index == BOSS_WAVE:
            heal = mini(maxi(0, stability_cap - stability), heal + ACT_BREAK_HEAL)
        stability += heal
        last_summary["stability"] = stability
        last_summary["healed"] = heal
        last_summary["act_break"] = wave_index == BOSS_WAVE
    if is_boss_wave() and bosses_resolved < boss_kinds().size():
        # Mini-chefe e chefe final sao obrigatorios: sem resolver, e derrota
        # mesmo com estabilidade sobrando.
        phase = Phase.DEFEAT
        last_summary["elite_required"] = true
        last_summary["boss_required"] = true
    return last_summary.duplicate(true)
