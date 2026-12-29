extends SceneTree
## Hub "Jardim ensolarado" (Conceito A): fundo pintado cru, logo,
## botões suculentos, pílulas com dados reais e fluxos intactos.
const Hub = preload("res://scripts/c13/hub_stage.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, msg: String) -> void:
    if not ok:
        failures += 1
        push_error("HUB JARDIM FAIL: " + msg)

func _run() -> void:
    # Fundo existe e carrega dos bytes crus, sem import metadata.
    var bytes := FileAccess.get_file_as_bytes("res://assets/hub-jardim.jpg")
    check(not bytes.is_empty(), "hub background file exists")
    var image := Image.new()
    check(image.load_jpg_from_buffer(bytes) == OK, "hub background decodes raw")
    check(image.get_size() == Vector2i(1600, 900), "hub background is 1600x900")
    var hub: Hub = Hub.new()
    get_root().add_child(hub)
    await process_frame
    var bg := hub.find_child("HubGardenBackground", true, false) as TextureRect
    check(bg != null and bg.texture != null, "painted background on screen")
    check(hub.find_child("HeroTitle", true, false) != null, "logo exists")
    check(hub.logo_letters.size() == 8, "logo has 8 animated letters")
    var cubes := 0
    for node in get_nodes_in_group("hub_floating_cube"):
        cubes += 1
    check(cubes == 4, "four floating cubes decorate the hub")
    var sparkles := hub.find_child("HubSparkles", true, false)
    check(sparkles != null and int(sparkles.amount) > 0, "sparkle field active")
    var actions := hub.find_child("PrimaryActions", true, false)
    check(actions != null and actions.get_child_count() == 4,
        "main menu retains exactly four actions")
    check(hub.play_button != null and hub.play_button.text == "JOGAR",
        "play button present")
    check(hub.wallet_label.text.contains("MOEDAS")
        and hub.wallet_label.text.contains(str(hub.session.balance())),
        "wallet pill shows the real balance")
    check(hub.daily_label.text.contains("DESAFIO")
        and hub.daily_label.text.contains(hub.challenge.utc_day()),
        "daily card shows today's real challenge")
    check(hub.collection_label.text.contains("/ 7"),
        "collection progress shown on daily card")
    check(hub.records_label.text.contains("Onda")
        and hub.records_label.text.contains("Combo"),
        "records pill shows real records")
    # Fluxos: JOGAR abre seleção de fase/modo sobre o fundo novo.
    hub.play_button.pressed.emit()
    await process_frame
    check(hub.dialog_center.visible, "play opens the phase/mode modal")
    check(hub.dialog_box.find_child("PhaseCards", true, false) != null,
        "phase cards inside the modal")
    check(hub.dialog_box.find_child("ModeCards", true, false) != null,
        "mode cards inside the modal")
    hub._close_modal()
    var bestiary := hub.find_child("BestiaryButton", true, false) as Button
    check(bestiary != null, "bestiary button present")
    bestiary.pressed.emit()
    await process_frame
    check(hub.dialog_center.visible
        and hub.dialog_box.find_child("SpeciesGallery", true, false) != null,
        "bestiary opens from the new hub")
    hub._close_modal()
    var settings := hub.find_child("SettingsButton", true, false) as Button
    check(settings != null, "settings button present")
    settings.pressed.emit()
    await process_frame
    check(hub.dialog_center.visible, "settings opens from the new hub")
    hub._close_modal()
    check(hub.find_child("DailyPlayButton", true, false) != null,
        "daily card has its own play button")
    check(hub.find_child("ExitButton", true, false) != null,
        "exit button present")
    hub.queue_free()
    await process_frame
    print("KubRogue hub jardim: %d failures" % failures)
    quit(0 if failures == 0 else 1)
