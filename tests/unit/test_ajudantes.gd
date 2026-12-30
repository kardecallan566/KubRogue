extends SceneTree
## Pacote Ajudantes/Slimes (unitario): precos/capacidade por nivel,
## cor alteravel persistida, energia (drena montando, dorme recarrega
## devagar, resolver recarrega rapido), chefe/Blindado com escudo
## nunca comidos, bolso compartilhado com a oficina.
const Rules = preload("res://scripts/ajudantes/slime_rules.gd")
const Team = preload("res://scripts/ajudantes/slime_team.gd")
const Workshop = preload("res://scripts/c8/workshop.gd")
const Progress = preload("res://scripts/c4/progress_service.gd")
const Store = preload("res://scripts/c4/save_store.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_test")

func check(ok: bool, note: String) -> void:
    if not ok:
        failures += 1
        push_error("AJUDANTES UNIT FAIL: " + note)

func _clear(p: String) -> void:
    for suffix in ["", ".tmp", ".bak"]:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(p + suffix))

func _test() -> void:
    # Precos e capacidade/crescimento por nivel.
    check(Rules.hire_price(0) == 90 and Rules.hire_price(1) == 140
        and Rules.hire_price(2) == 200, "contratar 1o/2o/3o slime")
    check(Rules.hire_price(3) == -1, "teto de equipe: 3 slimes")
    check(Rules.upgrade_price(1) == 130 and Rules.upgrade_price(2) == 210
        and Rules.upgrade_price(3) == -1, "upar NV2/NV3, maximo nao vende")
    check(Rules.hire_price(0, 0.20) == 72, "desconto Oficina 20%")
    check(Rules.capacity(1) == 1 and Rules.capacity(2) == 2
        and Rules.capacity(3) == 3, "capacidade 1/2/3 kubos dentro")
    check(Rules.body_radius(3) > Rules.body_radius(1), "slime cresce com nivel")
    check(Rules.speed(1, 0, false) > 1.7, "slime alcanca o Dourado (1,7 u/s)")
    check(Rules.speed(3, 3, false) < Rules.speed(3, 0, false),
        "cheio anda mais devagar")
    check(Rules.turn_interval(3, false) < Rules.turn_interval(1, false),
        "monta mais rapido com nivel")
    check(Rules.turn_interval(1, true) < Rules.turn_interval(1, false),
        "Fever monta mais rapido")

    # Quem pode ser comido.
    check(Rules.edible("apprentice", false, true), "come Aprendiz")
    check(Rules.edible("elite", false, true), "come Elite comum")
    check(Rules.edible("golden", false, true), "come Dourado se alcancar")
    check(not Rules.edible("elite", true, true), "chefe nunca e comido")
    check(not Rules.edible("master5", false, true), "Tita grande demais")
    check(not Rules.edible("master4", false, true), "Mestre grande demais")
    check(not Rules.edible("armored", false, false),
        "Blindado com escudo nao e comido")
    check(Rules.edible("armored", false, true),
        "Blindado sem escudo e comido")
    check(Rules.is_boss_wave(4) and Rules.is_boss_wave(9), "ondas de chefe")

    # Cores alteraveis.
    check(Rules.COLORS.size() == 10, "paleta de 10 cores (6 base + 4 da trilha)")
    check(Rules.color_name(0) == "Verde" and Rules.color_name(10) == "Verde",
        "cor gira na paleta")

    # Energia.
    check(Rules.energy_after_work(100.0, 10.0, false) == 50.0,
        "montar 10 s drena 50")
    check(Rules.energy_after_work(50.0, 10.0, true) == 50.0,
        "Fever nao drena")
    check(Rules.energy_after_sleep(0.0, 10.0) == 30.0,
        "dormir recarrega devagar")
    check(Rules.sleeping_after(false, 0.0), "zerou, dorme")
    check(not Rules.sleeping_after(true, 20.0), "acorda com recarga")

    # Equipe: contratar/upar/cor pelo mesmo bolso da oficina.
    var path := "user://ajudantes_unit.json"
    _clear(path)
    var progress := Progress.new()
    get_root().add_child(progress)
    progress.configure(Store.new(path))
    check(progress.begin_run(), "save inicia")
    check(progress.credit_cube(77, 800), "800 moedas da run")
    var shop := Workshop.new()
    var team := Team.new()
    team.saved_colors = [2, 0, 0]
    check(team.hire(progress, 800, shop), "contrata 1o slime")
    check(team.count() == 1 and team.level(0) == 1
        and progress.balance() == 710, "contratacao debita uma vez")
    check(team.color_index(0) == 2, "nasce com a cor salva (Rosa)")
    check(shop.spent == 90, "bolso compartilhado com a oficina")
    check(team.upgrade(0, progress, 800, shop), "cresce para NV2")
    check(Rules.capacity(team.level(0)) == 2, "NV2 carrega 2 kubos")
    check(team.cycle_color(0) == 3, "troca a cor na oficina")
    check(int(team.saved_colors[0]) == 3, "cor nova guardada para o save")
    check(progress.set_setting("slime_colors", team.saved_colors.duplicate()),
        "cor persiste no save")
    var disk: Dictionary = Store.new(path).read_json()
    check(int(disk["settings"]["slime_colors"][0]) == 3,
        "cor lida do disco")
    check(not team.hire(progress, 100, shop),
        "sem moedas ganhas na run nao contrata")
    # Energia da equipe.
    team.set_energy(0, 4.0)
    check(team.work(0, 1.0, false), "drenou ate dormir")
    check(team.is_sleeping(0) and not team.can_work(0), "dormindo nao come")
    check(team.rest(0, 7.0), "dormir recarrega e acorda")
    team.set_energy(0, 0.0)
    var woke := team.on_solve()
    check(woke == [0], "resolver do jogador acorda rapido")
    team.begin_run()
    check(team.count() == 0, "equipe reseta entre runs (roguelite)")
    check(int(team.saved_colors[0]) == 3, "cor sobrevive entre runs")

    progress.queue_free()
    await process_frame
    _clear(path)
    print("KubRogue ajudantes unit: %d failures" % failures)
    quit(0 if failures == 0 else 1)
