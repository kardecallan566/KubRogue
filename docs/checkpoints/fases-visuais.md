# Fases visuais — Jardim, Oficina e Crepúsculo

**Branch:** `dev/fases-visuais` (local, sem merge até avaliação visual) · **Godot:** 4.7.2

## O que é

Os três conceitos aprovados viraram fases jogáveis, todas liberadas nesta
versão de teste (desbloqueio progressivo fica para depois):

- **Fase 1 · Jardim Vivo** — gramado ensolarado; equilibrada, regras atuais.
- **Fase 2 · Oficina Arcade** — mesa de madeira e feltro; itens da Oficina
  entre ondas 20% mais baratos.
- **Fase 3 · Crepúsculo Mágico** — jardim noturno com lanternas; +15% de
  moedas por cubo e -5 s por onda.

## Como funciona

- **JOGAR** na hub abre a seleção: três cards com miniatura do fundo, nome,
  identidade e modificador, acima dos cards Modo Normal / Desafio do Dia.
  A fase escolhida vale para os dois modos e fica em memória durante a
  sessão; nenhum save, histórico ou carteira é alterado ou migrado.
- Na partida, o fundo pintado da fase substitui o gramado procedural e as
  manchas: quad 3D atrás dos cubos, alinhado à câmera ortográfica, com
  sombra de contato sob cada cubo. Cubos 3D reais, mão, spawn e regras
  permanecem; nome curto da fase aparece na HUD.
- Luz ambiente e cor de fundo mudam por fase (Crepúsculo mais frio) sem
  lavar as cores dos adesivos.
- Fundos em `assets/fases/*.jpg` (1600×900) são lidos dos bytes crus, como
  o cursor C5, para o jogo abrir num clone fresco antes do import do
  editor; o preset Windows inclui `assets/fases/*.jpg`.

## HUD enxuta no topo

- O painel lateral de texto saiu: pílulas no topo com onda/tempo,
  estabilidade, combo/fever, moedas (saldo + livres p/ oficina), NV/XP e
  fase, mais botões de ícone ⓘ ⏸ ↻ ⌂. O campo inteiro fica pros cubos e o
  spawn evita a faixa do topo (e o painel de detalhes quando aberto).
- Atrás do ⓘ: modo, seed, fase + modificador, contratos com progresso e
  recompensa, cubos da onda, combo/poderes e tabela de recompensas.
  Habilidades ativas viram ícones no canto inferior esquerdo (some quando
  não há nenhuma); alvo em foco, rota ativa e mensagens são chips discretos.

## Testes

- `tests/unit/test_fases.gd`: catálogo, ordem, seleção, modificadores,
  preços com desconto na Oficina real e carga dos JPGs crus.
- Regressão rodada: cold-start C12/C13 (inclusive sem `.godot/`),
  integração C12/C13, unitários C8/C10/C12/C13 e integração C8.2.

## Pendente

- Avaliação visual do usuário pelos prints antes de merge.
- Desbloqueio progressivo das fases e celular/touch são fases posteriores
  do plano.
