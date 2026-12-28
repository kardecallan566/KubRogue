extends SceneTree
## Fases visuais: catálogo, seleção, modificadores e fundos JPG crus.
const PhaseCatalog = preload("res://scripts/fases/phase_catalog.gd")
const Workshop = preload("res://scripts/c8/workshop.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, msg: String) -> void:
    if not ok:
        failures += 1
        push_error("FASES FAIL: " + msg)

func _run() -> void:
    var phases: Array = PhaseCatalog.all()
    check(phases.size() == 3, "three phases exist")
    check(String(phases[0]["id"]) == "jardim"
        and String(phases[1]["id"]) == "oficina"
        and String(phases[2]["id"]) == "crepusculo",
        "phase order is Jardim, Oficina, Crepusculo")
    check(PhaseCatalog.select("oficina"), "select oficina")
    check(PhaseCatalog.selected_id == "oficina"
        and String(PhaseCatalog.selected()["name"]) == "Oficina Arcade",
        "selection sticks")
    check(not PhaseCatalog.select("inexistente")
        and PhaseCatalog.selected_id == "oficina",
        "invalid phase does not change selection")
    # Modificadores declarados nos cards.
    check(PhaseCatalog.coin_bonus("jardim") == 0.0
        and PhaseCatalog.wave_time_delta("jardim") == 0.0
        and PhaseCatalog.workshop_discount("jardim") == 0.0,
        "Jardim is balanced, current rules")
    check(absf(PhaseCatalog.workshop_discount("oficina") - 0.20) < 0.0001,
        "Oficina workshop discount is 20%")
    check(PhaseCatalog.discounted_price(55, "oficina") == 44
        and PhaseCatalog.discounted_price(80, "oficina") == 64
        and PhaseCatalog.discounted_price(80, "oficina") == 64
        and PhaseCatalog.discounted_price(70, "oficina") == 56,
        "Oficina discounted catalog prices")
    check(PhaseCatalog.discounted_price(55, "jardim") == 55
        and PhaseCatalog.discounted_price(-1, "oficina") == -1,
        "no discount outside Oficina, max rank sentinel kept")
    check(absf(PhaseCatalog.coin_bonus("crepusculo") - 0.15) < 0.0001
        and PhaseCatalog.wave_time_delta("crepusculo") == -5.0,
        "Crepusculo is +15% coins and -5s per wave")
    # A Oficina real cobra o preço com desconto, sem mudar o catálogo.
    var shop := Workshop.new()
    check(shop.price("tempo") == 55, "workshop base price unchanged")
    shop.discount_rate = PhaseCatalog.workshop_discount("oficina")
    check(shop.price("tempo") == 44 and shop.price("lucro") == 64,
        "workshop charges Oficina prices")
    shop.discount_rate = 0.0
    check(shop.price("tempo") == 55, "discount removal restores base price")
    # Fundos carregam dos bytes crus, sem import metadata.
    for phase in phases:
        var texture: Texture2D = PhaseCatalog.texture_for(String(phase["id"]))
        check(texture != null, "background loads for " + String(phase["id"]))
        if texture != null:
            check(texture.get_width() == 1600 and texture.get_height() == 900,
                "background is 1600x900 for " + String(phase["id"]))
    PhaseCatalog.select("jardim")
    print("KubRogue fases unit: %d failures" % failures)
    quit(0 if failures == 0 else 1)
