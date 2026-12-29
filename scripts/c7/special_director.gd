extends "res://scripts/c3/roguelite_director.gd"
## Pacote 1: especiais nas 10 ondas. Dourado estreia na onda 2 (Fugitivo),
## Blindado na onda 3 (escudo), Mestre 4x4 na onda 4, Tita 5x5 na onda 8 e
## como chefe final da onda 10 junto da elite. Mini-chefe da onda 5: elite.
const SpecialWallet = preload("res://scripts/c7/special_wallet.gd")
const SPECIAL_WAVES := {
    1: {2:"golden"},
    2: {2:"armored", 5:"golden"},
    3: {3:"golden", 4:"armored", 6:"master4"},
    4: {2:"golden", 4:"armored", 7:"golden"},
    5: {2:"armored", 3:"golden", 5:"master4", 8:"golden"},
    6: {2:"armored", 3:"golden", 6:"master4", 7:"armored", 8:"golden"},
    7: {1:"armored", 3:"golden", 6:"master5", 7:"armored"},
    8: {2:"armored", 3:"golden", 5:"armored", 6:"master4", 8:"golden"},
    9: {2:"armored", 3:"golden", 6:"armored", 7:"golden"}
}
const KIND_INFO := {
    "apprentice": {"label":"Aprendiz", "depth_min":2, "depth_max":4, "coins":10, "xp":1},
    "reinforced": {"label":"Reforçado", "depth_min":5, "depth_max":8, "coins":18, "xp":2},
    "golden": {"label":"Dourado", "depth_min":3, "depth_max":5, "coins":32, "xp":2},
    "armored": {"label":"Blindado", "depth_min":8, "depth_max":11, "coins":30, "xp":3},
    "elite": {"label":"Elite 3×3", "depth_min":6, "depth_max":12, "coins":80, "xp":6},
    "master4": {"label":"Mestre 4×4×4", "depth_min":7, "depth_max":10, "coins":68, "xp":5},
    "master5": {"label":"Titã 5×5×5", "depth_min":9, "depth_max":13, "coins":110, "xp":8}
}

func _init(upgrades = null) -> void:
    super._init(upgrades)
    wallet = SpecialWallet.new()
    waves = C3_WAVES.duplicate(true)
    for wave_id in SPECIAL_WAVES:
        var definition: Dictionary = waves[int(wave_id)]
        var kinds: Array = definition["types"]
        var positions: Dictionary = SPECIAL_WAVES[wave_id]
        for slot in positions:
            kinds[int(slot)] = String(positions[slot])
    # Chefe final: Tita 5x5 entra aos 18s, elite 3x3 aos 45s; os dois
    # precisam ser resolvidos para vencer.
    boss_plan = {BOSS_WAVE: ["elite"], FINAL_WAVE: ["master5", "elite"]}

func variant_info(kind: String) -> Dictionary:
    return KIND_INFO.get(kind, KIND_INFO["apprentice"]).duplicate(true)

func scramble_depth(kind: String, actor_id: int, reduction: int = 0) -> int:
    var info: Dictionary = variant_info(kind)
    var lower: int = int(info["depth_min"])
    var upper: int = int(info["depth_max"])
    var span := upper - lower + 1
    var turns := lower + (actor_id % span)
    if kind == "reinforced" or kind == "armored" or kind == "master4" or kind == "master5":
        return maxi(2, turns - reduction)
    return turns
