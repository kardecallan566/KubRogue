# Visual v2 — slimes sprite + árvore de habilidades (30/12/2026)

Correção aprovada pelo K.A.D.E.C depois de julgar os slimes do
refino "muito esquisitos" (corpo 3D achatado visto de cima) e a
árvore com imagem de fundo sem sentido ("aqui é ser tipo árvore
de habilidades"). Branch `dev/visual-v2-slimes-arvore` empilhada
sobre `dev/refino-visual-sonoro`. Só apresentação: regras,
economia, balanceamento e saves intactos.

## Slimes: personagem sprite de frente

- Arte base gerada no padrão do conceito aprovado (cúpula
  gelatinosa translúcida, olhos grandes com brilho, bochechas,
  boquinha, bolhas), acordado e dormindo (olhos fechados,
  achatado), fundo branco removido por flood-fill com franja suave.
- **10 cores** derivadas por rotação de matiz preservando
  olhos/bochechas/boca/brilhos: `assets/slimes/slime-N.png` e
  `slime-sleep-N.png` (384px, ~487 KB no total), bytes crus sem
  import, no `include_filter` do preset Windows. Tingir o sprite
  em runtime degradaria a arte; variante por cor não degrada.
- Em campo: `Sprite3D` billboard sempre de frente para a câmera,
  squash & stretch no pulo (curva com antecipação do refino),
  vira para o lado do movimento, engolida com esticada, pronto
  pulando com "!" e brilho, dormindo com Zzz, comemora, sombra de
  contato no chão, barra de energia e pips acima da cabeça.
- Kubo real continua montando na barriga, contido e abaixo da
  carinha (layout por quantidade: 1/2/3 kubos), visível através
  do alpha do sprite. Tamanho por nível e capacidade intactos.

## Árvore: grafo de habilidades

- Sai a foto de tronco (`assets/arvore-magica.jpg` removida do
  repo e do preset). Entra o grafo do conceito aprovado: fundo
  escuro teal discreto com vinheta, folhas-silhueta nas bordas e
  vaga-lumes; nó raiz (broto) embaixo no centro; 4 caminhos
  curvos coloridos (Mão laranja, Slimes verde, Economia dourado,
  Fever vermelho) subindo em 4 camadas em leque aberto desde a
  camada 1, sem nós se sobrepondo nem invadindo o painel.
- Nós circulares grandes com ícone, linhas de luz conectando
  (acesas com faíscas viajando no trecho comprado, apagadas no
  bloqueado), comprado com halo e ✓, próximo comprável pulsando,
  bloqueado cinza com cadeado desenhado, custo ★ em pílula,
  nome do galho no topo de cada caminho, selecionado com anel.
- Painel de detalhe lateral escuro combinando (ícone/nome/efeito/
  custo, botão comprar suculento, reset discreto), saldo de
  Estrelas no topo, voltar claro. Ao comprar, luz viaja pelo
  caminho até o nó e o pulso expande nele.

## Testes

- Novos `test_visual_v2` (20 sprites carregam com transparência,
  cores distintas, geometria do grafo) e `test_visual_v2_game`
  (grafo abre na hub, sprite billboard troca de cor e dorme de
  olhos fechados na cena real), registrados no CI com
  `dev/visual-**`.
- Asserções de apresentação atualizadas com justificativa:
  corpo 3D com shader → sprite billboard (ajudantes/refino);
  fundo pintado 1600×900 → geometria do grafo (refino unit).
- Prints conferidos contra os conceitos em
  `shots/visual-v2/`: `arvore-grafo.png`, `arvore-compra.png`,
  `slimes-campo.png`, `montando-barriga.png`, `dormindo.png`.

## Pendências honestas

- Playtest do K.A.D.E.C pendente: tamanho dos slimes em campo e
  legibilidade do kubo na barriga são julgamento pelo olho dele
  jogando, não só nos prints.
- Sprite é arte 2D billboard: em ângulos extremos de câmera
  (celular/touch futuro) pode pedir revisão de escala.
