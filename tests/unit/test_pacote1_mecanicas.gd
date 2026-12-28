extends SceneTree
## Pacote 1: 10 ondas/atos, chefes, mecanicas ativas, eventos e economia.
const Director = preload("res://scripts/c7/special_director.gd")
const Mechanics = preload("res://scripts/pacote1/active_mechanics.gd")
const Build = preload("res://scripts/c6/run_build.gd")
const Workshop = preload("res://scripts/c8/workshop.gd")
const History = preload("res://scripts/c12/history_service.gd")
const Store = preload("res://scripts/c4/save_store.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, detail: String) -> void:
    if not ok:
        failures += 1
        push_error("PACOTE1 UNIT FAIL: " + detail)

func _run() -> void:
    var director: Director = Director.new()
    check(director.waves.size() == 10, "dez ondas")
    var durations: Array = []
    var quotas: Array = []
    var total_cubes := 0
    var total_coins := 0
    var total_xp := 0
    for i in range(10):
        durations.append(int(director.waves[i]["duration"]))
        var kinds: Array = director.waves[i]["types"].duplicate()
        kinds.append_array(director.boss_kinds(i))
        quotas.append(kinds.size())
        total_cubes += kinds.size()
        for kind in kinds:
            var info: Dictionary = director.variant_info(String(kind))
            total_coins += int(info["coins"])
            total_xp += int(info["xp"])
    check(durations == [40, 50, 55, 60, 75, 65, 70, 75, 80, 90],
        "duracoes por onda somam teto de 11min")
    check(quotas == [5, 7, 8, 9, 9, 9, 9, 9, 10, 10], "cubos por onda")
    check(total_cubes == 85, "85 cubos base na run")
    check(total_coins == 2146 and total_xp == 185,
        "economia base 2146 moedas / 185 XP (sem bonus nem filhos)")
    check(director.boss_kinds(4) == ["elite"], "mini-chefe elite na onda 5")
    check(director.boss_kinds(9) == ["master5", "elite"],
        "chefe final Tita + elite na onda 10")
    check(director.boss_kinds(0).is_empty() and director.boss_kinds(8).is_empty(),
        "sem chefe fora das ondas 5 e 10")

    # Estreias escalonadas.
    check(not Mechanics.fugitive_active("golden", 0)
        and Mechanics.fugitive_active("golden", 1), "fugitivo estreia na onda 2")
    check(not Mechanics.shield_active("armored", 1)
        and Mechanics.shield_active("armored", 2), "escudo estreia na onda 3")
    check(Mechanics.WEAK_POINT_FROM_WAVE == 3, "ponto fraco estreia na onda 4")
    check(not Mechanics.splits("master4", 4)
        and Mechanics.splits("master4", 5)
        and Mechanics.splits("master5", 7)
        and not Mechanics.splits("master5", 9),
        "divisao so no Ato 2 e nunca no chefe final")

    # Fugitivo: foge do cursor e nunca sai do campo.
    var pos := Vector2(0, 0)
    for step in range(240):
        pos = Mechanics.fugitive_step(pos, Vector2(-1, 0), 1.0 / 60.0)
    check(pos.x > 1.0, "dourado foge para longe do cursor")
    check(Mechanics.FIELD_BOUNDS.has_point(pos), "fugitivo fica no campo jogavel")
    var corner := Vector2(4.6, 2.35)
    for step in range(120):
        corner = Mechanics.fugitive_step(corner, Vector2(4.0, 2.0), 1.0 / 60.0)
        check(Mechanics.FIELD_BOUNDS.has_point(corner), "encurralado nao sai do campo")

    # Escudo: 3 cliques quebram; demorar regenera as rachaduras.
    var shield := Mechanics.Shield.new()
    check(not shield.register_click() and shield.cracks == 1, "primeiro clique racha")
    check(shield.tick(Mechanics.SHIELD_WINDOW + 0.1) and shield.cracks == 0,
        "demorar regenera o escudo")
    check(not shield.register_click() and not shield.register_click(),
        "dois cliques nao quebram")
    check(shield.register_click() and shield.broken, "terceiro clique quebra")
    check(not shield.tick(10.0) and shield.broken, "escudo quebrado nao regenera")

    # Eventos: deterministicos pela seed, sem repetir em sequencia,
    # chefes sem evento, Ato 1 so onda 4 e Ato 2 todas.
    var a := Mechanics.EventScheduler.new(424242)
    var b := Mechanics.EventScheduler.new(424242)
    check(a.plan == b.plan, "mesma seed, mesmos eventos (desafio do dia)")
    var previous := ""
    for wave_index in [3, 5, 6, 7, 8]:
        var event_id: String = a.event_for(wave_index)
        check(Mechanics.EVENTS.has(event_id), "evento valido na onda %d" % (wave_index + 1))
        check(event_id != previous, "sem repeticao em sequencia")
        previous = event_id
    for wave_index in [0, 1, 2, 4, 9]:
        check(a.event_for(wave_index).is_empty(),
            "sem evento na onda %d" % (wave_index + 1))

    # XP/cartas da run longa: 185 XP cruzam os 10 limiares.
    var build: Build = Build.new()
    build.reset(99)
    build.register_xp(185)
    check(build.pending == 10 and build.xp_level == 11,
        "run completa rende 10 escolhas de carta")
    var build_mid: Build = Build.new()
    build_mid.reset(99)
    build_mid.register_xp(67) # XP acumulado ate o fim da onda 5
    check(build_mid.pending == 6, "seis escolhas ate o mini-chefe")

    # Oficina reescalada: comprar tudo custa 885 das ~2146 moedas base.
    var shop := Workshop.new()
    var total_price := 0
    for item in Workshop.CATALOG:
        for rank in range(int(item["max"])):
            total_price += int(item["price"]) * (rank + 1)
    check(total_price == 885, "oficina completa custa 885 moedas")
    shop.discount_rate = 0.20
    check(shop.price("tempo") == 44, "fase Oficina mantem -20% sobre o preco novo")

    # Chefes obrigatorios + respiro entre atos + filhos dinamicos.
    var run: Director = Director.new()
    run.start_run()
    run.phase = Director.Phase.BETWEEN
    run.wave_index = 3
    run.stability = 50
    check(run.begin_next_wave() and run.wave_index == 4, "entra na onda do mini-chefe")
    run.tick(16.0)
    var mini: Dictionary = run.spawn_next()
    check(String(mini.get("kind", "")) == "elite" and bool(mini.get("boss", false)),
        "mini-chefe elite surge com slot reservado")
    check(not run.resolve_cube(int(mini["id"])).is_empty(), "mini-chefe resolvido")
    run.tick(200.0)
    var summary: Dictionary = run.finish_wave()
    check(run.phase == Director.Phase.BETWEEN, "vencer mini-chefe abre o Ato 2")
    check(int(summary.get("healed", 0)) == 20 and run.stability == 70,
        "respiro entre atos devolve 20 de estabilidade")

    var fail_run: Director = Director.new()
    fail_run.start_run()
    fail_run.phase = Director.Phase.BETWEEN
    fail_run.wave_index = 3
    fail_run.begin_next_wave()
    fail_run.tick(200.0)
    fail_run.finish_wave()
    check(fail_run.phase == Director.Phase.DEFEAT,
        "mini-chefe nao resolvido e derrota")

    var final_run: Director = Director.new()
    final_run.start_run()
    final_run.phase = Director.Phase.BETWEEN
    final_run.wave_index = 8
    final_run.begin_next_wave()
    check(final_run.total_expected() == 10, "onda final espera 8 + 2 chefes")
    final_run.tick(19.0)
    var titan: Dictionary = final_run.spawn_next()
    check(String(titan.get("kind", "")) == "master5", "Tita entra aos 18s")
    final_run.resolve_cube(int(titan["id"]))
    final_run.tick(30.0)
    var elite: Dictionary = final_run.spawn_next()
    check(String(elite.get("kind", "")) == "elite", "elite entra aos 45s")
    final_run.tick(200.0)
    final_run.finish_wave()
    check(final_run.phase == Director.Phase.DEFEAT,
        "chefe final incompleto nao e vitoria")

    var split_run: Director = Director.new()
    split_run.start_run()
    split_run.phase = Director.Phase.BETWEEN
    split_run.wave_index = 5
    split_run.begin_next_wave()
    var before := split_run.total_expected()
    var child1: Dictionary = split_run.add_dynamic_actor("apprentice")
    var child2: Dictionary = split_run.add_dynamic_actor("apprentice")
    check(split_run.total_expected() == before + 2, "filhos contam no total da onda")
    check(not split_run.ready_to_finish(), "onda nao fecha com filhos vivos")
    split_run.next_spawn_index = split_run.waves[5]["types"].size()
    split_run.resolve_cube(int(child1["id"]))
    check(not split_run.ready_to_finish(), "um filho resolvido nao fecha a onda")
    split_run.resolve_cube(int(child2["id"]))
    check(split_run.ready_to_finish(), "onda fecha quando os filhos resolvem")

    # Saves antigos: melhor onda 0-5 continua legivel; novo teto e 10.
    var history_path := "user://pacote1_history.json"
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(history_path + suffix))
    var history: History = History.new()
    history.configure(Store.new(history_path))
    check(history.record_finish({
        "run_id": 1, "result": "victory", "mode": "normal", "seed": 7,
        "finished_at": "2026-12-20T10:00:00", "wave": 5, "cubes": 43,
        "coins": 862, "xp": 76, "combo": 5, "contracts": 2, "fevers": 2,
        "skills": 5, "stability": 80}), "registro antigo de 5 ondas aceito")
    check(history.latest()["wave"] == 5, "melhor onda antiga preservada")
    check(history.record_finish({
        "run_id": 2, "result": "victory", "mode": "normal", "seed": 8,
        "finished_at": "2026-12-28T10:00:00", "wave": 10, "cubes": 93,
        "coins": 2226, "xp": 193, "combo": 8, "contracts": 3, "fevers": 5,
        "skills": 10, "stability": 65}), "registro novo de 10 ondas aceito")
    check(history.latest()["wave"] == 10 and history.best_by("wave") == 10,
        "melhor onda nova chega a 10")
    history.free()
    for suffix in ["", ".bak", ".tmp"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(history_path + suffix))

    print("KubRogue Pacote1 mecanicas unit: %d failures" % failures)
    quit(0 if failures == 0 else 1)
