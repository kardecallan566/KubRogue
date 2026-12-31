extends Control
## Original, vector-drawn badges for all fourteen run skills (C3 + Pacote 2).
## No asset imports; scales clearly with Godot Compatibility renderer.
const INK := Color("#24463f")
const CATEGORIES := {
    "pulso_agil":"#64b7ec", "dedo_certeiro":"#58c5a7",
    "luva_magnetica":"#ab91e5", "bolsa_encantada":"#efbc56",
    "ritmo_mestre":"#f2a17c", "folego_extra":"#7db5eb",
    "olhar_cubista":"#89bae3", "mao_paciente":"#71ccab",
    "chuva_moedas":"#5ec8d8", "mao_dupla":"#e76f51",
    "congelar_tempo":"#48cae4", "cubo_bomba":"#7b2cbf",
    "ima_cubos":"#ef476f", "espelho_magico":"#f15bb5",
    # Pacote 3: cartas da trilha de desbloqueios.
    "fome_slime":"#3fe06a", "combo_eterno":"#ff8a3d",
    "bolso_fundo":"#d9a441"
}
var skill_id := "pulso_agil"

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    custom_minimum_size = Vector2(58, 58)

func set_skill(id: String) -> void:
    skill_id = id
    queue_redraw()

func _line(a: Vector2, b: Vector2, width: float = 3.0, color: Color = INK) -> void:
    draw_line(a, b, color, width, true)

func _poly(points: Array, fill: Color, edge: Color = INK) -> void:
    var poly := PackedVector2Array(points)
    draw_colored_polygon(poly, fill)
    var closed := poly.duplicate()
    closed.append(poly[0])
    draw_polyline(closed, edge, 2.7, true)

func _draw() -> void:
    if size.x <= 0 or size.y <= 0:
        return
    draw_set_transform(Vector2.ZERO, 0.0, Vector2(size.x / 64.0, size.y / 64.0))
    var base := Color(String(CATEGORIES.get(skill_id, "#92c4ad")))
    draw_circle(Vector2(32, 34), 27, Color("#2e4b47", 0.17))
    draw_circle(Vector2(32, 30), 27, base.darkened(0.17))
    draw_circle(Vector2(31, 28), 25, base)
    draw_circle(Vector2(20, 14), 10, Color("#ffffff", 0.18))
    match skill_id:
        "pulso_agil":
            _poly([Vector2(34,9),Vector2(20,34),Vector2(30,34),Vector2(26,53),
                Vector2(48,26),Vector2(35,26)],Color("#fff6ce"))
            _line(Vector2(11,28),Vector2(19,28),2.5)
            _line(Vector2(10,37),Vector2(18,37),2.5)
        "dedo_certeiro":
            draw_arc(Vector2(32,29),17,0,TAU,40,INK,3,true)
            draw_arc(Vector2(32,29),8,0,TAU,32,Color.WHITE,3,true)
            _line(Vector2(32,8),Vector2(32,20))
            _line(Vector2(32,38),Vector2(32,51))
            _line(Vector2(12,29),Vector2(24,29))
            _line(Vector2(41,29),Vector2(52,29))
            draw_circle(Vector2(32,29),4,INK)
        "luva_magnetica":
            _poly([Vector2(18,13),Vector2(26,13),Vector2(26,33),Vector2(30,39),
                Vector2(36,39),Vector2(39,33),Vector2(39,13),Vector2(47,13),
                Vector2(47,35),Vector2(42,45),Vector2(33,49),Vector2(24,46),
                Vector2(18,36)],Color("#f1f6ff"))
            _line(Vector2(18,23),Vector2(26,23),4,Color("#e36f68"))
            _line(Vector2(39,23),Vector2(47,23),4,Color("#e36f68"))
        "bolsa_encantada":
            _poly([Vector2(23,15),Vector2(40,15),Vector2(37,22),Vector2(46,33),
                Vector2(43,48),Vector2(20,48),Vector2(17,34),Vector2(26,22)],Color("#ffe79b"))
            _line(Vector2(24,23),Vector2(39,23),3.4)
            draw_arc(Vector2(32,36),7,0,TAU,24,INK,2.4,true)
            _line(Vector2(32,28),Vector2(32,44),2.4)
        "ritmo_mestre":
            for i in range(3):
                var x := 14.0 + float(i)*13.0
                _poly([Vector2(x,26),Vector2(x+10,26),Vector2(x+10,37),
                    Vector2(x,37)],Color("#fff2c7"))
            _line(Vector2(12,44),Vector2(51,44),3.2)
            _line(Vector2(21,15),Vector2(26,21),2)
            _line(Vector2(31,12),Vector2(31,20),2)
            _line(Vector2(42,15),Vector2(37,21),2)
        "folego_extra":
            draw_circle(Vector2(32,32),19,Color("#f9fdff"))
            draw_arc(Vector2(32,32),19,0,TAU,40,INK,3,true)
            _line(Vector2(32,32),Vector2(32,20),3.2)
            _line(Vector2(32,32),Vector2(43,36),3.2)
            draw_circle(Vector2(32,32),3.5,INK)
            _line(Vector2(25,10),Vector2(40,10),3)
        "olhar_cubista":
            _poly([Vector2(11,31),Vector2(20,20),Vector2(32,17),Vector2(45,22),
                Vector2(53,31),Vector2(43,41),Vector2(31,45),Vector2(19,41)],Color("#f8ffff"))
            draw_circle(Vector2(32,31),10,Color("#78b9dd"))
            draw_circle(Vector2(32,31),5,INK)
            draw_circle(Vector2(29,28),2.5,Color.WHITE)
        "mao_paciente":
            _poly([Vector2(32,11),Vector2(49,19),Vector2(47,39),
                Vector2(32,51),Vector2(17,39),Vector2(15,19)],Color("#e6fff0"))
            _line(Vector2(32,23),Vector2(32,41),5,Color("#328d65"))
            _line(Vector2(23,32),Vector2(41,32),5,Color("#328d65"))
        "chuva_moedas":
            # Nuvem com moedas douradas caindo.
            draw_circle(Vector2(24,24),10,Color("#ffffff"))
            draw_circle(Vector2(36,20),12,Color("#ffffff"))
            draw_circle(Vector2(45,26),8,Color("#ffffff"))
            _poly([Vector2(15,25),Vector2(52,25),Vector2(52,33),Vector2(15,33)],
                Color("#ffffff"))
            for coin_pos in [Vector2(20,44),Vector2(33,50),Vector2(45,43)]:
                draw_circle(coin_pos,6,Color("#ffc93f"))
                draw_arc(coin_pos,6,0,TAU,24,INK,2.2,true)
                _line(coin_pos+Vector2(0,-3),coin_pos+Vector2(0,3),2.2)
        "mao_dupla":
            # Duas setas circulares: seu giro + o giro gratis do vizinho.
            draw_arc(Vector2(32,31),16,-2.4,0.9,36,Color("#fff3e2"),6,true)
            draw_arc(Vector2(32,31),16,0.75,3.9,36,INK,6,true)
            _poly([Vector2(49,38),Vector2(39,40),Vector2(45,29)],Color("#fff3e2"))
            _poly([Vector2(15,24),Vector2(25,22),Vector2(19,33)],INK)
            draw_circle(Vector2(32,31),5,Color("#ffe9a8"))
            draw_arc(Vector2(32,31),5,0,TAU,20,INK,2.2,true)
        "congelar_tempo":
            # Relogio de gelo com floco de neve no centro.
            draw_circle(Vector2(32,33),19,Color("#eafcff"))
            draw_arc(Vector2(32,33),19,0,TAU,40,INK,3,true)
            for spoke in range(3):
                var dir := Vector2.from_angle(float(spoke)*PI/3.0)
                _line(Vector2(32,33)-dir*12,Vector2(32,33)+dir*12,3.4,
                    Color("#0096c7"))
            draw_circle(Vector2(32,33),3.5,INK)
            _line(Vector2(25,10),Vector2(40,10),3)
            _line(Vector2(14,18),Vector2(18,22),2.4,Color.WHITE)
            _line(Vector2(50,18),Vector2(46,22),2.4,Color.WHITE)
        "cubo_bomba":
            # Bomba redonda com pavio aceso e faiscas.
            draw_circle(Vector2(30,38),17,Color("#2b2440"))
            draw_arc(Vector2(30,38),17,0,TAU,40,INK,3,true)
            draw_circle(Vector2(24,32),5,Color("#ffffff",0.35))
            _poly([Vector2(36,24),Vector2(44,20),Vector2(47,26),Vector2(39,29)],
                Color("#8d99ae"))
            _line(Vector2(44,21),Vector2(49,14),3,Color("#6b4f2a"))
            for spark_dir in [Vector2(0,-1),Vector2(0.8,-0.6),Vector2(-0.8,-0.6),
                    Vector2(1,0.2),Vector2(-1,0.2)]:
                _line(Vector2(50,13)+spark_dir*3,Vector2(50,13)+spark_dir*8,
                    2.6,Color("#ffd23f"))
            draw_circle(Vector2(50,13),3.4,Color("#ff9d2e"))
        "ima_cubos":
            # Ima em ferradura puxando cubinhos.
            draw_arc(Vector2(32,30),15,PI,TAU,36,Color("#e63946"),11,true)
            _line(Vector2(17,30),Vector2(17,42),11,Color("#e63946"))
            _line(Vector2(47,30),Vector2(47,42),11,Color("#e63946"))
            _line(Vector2(17,42),Vector2(17,49),11,Color("#f1faee"))
            _line(Vector2(47,42),Vector2(47,49),11,Color("#f1faee"))
            for cube_pos in [Vector2(24,53),Vector2(40,53)]:
                _poly([cube_pos+Vector2(-4,-4),cube_pos+Vector2(4,-4),
                    cube_pos+Vector2(4,4),cube_pos+Vector2(-4,4)],
                    Color("#ffd23f"))
        "espelho_magico":
            # Espelho oval com cabo e brilhos magicos.
            var oval: Array = []
            var inner: Array = []
            for step in range(28):
                var angle := TAU*float(step)/28.0
                oval.append(Vector2(32,27)+Vector2(cos(angle)*15,sin(angle)*19))
                inner.append(Vector2(32,27)+Vector2(cos(angle)*11,sin(angle)*15))
            _poly(oval,Color("#ffe5f4"))
            var inner_closed := PackedVector2Array(inner)
            inner_closed.append(inner[0])
            draw_polyline(inner_closed,Color("#f15bb5"),2.4,true)
            _line(Vector2(26,35),Vector2(37,17),4,Color("#ffffff",0.75))
            _poly([Vector2(28,45),Vector2(36,45),Vector2(35,55),Vector2(29,55)],
                Color("#9d4edd"))
            for star in [Vector2(13,16),Vector2(52,22),Vector2(48,44)]:
                _line(star+Vector2(0,-5),star+Vector2(0,5),2.4,Color("#ffe9a8"))
                _line(star+Vector2(-5,0),star+Vector2(5,0),2.4,Color("#ffe9a8"))
        "fome_slime":
            # Slime gelatinoso com kubinho dentro e boca aberta.
            var blob: Array = []
            for step in range(24):
                var blob_angle := PI * float(step) / 23.0
                blob.append(Vector2(32, 46) + Vector2(
                    cos(blob_angle) * 19, -sin(blob_angle) * 24))
            _poly(blob, Color("#7df0a0", 0.85))
            _poly([Vector2(25,34),Vector2(39,34),Vector2(39,46),
                Vector2(25,46)], Color("#ffd23f"))
            _line(Vector2(32,34), Vector2(32,46), 2.2)
            _line(Vector2(25,40), Vector2(39,40), 2.2)
            draw_circle(Vector2(24,28), 3.2, INK)
            draw_circle(Vector2(40,28), 3.2, INK)
            draw_arc(Vector2(32,31), 6, 0.15*PI, 0.85*PI, 16, INK, 2.6, true)
        "combo_eterno":
            # Infinito em chamas do combo que nao acaba.
            draw_arc(Vector2(22,32), 10, 0, TAU, 32, Color("#ff6b35"), 5, true)
            draw_arc(Vector2(42,32), 10, 0, TAU, 32, Color("#ffb703"), 5, true)
            for flame in [Vector2(22,16), Vector2(42,16), Vector2(32,20)]:
                _poly([flame+Vector2(-4,6), flame+Vector2(0,-7),
                    flame+Vector2(4,6)], Color("#ff9d2e"))
        "bolso_fundo":
            # Bolso fundo com moedas saindo.
            _poly([Vector2(18,24),Vector2(46,24),Vector2(42,52),
                Vector2(22,52)], Color("#8a5a2b"))
            _poly([Vector2(18,24),Vector2(46,24),Vector2(44,34),
                Vector2(20,34)], Color("#a9713a"))
            for coin_pos in [Vector2(26,17), Vector2(38,14)]:
                draw_circle(coin_pos, 6.5, Color("#ffd23f"))
                draw_arc(coin_pos, 6.5, 0, TAU, 24, Color("#b8860b"), 2, true)
                draw_circle(coin_pos, 2.2, Color("#fff3b0"))
    draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)
