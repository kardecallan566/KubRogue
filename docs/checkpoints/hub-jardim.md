# Hub — Jardim ensolarado (Conceito A)

Branch local `dev/hub-jardim`, a partir da `main` (`37ff75a`, Pacote 2
integrado). Aprovado pelo K.A.D.E.C em 29/12/2026 a partir de dois
conceitos renderizados; ele escolheu o Conceito A. Sem push/PR/merge
nesta entrega — o fundo é binário, então o push vai via patch pelo PC
dele, como nas entregas anteriores.

## Problema

A tela inicial era um cartão creme estreito no meio de um fundo verde
chapado, com estatísticas em texto corrido e botões simples: parecia
formulário, não jogo.

## O que mudou

- **Fundo pintado em tela cheia**: jardim ensolarado com caminho de
  pedras, arco de flores e montanhas (`assets/hub-jardim.jpg`,
  1600×900), lido dos bytes crus sem depender de import — mesmo
  padrão dos fundos de fase. Vinheta radial suave por cima para
  legibilidade. Incluído no `include_filter` do preset Windows.
- **Logo KUBROGUE** grande no topo-centro: letras individuais em
  Baloo 2 ExtraBold, creme→dourado, contorno verde grosso, sombra,
  leve arco e balanço animado letra a letra. Faixa dourada de
  subtítulo "JARDIM DOS CUBOS · ROGUELITE".
- **Cubos flutuantes**: 4 cubos isométricos vetoriais desenhados no
  código (`scripts/fases/hub_widgets.gd`), quicando e girando devagar
  nas laterais, com brilhinhos. Pólen/brilhos subindo pela tela
  inteira, respeitando a configuração de partículas reduzidas
  (46 → 12).
- **Botões suculentos**: JOGAR dourado grande pulsando, BESTIÁRIO
  verde-azulado, CONFIGURAÇÕES azul, SAIR menor e discreto abaixo.
  Borda grossa, brilho superior de vidro, sombra, ícone vetorial em
  círculo (play/livro/engrenagem/X), hover cresce com tween, clique
  afunda, som de UI existente.
- **Informações reais, sem parede de texto**: pílula de moedas com
  moeda desenhada no topo direito (saldo real), pílula de recordes
  no topo esquerdo (onda/cubos/combo reais), card do Desafio do Dia
  no canto inferior esquerdo (data, melhor onda, tentativas e
  progresso do bestiário reais, com botão que entra direto no
  desafio) e selo "10 ONDAS · 2 ATOS · EVENTOS · CHEFES" no canto
  inferior direito. Erros de save aparecem como aviso discreto só
  quando existem.
- **Fluxos intactos**: JOGAR abre a seleção de fase/modo, bestiário,
  configurações, tutorial e sair funcionam como antes; modais mantêm
  o estilo clássico e abrem legíveis sobre o fundo novo. Saves sem
  nenhuma alteração.

## Testes

- Novo `tests/integration/test_hub_jardim.gd` registrado no CI:
  fundo cru 1600×900, logo de 8 letras, 4 cubos flutuantes, brilhos,
  4 ações, pílulas com dados reais e fluxos (jogar/bestiário/
  configurações) abrindo os modais.
- Suíte completa e cold-start sem `.godot/`: ver relatório da
  entrega.
- Prints conferidos em 1280×720 e 844×390 (escala sem cortar) e a
  seleção de fases sobre o fundo novo.

## Pendências

- Julgamento visual do K.A.D.E.C pelos prints → patch + push pelo PC
  dele → PR.
- Pacote 3 (desbloqueios progressivos + mutadores) e celular/touch
  seguem na fila, nesta ordem combinada.
