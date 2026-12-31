extends RefCounted
## Pacote Ajudantes: equipe de slimes na run (nivel, cor, energia).
## Roguelite: slimes/niveis resetam entre runs; as CORES escolhidas
## persistem no save (settings.slime_colors, via cena). Compras saem
## do mesmo bolso da oficina (workshop.spent) — equipe e melhorias
## competem pelo mesmo orcamento; desconto da fase Oficina vale.
const Rules = preload("res://scripts/ajudantes/slime_rules.gd")

var slimes: Array[Dictionary] = [] # {level, color, energy, sleeping}
var saved_colors: Array = [0, 1, 2] # cores persistidas (da cena/save)
var last_error := ""
## Pacote 3: cores liberadas pela trilha (vazio = todas, legado/testes)
## e multiplicador de dreno do mutador Slimes Famintos.
var allowed_colors: Array = []
var drain_multiplier := 1.0
## Pacote 3.5: desconto do no Contrato Amigo (soma ao da oficina).
var price_discount := 0.0

func _init() -> void:
    begin_run()

func begin_run() -> void:
    slimes.clear()
    last_error = ""

func count() -> int:
    return slimes.size()

func any_hired() -> bool:
    return not slimes.is_empty()

func level(index: int) -> int:
    return int(slimes[index]["level"]) if index < slimes.size() else 0

func color_index(index: int) -> int:
    return int(slimes[index]["color"]) if index < slimes.size() else 0

func can_work(index: int) -> bool:
    return index < slimes.size() and not bool(slimes[index]["sleeping"]) \
        and float(slimes[index]["energy"]) > Rules.SLEEP_AT

func is_sleeping(index: int) -> bool:
    return index < slimes.size() and bool(slimes[index]["sleeping"])

func hire(progress: Node, run_earned: int, workshop: RefCounted) -> bool:
    var cost := Rules.hire_price(count(), workshop.discount_rate + price_discount)
    if cost < 0:
        last_error = "Equipe cheia: maximo de %d slimes." % Rules.MAX_SLIMES
        return false
    if not _pay(cost, progress, run_earned, workshop):
        return false
    var color := int(saved_colors[count()]) if count() < saved_colors.size() \
        else count()
    if not allowed_colors.is_empty() and not allowed_colors.has(color):
        color = int(allowed_colors[count() % allowed_colors.size()])
    slimes.append({"level": 1, "color": wrapi(color, 0, Rules.COLORS.size()),
        "energy": Rules.ENERGY_MAX, "sleeping": false})
    last_error = ""
    return true

## Pacote 3.5: slime gratis do no Slime de Estimacao.
func add_free() -> bool:
    if count() >= Rules.MAX_SLIMES:
        return false
    var color := int(saved_colors[count()]) if count() < saved_colors.size() \
        else count()
    if not allowed_colors.is_empty() and not allowed_colors.has(color):
        color = int(allowed_colors[count() % allowed_colors.size()])
    slimes.append({"level": 1, "color": wrapi(color, 0, Rules.COLORS.size()),
        "energy": Rules.ENERGY_MAX, "sleeping": false})
    return true


func upgrade(index: int, progress: Node, run_earned: int,
        workshop: RefCounted) -> bool:
    if index >= slimes.size():
        return false
    var cost := Rules.upgrade_price(level(index), workshop.discount_rate + price_discount)
    if cost < 0:
        last_error = "Este slime chegou ao nivel maximo."
        return false
    if not _pay(cost, progress, run_earned, workshop):
        return false
    slimes[index]["level"] = level(index) + 1
    slimes[index]["energy"] = Rules.ENERGY_MAX
    slimes[index]["sleeping"] = false
    last_error = ""
    return true

func _pay(cost: int, progress: Node, run_earned: int,
        workshop: RefCounted) -> bool:
    if workshop.available(run_earned, progress.balance()) < cost:
        last_error = "Ganhe mais moedas nesta partida para a equipe."
        return false
    if not progress.spend_coins(cost):
        last_error = progress.last_error
        return false
    workshop.spent += cost
    workshop.purchases += 1
    return true

## Troca a cor do slime (gratis, na oficina). Devolve o novo indice.
func cycle_color(index: int) -> int:
    if index >= slimes.size():
        return 0
    var next := wrapi(color_index(index) + 1, 0, Rules.COLORS.size())
    if not allowed_colors.is_empty():
        var guard := 0
        while not allowed_colors.has(next) and guard < Rules.COLORS.size():
            next = wrapi(next + 1, 0, Rules.COLORS.size())
            guard += 1
    slimes[index]["color"] = next
    while saved_colors.size() <= index:
        saved_colors.append(saved_colors.size())
    saved_colors[index] = next
    return next

## Drena energia trabalhando; true se acabou de dormir.
func work(index: int, seconds: float, fever: bool) -> bool:
    if index >= slimes.size():
        return false
    var was := bool(slimes[index]["sleeping"])
    slimes[index]["energy"] = Rules.energy_after_work(
        float(slimes[index]["energy"]), seconds * drain_multiplier, fever)
    slimes[index]["sleeping"] = Rules.sleeping_after(was,
        float(slimes[index]["energy"]))
    return bool(slimes[index]["sleeping"]) and not was

## Dormir recarrega devagar; true se acordou sozinho descansando.
func rest(index: int, seconds: float) -> bool:
    if index >= slimes.size() or not bool(slimes[index]["sleeping"]):
        return false
    slimes[index]["energy"] = Rules.energy_after_sleep(
        float(slimes[index]["energy"]), seconds)
    slimes[index]["sleeping"] = Rules.sleeping_after(true,
        float(slimes[index]["energy"]))
    return not bool(slimes[index]["sleeping"])

func gain_all(amount: float) -> Array[int]:
    var woke: Array[int] = []
    for i in range(slimes.size()):
        var was := bool(slimes[i]["sleeping"])
        slimes[i]["energy"] = Rules.energy_after_gain(
            float(slimes[i]["energy"]), amount)
        slimes[i]["sleeping"] = Rules.sleeping_after(was,
            float(slimes[i]["energy"]))
        if was and not bool(slimes[i]["sleeping"]):
            woke.append(i)
    return woke

func on_solve() -> Array[int]:
    return gain_all(Rules.ENERGY_PER_SOLVE)

func on_coin() -> Array[int]:
    return gain_all(Rules.ENERGY_PER_COIN)

func on_weak_point() -> Array[int]:
    return gain_all(Rules.ENERGY_PER_WEAK)

func set_energy(index: int, value: float) -> void:
    if index >= slimes.size():
        return
    slimes[index]["energy"] = clampf(value, 0.0, Rules.ENERGY_MAX)
    slimes[index]["sleeping"] = Rules.sleeping_after(
        bool(slimes[index]["sleeping"]), float(slimes[index]["energy"]))
