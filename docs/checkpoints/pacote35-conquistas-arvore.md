# Pacote 3.5 — Conquistas + árvore de progressão

Branch local `dev/pacote35-conquistas-arvore`, empilhada sobre
`dev/pacote3-desbloqueios` (Pacote 3 pronto, sem push/PR). Aprovado
pelo K.A.D.E.C em 30/12/2026, com adendo de capricho visual/sonoro
nas partes novas. Sem push/PR/merge; patch pelo PC dele, depois do
patch do Pacote 3.

**Três sistemas conversando:** desbloqueio (Pacote 3) = conteúdo
novo; conquista = reconhecimento + **Estrelas**; árvore = gastar
Estrelas em poder permanente do seu jeito. Estatísticas são as da
meta do Pacote 3 (fonte única) + chaves novas aditivas no mesmo
arquivo (`achievements`, `tree` no `kubrogue_meta_v1.json`, com
`.bak`; save antigo abre sem migração destrutiva, save adulterado
é saneado).

## Conquistas (25, medalhas bronze/prata/ouro)

Bronze = 1★, prata = 2★, ouro = 3★. **Total ganhável: 43★.**
Medalha desenhada vetorialmente (fita, aro, estrela em relevo,
brilho especular que varre o ouro), toast elástico no canto da
partida com confete e SFX `achievement` + tilintar `star`, sem
capturar clique nem pausar; resumo da run lista as novas com as
Estrelas. Coleção mostra conquistadas com data e próximas com
progresso. **Crédito retroativo** pelo histórico/meta existente
(vitória prova os 2 chefes finais; sequência sai dos dias de
desafio provados) — nunca superestima, idempotente, Estrela paga
uma vez só. No meio da run, combo/kubos/fevers projetados fazem a
conquista estourar na hora; o registro de fim soma de verdade
depois, sem pagar de novo.

| Categoria | Conquistas (meta → nível) |
|---|---|
| Combate | 50/250/1.000 kubos (B/P/O) · 1/10 chefes (B/P) · 1/5 vitórias (B/O) |
| Combo | combo x8/x12/x16 (B/P/O) · 10/50 Fevers (B/P) |
| Slimes | 10/75 coletas (B/P) · equipe de 3 (B) · slime NV3 (P) |
| Fases | vencer Jardim/Oficina/Crepúsculo (B cada) · as três (O) |
| Desafio | 1/7 dias (B/P) · sequência de 3 dias (P) |
| Mutadores | vencer com 1 (B) · vencer com 2 (O) |

## Árvore de progressão (4 galhos × 4 camadas)

Tela na hub desenhada como árvore de verdade: tronco com raízes,
galhos orgânicos curvos com folhas balançando, nós que acendem na
cor do galho, compravel pulsando, pulso de luz ao comprar, custo
em Estrelas sob cada nó e detalhe legível ao selecionar. Saldo de
Estrelas na hub (pílula própria) e na tela. Custos por camada
**2/4/7/14 = 27★ por galho**, 108★ a árvore inteira contra 43★
ganháveis — fecha **~1 galho e meio**, forçando escolha de build.
Pré-requisito é o nó anterior do galho; **resetar é grátis** e
devolve todas as Estrelas. Bônus valem em toda run/modo, resumidos
no modal de jogar e no ⓘ da partida. SFX `tree_buy` (pop de
madeira + folhas + sino).

| Galho | Camadas 1→4 |
|---|---|
| ✋ Mão | giros −8% · ponto fraco +10 · escudo −1 clique (mín. 2) · **Mão Lendária**: giros −12% a mais, ponto fraco +15 |
| ◉ Slimes | montam +15% · contratar/crescer −15% · dreno −25% · **Slime de Estimação**: 1 slime NV1 grátis no início |
| ✦ Economia | +5% moedas · oficina −10% · +1 reroll · **Mesa Cheia**: oferta com 4 cartas |
| ♨ Fever | Fever +2 s · janela do combo +4 s · bônus do Fever +10% · **Faísca Inicial**: começa com combo x2 |

Impacto estimado de um galho completo numa run (~2.146 moedas
base): Mão ≈ giros 19% mais rápidos no total; Slimes ≈ equipe
completa ~15% mais barata e montando 15% mais rápido desde a
onda 1; Economia ≈ +5% moedas (~+107) e oficina/cartas melhores;
Fever ≈ Fever 11 s pagando 30% com janela de 16 s. Nenhum galho
sozinho quebra a economia; dois galhos pela metade é o caminho
natural das primeiras 43★.

## Testes

- `tests/unit/test_pacote35.gd`: catálogos e balanceamento
  (43★, galho 27), compra exige pré-requisito/saldo, Estrela uma
  vez só, provisório sem gravar estatística, persistência, reset
  devolve, retroativo idempotente, fase/mutador vitoriosos,
  sequência, save adulterado saneado, bônus agregados por galho.
- `tests/integration/test_pacote35_game.gd`: hub (pílula de
  Estrelas, coleção com as 25 conquistas, tela da árvore, compra
  pela tela debitando) e partida real (slime grátis, Fever pela
  metade, oferta de 4, duração do Fever, montagem acelerada,
  ponto fraco 25, escudo de 2 cliques, cooldown menor, toast sem
  pausar, resumo com conquistas/Estrelas). Registrados no CI
  (`dev/pacote35-**` nos gatilhos).
- Contagem atualizada de propósito: SFX 26 → 29
  (`achievement`, `star`, `tree_buy`).

## Pendências/riscos honestos

- Playtest do K.A.D.E.C pendente: curva de Estrelas e força dos
  galhos são cálculo; Faísca Inicial (combo x2 de graça) e Mesa
  Cheia são os topos mais fortes no papel.
- Conquista de fase/mutador só conta daqui pra frente (histórico
  antigo não guarda fase nem mutadores da run) — retroativo cobre
  o resto.
- Próximos na fila: passe de refinamento das partes anteriores,
  celular/touch; drafts #16–#19 aguardando ele.
