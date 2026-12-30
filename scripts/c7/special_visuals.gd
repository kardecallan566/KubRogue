extends RefCounted
## C7 optional cosmetic differences. Sticker colors stay untouched.
## Pacote Dopamina: presenca maior — corpo glossy tingido, halo
## grosso brilhante, rotulo grande com contorno, gema coroando,
## aura pulsante no Dourado (animada pela partida) e luz pontual
## suave nos especiais para o brilho especular responder.
const CubeVisual = preload("res://scripts/visual/cube_3x3.gd")
const FEATURES := {
    "golden": {
        "body": Color("#8a5a10"), "edge": Color("#ffe27a"),
        "ring": Color("#ffd23f"), "title": "✦ DOURADO",
        "glow": Color("#ffc75f")
    },
    "armored": {
        "body": Color("#352d55"), "edge": Color("#cdb8ff"),
        "ring": Color("#b79cff"), "title": "◆ BLINDADO",
        "glow": Color("#ab89eb")
    },
    "elite": {
        "body": Color("#3d1650"), "edge": Color("#f0b3ff"),
        "ring": Color("#e07bff"), "title": "✦ ELITE 3×3",
        "glow": Color("#c95cff")
    },
    "master4": {
        "body": Color("#123c52"), "edge": Color("#a5ecff"),
        "ring": Color("#63d8f5"), "title": "✦ MESTRE 4×4",
        "glow": Color("#63c9f0")
    },
    "master5": {
        "body": Color("#2c1e4d"), "edge": Color("#ffc2e4"),
        "ring": Color("#ff8fd0"), "title": "✧ TITÃ 5×5",
        "glow": Color("#e7a2e4")
    }
}

static func is_special(kind: String) -> bool:
    return FEATURES.has(kind)

static func apply(actor_root: Node3D, cube, kind: String) -> Node3D:
    if not FEATURES.has(kind):
        return null
    var entry: Dictionary = FEATURES[kind]
    var big := kind in ["elite", "master4", "master5"]
    # Corpo glossy tingido: o contorno entre adesivos vira a cor do
    # especial, com rim forte para ler de longe nas 3 fases.
    var body_mat: ShaderMaterial = CubeVisual.gloss_material(
        entry["body"], 0.95, 0.65, 0.22)
    for body in cube.body_nodes:
        body.material_override = body_mat
    var decorations := Node3D.new()
    decorations.name = "SpecialEffects_%s" % kind
    actor_root.add_child(decorations)

    var ring := MeshInstance3D.new()
    ring.name = "SpecialHalo"
    var torus := TorusMesh.new()
    torus.inner_radius = 1.06 if kind == "master5" else (1.0 if big else 0.96)
    torus.outer_radius = torus.inner_radius + (0.13 if big else 0.10)
    torus.rings = 40
    torus.ring_segments = 10
    ring.mesh = torus
    ring.position.y = 0.075
    var ring_material := StandardMaterial3D.new()
    ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    ring_material.albedo_color = entry["ring"]
    ring_material.emission_enabled = true
    ring_material.emission = entry["glow"]
    ring_material.emission_energy_multiplier = 0.85
    ring.material_override = ring_material
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    decorations.add_child(ring)

    # Aura pulsante: esfera translucida que a partida faz respirar
    # (escala/alfa). Dourado ganha a maior; elite/mestre/tita uma
    # versao discreta da cor deles.
    var aura := MeshInstance3D.new()
    aura.name = "SpecialAura"
    var aura_mesh := SphereMesh.new()
    aura_mesh.radius = 1.02 if kind == "golden" else 1.12
    aura_mesh.height = aura_mesh.radius * 2.0
    aura_mesh.radial_segments = 24
    aura_mesh.rings = 12
    aura.mesh = aura_mesh
    var aura_material := StandardMaterial3D.new()
    aura_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    aura_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var aura_color: Color = entry["glow"]
    aura_color.a = 0.20 if kind == "golden" else 0.10
    aura_material.albedo_color = aura_color
    aura_material.emission_enabled = true
    aura_material.emission = entry["glow"]
    aura_material.emission_energy_multiplier = 0.7
    aura.material_override = aura_material
    aura.position.y = 0.78
    aura.scale = Vector3(1.0, 0.86, 1.0)
    aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    decorations.add_child(aura)

    var sign := Label3D.new()
    sign.name = "SpecialLabel"
    sign.text = String(entry["title"])
    sign.font_size = 32 if big else 29
    sign.pixel_size = 0.0085
    # Acima do topo real de cada tamanho (2x2 ~1.1, elite ~1.5,
    # mestre ~2.0, tita ~2.1) e um pouco para tras na tela.
    var label_y := 2.72 if kind == "master5" else (2.52 if kind == "master4"
        else (2.08 if kind == "elite" else 1.78))
    sign.position = Vector3(0, label_y, -0.42)
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    sign.modulate = entry["edge"]
    sign.outline_modulate = Color("#140f24")
    sign.outline_size = 10
    decorations.add_child(sign)

    var top := MeshInstance3D.new()
    top.name = "SpecialGem"
    var mesh := SphereMesh.new()
    mesh.radius = 0.125 if big else 0.105
    mesh.height = mesh.radius * 1.9
    top.mesh = mesh
    top.position = Vector3(0, label_y + 0.66, -0.58)
    top.material_override = ring_material
    top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    decorations.add_child(top)

    # Luz pontual suave da cor do especial: faz o especular dos
    # adesivos vizinhos responder e marca presenca no campo.
    # No maximo 4 cubos em tela, entao no maximo 4 luzes pontuais.
    var light := OmniLight3D.new()
    light.name = "SpecialLight"
    light.light_color = entry["glow"]
    light.light_energy = 0.55 if kind == "golden" else 0.4
    light.omni_range = 2.6
    light.position = Vector3(0, 1.5, 0)
    light.shadow_enabled = false
    decorations.add_child(light)
    return decorations
