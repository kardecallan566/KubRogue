extends Node
## Pacote 3: meta-progressao entre runs (desbloqueios + mutadores).
## Arquivo proprio via SaveStore (backup .bak, nunca sobrescreve save
## ilegive/incompativel). Migracao aditiva: save antigo nao tem este
## arquivo; o credito retroativo le recordes/historico/bestiario/diario
## que ja existem e concede tudo que o jogador ja provou.
signal meta_changed
const Store = preload("res://scripts/c4/save_store.gd")
const Rules = preload("res://scripts/pacote3/meta_rules.gd")
const VERSION := 1
const MAX_DAILY_DAYS := 366

var store: Store
var stats: Dictionary = Rules.empty_stats()
var unlocked: Array[String] = []
var pending_celebrations: Array[String] = []
var selected_mutators: Array[String] = []
var daily_days: Array[String] = []
var writable := true
var last_error := ""
var _retro_applied := false


func _ready() -> void:
    if store == null:
        configure(Store.new("user://kubrogue_meta_v1.json"))
    _apply_retro_credit_from_autoloads()


func configure(adapter: Store) -> void:
    store = adapter
    stats = Rules.empty_stats()
    unlocked.clear()
    pending_celebrations.clear()
    selected_mutators.clear()
    daily_days.clear()
    writable = true
    last_error = ""
    _retro_applied = false
    var raw: Dictionary = store.read_json()
    if raw.is_empty() and (FileAccess.file_exists(store.path)
            or FileAccess.file_exists(store.path + ".bak")):
        writable = false
        last_error = "Meta-progresso ilegível: arquivo original preservado."
    elif not raw.is_empty() and int(raw.get("version", 0)) != VERSION:
        writable = false
        last_error = "Meta-progresso de outra versão: arquivo preservado."
    elif not raw.is_empty():
        stats = Rules.sanitize_stats(raw.get("stats", {}))
        unlocked = _sanitize_ids(raw.get("unlocked", []))
        pending_celebrations = _sanitize_ids(raw.get("pending", []))
        daily_days = _sanitize_days(raw.get("daily_days", []))
        stats["daily_days"] = maxi(int(stats["daily_days"]),
            daily_days.size())
        selected_mutators = Rules.sanitize_mutators(
            raw.get("selected_mutators", []), unlocked)
    meta_changed.emit()


func _sanitize_ids(raw: Variant) -> Array[String]:
    var result: Array[String] = []
    if raw is Array:
        for item in raw:
            var id := String(item)
            if not Rules.unlock_by_id(id).is_empty() \
                    and not result.has(id):
                result.append(id)
    return result


func _sanitize_days(raw: Variant) -> Array[String]:
    var result: Array[String] = []
    if raw is Array:
        for item in raw:
            var day := String(item).substr(0, 10)
            if day.length() == 10 and not result.has(day):
                result.append(day)
    while result.size() > MAX_DAILY_DAYS:
        result.pop_front()
    return result


func _persist() -> bool:
    if not writable or store == null:
        return false
    if not store.write_json({
            "version": VERSION,
            "stats": stats,
            "unlocked": unlocked,
            "pending": pending_celebrations,
            "selected_mutators": selected_mutators,
            "daily_days": daily_days,
    }):
        last_error = "Não foi possível salvar o meta-progresso."
        return false
    last_error = ""
    meta_changed.emit()
    return true


## Concede desbloqueios que as estatisticas ja provam. Devolve os ids
## novos (para celebracao). Idempotente.
func grant_earned() -> Array[String]:
    var fresh: Array[String] = []
    for id in Rules.earned_ids(stats):
        if not unlocked.has(id):
            unlocked.append(id)
            if not pending_celebrations.has(id):
                pending_celebrations.append(id)
            fresh.append(id)
    if not fresh.is_empty():
        _persist()
    return fresh


## Credito retroativo: funde estatisticas provadas por saves antigos
## (recordes, historico, bestiario, diario) sem rebaixar nada.
func apply_retro_credit(proven: Dictionary) -> Array[String]:
    var changed := false
    for key in Rules.STAT_KEYS:
        if key == "daily_days":
            continue
        var value := maxi(0, int(proven.get(key, 0)))
        if value > int(stats[key]):
            stats[key] = value
            changed = true
    var proven_days: Variant = proven.get("daily_day_list", [])
    if proven_days is Array:
        for item in proven_days:
            var day := String(item).substr(0, 10)
            if day.length() == 10 and not daily_days.has(day):
                daily_days.append(day)
                changed = true
    if daily_days.size() > int(stats["daily_days"]):
        stats["daily_days"] = daily_days.size()
        changed = true
    var fresh := grant_earned()
    if changed and fresh.is_empty():
        _persist()
    return fresh


func _apply_retro_credit_from_autoloads() -> void:
    if _retro_applied:
        return
    _retro_applied = true
    var proven := {}
    var session := get_node_or_null("/root/KubeSession")
    if session != null and session.data is Dictionary:
        var records: Dictionary = session.data.get("records", {})
        proven["best_wave"] = int(records.get("best_wave", 0))
        proven["best_combo"] = int(records.get("best_combo", 0))
        proven["total_cubes"] = int(records.get("best_solved", 0))
        proven["total_coins"] = int(session.data.get("coins", 0))
    var history := get_node_or_null("/root/KubeHistory")
    if history != null and history.runs is Array:
        var cubes := 0
        var coins := 0
        var fevers := 0
        for run in history.runs:
            if run is Dictionary:
                cubes += maxi(0, int(run.get("cubes", 0)))
                coins += maxi(0, int(run.get("coins", 0)))
                fevers += maxi(0, int(run.get("fevers", 0)))
        proven["runs"] = history.runs.size()
        proven["wins"] = history.victories()
        proven["total_cubes"] = maxi(int(proven.get("total_cubes", 0)),
            cubes)
        proven["total_coins"] = maxi(int(proven.get("total_coins", 0)),
            coins)
        proven["fevers"] = fevers
        proven["best_wave"] = maxi(int(proven.get("best_wave", 0)),
            history.best_by("wave"))
        proven["best_combo"] = maxi(int(proven.get("best_combo", 0)),
            history.best_by("combo"))
    var journal := get_node_or_null("/root/KubeJournal")
    if journal != null and journal.counts is Dictionary:
        var discovered_cubes := 0
        for kind in journal.counts:
            discovered_cubes += maxi(0, int(journal.counts[kind]))
        proven["total_cubes"] = maxi(int(proven.get("total_cubes", 0)),
            discovered_cubes)
    var challenge := get_node_or_null("/root/KubeChallenge")
    if challenge != null and challenge.records is Dictionary:
        proven["daily_day_list"] = challenge.records.keys()
    if not proven.is_empty():
        apply_retro_credit(proven)


## Registra o fim de uma partida (vitoria/derrota) uma unica vez por
## chamada da cena. Devolve desbloqueios novos desta partida.
func record_run(result: Dictionary) -> Array[String]:
    stats["runs"] = int(stats["runs"]) + 1
    if bool(result.get("victory", false)):
        stats["wins"] = int(stats["wins"]) + 1
    stats["best_wave"] = maxi(int(stats["best_wave"]),
        clampi(int(result.get("wave", 0)), 0, 10))
    stats["best_combo"] = maxi(int(stats["best_combo"]),
        maxi(0, int(result.get("combo", 0))))
    stats["total_cubes"] = int(stats["total_cubes"]) \
        + maxi(0, int(result.get("cubes", 0)))
    stats["total_coins"] = int(stats["total_coins"]) \
        + maxi(0, int(result.get("coins", 0)))
    stats["fevers"] = int(stats["fevers"]) \
        + maxi(0, int(result.get("fevers", 0)))
    if int(result.get("mutators", 0)) > 0:
        stats["mutator_runs"] = int(stats["mutator_runs"]) + 1
    var day := String(result.get("daily_date", "")).substr(0, 10)
    if day.length() == 10 and not daily_days.has(day):
        daily_days.append(day)
        while daily_days.size() > MAX_DAILY_DAYS:
            daily_days.pop_front()
        stats["daily_days"] = maxi(int(stats["daily_days"]),
            daily_days.size())
    var fresh := grant_earned()
    if fresh.is_empty():
        _persist()
    return fresh


## Saida no meio da partida: credita kubos/moedas ja ganhos sem contar
## como partida concluida (nada do que o jogador fez se perde).
func record_partial(cubes: int, coins: int, wave: int,
        combo: int) -> Array[String]:
    stats["total_cubes"] = int(stats["total_cubes"]) + maxi(0, cubes)
    stats["total_coins"] = int(stats["total_coins"]) + maxi(0, coins)
    stats["best_wave"] = maxi(int(stats["best_wave"]),
        clampi(wave, 0, 10))
    stats["best_combo"] = maxi(int(stats["best_combo"]), maxi(0, combo))
    var fresh := grant_earned()
    if fresh.is_empty():
        _persist()
    return fresh


func record_slime_hire() -> Array[String]:
    stats["slime_hires"] = int(stats["slime_hires"]) + 1
    var fresh := grant_earned()
    if fresh.is_empty():
        _persist()
    return fresh


func record_slime_collect() -> Array[String]:
    stats["slime_collects"] = int(stats["slime_collects"]) + 1
    var fresh := grant_earned()
    if fresh.is_empty():
        _persist()
    return fresh


func has_unlock(id: String) -> bool:
    return unlocked.has(id)


func next_unlock() -> Dictionary:
    return Rules.next_unlock(stats, unlocked)


func set_selected_mutators(ids: Array) -> bool:
    selected_mutators = Rules.sanitize_mutators(ids, unlocked)
    return _persist()


func toggle_mutator(id: String) -> bool:
    if not Rules.mutator_unlocked(id, unlocked):
        return false
    var next: Array = selected_mutators.duplicate()
    if next.has(id):
        next.erase(id)
    elif next.size() < Rules.MAX_MUTATORS:
        next.append(id)
    else:
        return false
    return set_selected_mutators(next)


## Celebracao vista na hub: sai da fila e persiste.
func dismiss_celebration(id: String) -> void:
    if pending_celebrations.has(id):
        pending_celebrations.erase(id)
        _persist()
