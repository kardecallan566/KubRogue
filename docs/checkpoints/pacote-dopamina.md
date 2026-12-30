# Pacote Dopamina — a partida com festa

Branch local `dev/pacote-dopamina`, a partir da `main` (`9466ac4`).
Aprovado pelo K.A.D.E.C em 29/12/2026 depois de julgar o visual da
partida fraco e sem dopamina, com referência visual aprovada (cubos
glossy com bevel/brilho/sombra de contato, explosão com peças
coloridas e +32 gigante dourado, moedas voando, combo pegando fogo,
bordas em chamas no Fever). Sem push/PR/merge nesta entrega — o
patch vai pelo PC dele, como nas entregas anteriores.

**É pacote visual/sonoro, não balanceamento:** saves, economia,
regras, ondas, cartas e recompensas intactos. O saldo continua
vindo de um único `credit_cube` por cubo; a festa só comemora.

## Diagnóstico que guiou o pacote

- Cubos eram caixas com adesivo chapado (cores lavadas, sem brilho).
- Resolver era sumiço educado com confete tímido (anel + 9 pontos).
- Combo era um número numa pílula; a tela não reagia a nada.

## O que mudou

### Cubos premium (`scripts/visual/`, `scripts/c7/special_visuals.gd`)

- **Shader glossy compartilhado** (`cube_3x3.gd: gloss_material`):
  especular forte + roughness baixa (brilho de plástico), fresnel/rim
  colorido nas bordas do bevel e véu de luz no topo do adesivo. Um
  material por cor em cache estático (7 no total), reusado por todos
  os tamanhos 2×2/3×3/4×4/5×5.
- **Cores candy saturadas** (vermelho `#ff2e3e`, laranja `#ff7a1a`,
  amarelo `#ffd21f`, verde `#12d95e`, azul `#1e7bff`, branco puro),
  adesivo maior e mais espesso, bevel do cubinho bem mais generoso
  (raio 0,023 → 0,040 no 2×2/3×3; proporcional no 4×4/5×5) e corpo
  quase preto-azulado como **contorno grosso** entre adesivos.
- **Sombra de contato suave**: quad com gradiente radial gerado uma
  vez, legível no Jardim, na Oficina e no Crepúsculo (prints).
- **Variantes com presença**: corpo glossy tingido da cor do
  especial, halo grosso emissivo girando/pulsando, rótulo grande com
  contorno acima do topo real de cada tamanho, gema coroando, aura
  translúcida pulsante (maior no Dourado) e luz pontual suave da cor
  do especial (no máximo 4, um por cubo em tela). A Elite entrou no
  sistema — antes era o único especial sem visual próprio. Blindado:
  cúpula de escudo mais visível, aro emissivo e **3 pips acesos =
  cliques que faltam**, apagando a cada rachadura.

### Vida (`scripts/c12/game_stage.gd`)

- Idle respirando (escala/balanço/bob por cubo, dessincronizado),
  hover inclina e cresce ~7,5% com anel de alvo pulsando, clique
  **squash & stretch** (achata e estica em 0,30 s), giro de camada
  com **overshoot elástico** (`TRANS_BACK` no lugar do cúbico
  educado, nos dois motores de giro) e rastro do Dourado fugitivo
  mais denso (fantasmas a cada 55 ms com teto de 30 + faíscas
  douradas em tela).

### Resolver = explosão (`scripts/dopamina/`)

Camada nova de festa em tela (`juice_layer.gd`, primitivas 2D, sem
textura nova e sem nó por partícula) + regras puras testáveis
(`dopamine_rules.gd`):

- **Peças coloridas** (retângulos candy com brilho e contorno)
  voando com gravidade e arrasto, **faíscas-estrela**, **anel de
  choque** duplo e **flash** rápido. A festa escala com o valor do
  cubo (4 faixas) e com o combo: aprendiz ≈ 26 peças/5 moedas,
  Titã em combo alto ≈ 96 peças/12 moedas.
- **"+N" gigante dourado** (46–96 px Baloo ExtraBold, contorno
  grosso, nasce com overshoot elástico, sobe e some) + "+XP" menor.
- **Moedas em arco** (Bezier com rastro e giro) até a pílula, que
  **pula a cada chegada** enquanto o **contador anima** até o saldo
  já salvo (nunca mostra mais que o saldo; encaixa em ~0,4–0,8 s).
- **Micro hit-stop** de 22–87 ms conforme valor e configuração de
  tremor. O relógio da onda, o Fever e as mecânicas congelam junto
  pelo mesmo tempo: é freeze de tela, não de regra — o jogador não
  perde tempo de onda pela festa.

### Combo/Fever fogo

- Medidor de combo **pega fogo** por nível (faísca no combo 2–3,
  fogo no 4+/Fever, inferno no Fever com combo 8+): línguas de fogo
  procedurais em 3 camadas ao redor da pílula, número pulsando.
- **Fever acende as bordas** da tela com chamas animadas + vinheta
  quente pulsante, sincronizado com a camada de intensidade musical
  que já existia (Fever/últimos 10 s = total, chefe = média).
- Últimos 10 s: relógio pulsa e fica vermelho, vinheta de urgência
  aperta conforme o tempo acaba.

### Som (`scripts/c5/audio_director.gd`)

Sintetizado no diretor existente, caches próprios (os 20 SFX
clássicos intactos), volumes das configurações mandando (mudo de
efeitos cala tudo):

- **Pop de resolução sobe a escala pentatônica** com o combo
  (C5 → oitavas acima), com bend de pitch de casual game.
- **Explosão maior para cubo caro** (estalo curto → boom com rumble
  no Titã).
- **Tilintar de moeda** subindo pentatonicamente a cada moeda que
  pousa na pílula.

### Momentos

- Chefe/mini-chefe entra com **zoom leve** da câmera, tremor (se
  ligado) e **nome gigante elástico** ("⚔ TITÃ 5×5 ⚔" + subtítulo).
- Vitória: **chuva de confete** + moedas voando por cima do resumo
  (banner duplicado removido; o título do resumo já grita).
- Derrota: fundo escurece mais (dim azul profundo).
- Carta escolhida **voa para o HUD** com rastro de faíscas e pousa
  com pulso no painel de habilidades; oferta entra elástica.
- Banner de onda/evento com entrada elástica e leve rotação.
- Escudo quebrado vira mini-explosão com texto; ponto fraco e moeda
  da chuva ganham "+N" gigante e moedas em arco.

## Configurações e performance

- **Partículas reduzidas** corta a festa para 40% (mais que metade:
  peças, faíscas e moedas), apaga chamas animadas (borda estática
  antiga assume no Fever), sem zoom de chefe nem rastro do fugitivo.
- **Tremor desligado** (padrão): sem shake e hit-stop só micro
  (22–40 ms). Ligado: shake escalado por faixa e hit-stop 45–87 ms.
- **Tetos duros** na camada de festa: 240 peças, 180 faíscas, 30
  moedas, 10 textos (pool de Labels), 8 anéis, 3 cartas — spawn
  além do teto descarta o mais antigo; sem vazamento de nós. Sem
  festa nem fogo na tela, a camada nem redesenha.
- **Medido**: simulação de 600 passos com festa cheia nos tetos =
  0,405 ms/passo (teste unitário imprime). Picos simultâneos no
  estresse: 240/180/30 (os tetos). Frame time sob Xvfb (GL por
  software, sem GPU): cena base 129,9 ms/frame, com explosões
  contínuas + Fever 153,4 ms/frame — o gargalo é o renderizador de
  software da cena 3D inteira, não a festa; em GPU real as
  primitivas 2D são triviais, mas isso **não foi medido em Windows**
  e precisa do olho/playtest do K.A.D.E.C.

## Testes

- Novos: `tests/unit/test_dopamina.gd` (regras, contagens, texto,
  contador, pentatônica, hit-stop, tetos, performance simulada,
  áudio) e `tests/integration/test_dopamina_game.gd` (resolver de
  verdade explode, contador encaixa no saldo, Fever acende, chefe
  com nome gigante, carta voa, reduzido corta, vitória com confete).
  Registrados no CI (`.github/workflows/godot-c0.yml`, que também
  passou a rodar em `dev/pacote-**`).
- `tests/unit/test_c7_variants.gd`: a asserção antiga "boss
  untouched" virou o comportamento novo aprovado (elite/mestre/titã
  com presença especial).
- Suíte completa: **53 arquivos** (51 + 2 novos) — ver relatório da
  entrega para os números da rodada final. Cold-start sem `.godot/`
  limpo (boot sem erros) + import.

## Prints (1280×720, reais, via Xvfb)

Em `shots/dopamina/` (fora do repo, na pasta de análise):
`partida.png` (cubos premium), `explosao.png` (frame congelado da
resolução com peças/+80/moedas), `combo-fogo.png`, `fever.png`
(bordas acesas), `chefe.png` (nome gigante), `vitoria.png`, mais
`partida-oficina.png` e `partida-crepusculo.png` conferindo
brilho/sombra nas outras fases.

## Pendências e riscos honestos

- **Playtest visual do K.A.D.E.C pendente**: festa, brilho e fogo
  foram conferidos em prints, não jogando. Intensidade (peças,
  chamas, hit-stop) pode pedir ajuste fino pelo olho dele.
- Performance em Windows/GPU real não medida (só simulação + Xvfb
  software). Luzes pontuais dos especiais (até 4) são o custo novo
  mais relevante na cena 3D.
- Celular/touch continua fora (só Windows/mouse), como decidido.
- Balanceamento intocado de propósito; nada aqui prova diversão.
