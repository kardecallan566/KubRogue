# Refino visual/sonoro — árvore mágica, slimes, modal, dopamina e mixagem

Branch local `dev/refino-visual-sonoro`, empilhada sobre
`dev/pacote35-conquistas-arvore` (`9240860`). Pedido do K.A.D.E.C em
30/12/2026, com prioridade nova no meio do passe: a árvore de
progressão estava "muito fraca e horrível" — redesenho completo dela
entrou no topo, antes dos outros alvos. Sem push/PR/merge; patch
empilhado pelo PC dele, depois do patch do Pacote 3.5.

**Só apresentação, timing e mixagem:** regras, economia,
balanceamento e saves intactos. Partículas reduzidas e tremor
continuam mandando; tetos da `juice_layer` intactos.

## 1. Árvore de progressão redesenhada (prioridade)

Referência aprovada: árvore mágica pintada em tela cheia, tronco
grosso com raízes brilhantes, medalhões nos galhos com caminho de
luz dourada, lanternas, vaga-lumes, painel madeira/creme.

- **Fundo pintado novo** (`assets/arvore-magica.jpg`, 1600×900,
  ~612 KB): arte gerada limpa a partir do conceito — sem UI, sem
  nós, sem moldura — com tronco central e 4 galhos grandes bem
  posicionados. Lido dos bytes crus sem depender de import (mesmo
  padrão da hub) e incluído no `include_filter` do preset Windows.
- **Tela cheia de verdade**: saiu do modal creme; overlay próprio
  sobre a hub, pintura cobrindo 1280×720, título em pílula de
  madeira, saldo de Estrelas em pílula dourada, painel de detalhe
  madeira/creme no canto inferior direito (comprar suculento verde,
  reset discreto), VOLTAR no canto inferior esquerdo. Entrada com
  fade + painel assentando elástico.
- **16 medalhões embutidos nos galhos pintados** (Mão = galho alto
  à esquerda, Slimes = galho baixo, Economia = galho central,
  Fever = galho à direita; camada 1 no tronco, 4 na ponta): aro
  dourado em camadas, disco na cor do galho com luz de cima,
  comprado aceso com halo + selo ✓, comprável pulsando com anel,
  bloqueado cinza com cadeado desenhado, pílula de custo ★ sob o
  medalhão, rótulo do galho na ponta. Clique preciso (raio 52 px).
- **Caminho de luz dourada** ligando os nós comprados ao longo do
  galho (3 passadas + faíscas viajando), fio apagado guiando o
  resto do galho. **Ao comprar, uma luz viaja** do nó anterior até
  o novo com rastro e faíscas, depois o pulso expande e a festa da
  dopamina explode no nó (antes explodia no meio da tela).
- Folhas caindo e vaga-lumes respirando sobre a pintura
  (reduzidos com partículas reduzidas), nós respirando.

## 2. Slimes: gosma achatada, carinha de frente, kubo contido

Crítica registrada: bola translúcida, carinha de lado, kubo vazando.

- **Forma de pudim**: corpo achatado (1,18r × 0,80r) + saia de
  gosma espalhada no chão, shader com gradiente vertical, borda
  escurecida, streak especular e saturação reforçada — gosma
  saturada, não bola de vidro pastel.
- **Carinha de frente** no alto da gosma, inclinada para a câmera:
  olhos grandes com brilho, bochechas, boquinha aberta com
  linguinha; dormindo fecha os olhos e a boca, pronto abre mais.
- **Kubo contido — causa do vazamento achada**: o tween elástico
  do spawn restaurava `root.scale` para 1 mesmo depois de comido.
  Agora a escala é imposta todo tick pela camada dos slimes, com
  layout por quantidade (1 kubo grande = 0,98r, 2 = 0,80r,
  3 = 0,70r), pop de entrada e pulso quando pronto. Nunca vaza.
- **Animação elástica**: pulo com antecipação (agacha → estica no
  voo → achata na aterrissagem → recupera), engolida com esticada
  cômica e balanço, pronto com pulinho insistente chamando clique,
  dormir achatado (0,62) respirando com Zzz subindo e sumindo,
  sombra acompanhando o pulo.
- Barra de energia em pílula arredondada com borda (azul dormindo,
  vermelha abaixo de 25%), pips e "!" reposicionados para não
  ficarem sobre o corpo na câmera de cima.

## 3. Hub e modais

- **Modal de jogar sem scroll em 1280×720** (medido: conteúdo
  663 px = janela 663 px, mesmo com o resumo da árvore ativa):
  cards de fase mais baixos com arte panorâmica, mutadores
  compactos, cards de modo enxutos, subtítulo redundante fora.
  Fases, mutadores, modos e VOLTAR todos visíveis de uma vez.
- Transição suave de abertura de qualquer modal (fade + escala
  assentando com overshoot), celebração/coleção/árvore no mesmo
  idioma. Botão suculento ganhou estado desabilitado de verdade
  (comprar sem Estrelas não fica mais verde sobre cinza).

## 4. Dopamina

- Cubos: streak especular, saturação +22%, sombra inferior por
  normal — brilho de plástico premium mantendo o contorno grosso.
- Explosão: peças/faíscas nascem escalonadas (flash antecipa a
  festa), "+N" com overshoot mais vivo, rotação de assentamento e
  subida com easing; moedas com stagger um pouco maior e voo
  0,72 → 0,78 s.
- Chama de combo/Fever orgânica: língua curva em 4 camadas com
  balanço duplo e ponta afilada (antes: polígono de 5 pontos).
- Nome do chefe entra deslizando com overshoot e sai subindo com
  fade; toast de conquista sai deslizando para a direita.

## 5. Som e mixagem (29 SFX conferidos + pop/explosão/moeda)

Antes todos tocavam no mesmo ganho de voz: tap competia com
bomba e a moeda embolava em sequência. Agora ganho relativo por
SFX em dB (`SFX_GAIN_DB`, cobre os 29):

| Grupo | Ganho |
|---|---|
| UI (tap −7, turn −4, spawn −5, mutator −4, error −4) | sussurra |
| Moedas (coins −6, tilintar −7, star −5) | fundo |
| Slimes (glup −3, sino −2, contratar −1, bocejo −6) | presença |
| Recompensa (solved −2, pop −1, weak/split −2, level −2) | fala |
| Momento grande (victory/unlock/shield_break 0, bomb +1, explosão 0) | manda |

- **Ducking**: vitória/desbloqueio/conquista/bomba/explosão tier
  ≥1 abaixam a música −2,5 a −4 dB por 0,35–0,7 s, com ataque
  rápido e recuperação suave (~0,3 s).
- **8 vozes** (eram 6) com voz livre primeiro: moeda não rouba o
  pop. Asserção antiga "voice pool == 6" atualizada para 8 com
  justificativa (única asserção alterada do passe).
- **Identidade por fase**: Jardim ganhou passarinhos (sininho
  agudo a cada 4 compassos), Oficina bigorna no fim dos compassos
  pares + eco em oitava do lead, Crepúsculo coruja grave ao longe
  + brilho de vaga-lume. RMS dos temas segue normalizado
  (0,085/0,085/0,085), picos 0,594/0,606/0,460.
- Amostras antes/depois em `shots/refino/audio/` (mix de SFX-chave
  + trechos de 8 s dos 3 temas). Medido na mix: tap RMS
  0,040 → 0,018, moedas 0,052 → 0,024, glup 0,053 → 0,038,
  sino 0,064 → 0,051, desbloqueio/vitória intactos no topo.

## Testes

- Novos: `tests/unit/test_refino.gd` (curva de pulo, fundo
  1600×900, 16 nós dentro da tela sem sobreposição, tabela de
  ganhos cobrindo os 29 SFX, ducking abaixa/recupera, explosão
  escalonada) e `tests/integration/test_refino_game.gd` (modal sem
  scroll medido, árvore tela cheia, kubo contido mesmo forçando a
  escala do campo, gosma achatada). Registrados no CI
  (`dev/refino-**` nos gatilhos).
- Suíte completa: **61 arquivos** (59 + 2 novos), 61/61 verdes
  (a única falha inicial era a asserção do pool de vozes, ajustada
  acima). Cold-start sem `.godot/`: boot limpo, 0 erros; import ok.

## Prints (1280×720, reais, via Xvfb)

Em `shots/refino/` (fora do repo, na pasta de análise):
`arvore-antes.png`, `arvore-depois.png`, `arvore-compra.png` (luz
viajando), `slime-antes.png`, `slime-depois.png`,
`montando-depois.png` (3 kubos dentro), `modal-jogar-depois.png`,
`hub-depois.png`, `explosao-depois.png`, `fever-depois.png` e
`audio/` com as amostras antes/depois.

## Pendências e riscos honestos

- **Playtest do K.A.D.E.C pendente**: árvore, slimes, modal, festa
  e mixagem foram conferidos em prints/amostras, não jogando nem
  ouvindo no Windows dele. Intensidades (halo, ducking, ganhos)
  podem pedir ajuste fino pelo olho/ouvido dele.
- Os nós da árvore casam com os galhos desta arte específica;
  trocar o fundo exige remapear `NODE_SPOTS` em `tree_view.gd`.
- Performance: árvore redesenha todo frame (folhas/vaga-lumes/
  caminhos) — primitivas 2D triviais, mas não medido em GPU real.
- Celular/touch continua fora, como decidido.
