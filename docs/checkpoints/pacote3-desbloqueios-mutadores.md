# Pacote 3 — Desbloqueios progressivos + mutadores

Branch local `dev/pacote3-desbloqueios`, a partir da `main` `50c65a0`
(dopamina PR #25 e slimes PR #26 mergeados). Aprovado pelo K.A.D.E.C
em 30/12/2026. Sem push/PR/merge; patch pelo PC dele.

**Motivo para voltar sem trancar a diversão:** o conteúdo atual
continua todo liberado. A trilha só **adiciona** — 3 cartas novas,
4 cores de slime novas, 5 mutadores novos e o logo dourado. Dois
mutadores (Chuva de Dourados, Relógio Apertado) e um terceiro
(Estabilidade Frágil) já nascem liberados, e o mutador do dia pode
ser qualquer um, mesmo bloqueado: o Desafio do Dia é a vitrine.

## Trilha de desbloqueios (13 marcos)

Estatísticas de vida inteira em arquivo próprio
(`user://kubrogue_meta_v1.json`, via SaveStore com `.bak`; save
ilegível/incompatível nunca é sobrescrito). **Crédito retroativo:**
na primeira abertura, recordes, histórico (últimas 12 runs),
bestiário e dias de desafio já existentes são fundidos nas
estatísticas — veterano recebe tudo que já provou, com celebração
na hub. Migração aditiva, nenhum save antigo muda de formato
(só o clamp de cor de slime subiu de 5 para 9).

| Marco | Desbloqueia |
|---|---|
| 1 partida concluída | Mutador Slimes Famintos |
| Melhor onda 5 | Carta Fome de Slime (+20/40/60% montagem) |
| 50 kubos no total | Cor de slime Turquesa |
| 1 vitória | Mutador Escudos Reforçados |
| Melhor combo 8 | Carta Combo Eterno (+4/8/12 s de janela) |
| 3.000 moedas no total | Cor de slime Coral |
| 5 Fevers | Mutador Combo Selvagem |
| 200 kubos no total | Mutador Kubos Gigantes |
| 3 dias de desafio | Cor de slime Dourado |
| 15 coletas de slime | Carta Bolso Fundo (oficina −5/10/15%) |
| 3 partidas com mutador | Mutador Mão Lenta |
| 3 vitórias | Cor de slime Galáxia |
| 12.000 moedas no total | Logo Dourado da hub |

Curva estimada (run completa ≈ 85 kubos, ≈2.146 moedas base):
primeiro desbloqueio na 1ª partida; carta e cor na 1ª–2ª; o grosso
entre 2 e 6 partidas; cauda (Galáxia, Logo Dourado) em ~6–10
partidas boas. Hub mostra o **próximo desbloqueio** com barra de
progresso e botão para a **coleção** (trilha inteira: desbloqueado
✓, próximo ◈, bloqueado 🔒 com requisito legível). Desbloquear
celebra com painel elástico, confete da dopamina e SFX novo
`unlock`; no resumo da run aparece "★ DESBLOQUEOU: …".

Registro: fim de run (vitória/derrota) conta uma vez; sair no meio
credita kubos/moedas já ganhos sem contar como partida concluída.
Contratar/coletar slime alimenta os marcos de slime na hora.

## Mutadores (8, risco/recompensa)

Escolhíveis 0–2 antes da partida normal (seleção persiste);
Desafio do Dia usa o **mutador do dia**, determinístico pela seed
diária (mesma data, mesmo mutador em qualquer máquina). Ativos
visíveis em chip na HUD, no ⓘ de detalhes e no resumo da run.
Bônus de moedas soma ao modificador da run (teto comum de +150%
continua valendo).

| Mutador | Efeito | Bônus |
|---|---|---|
| Chuva de Dourados ✦ (base) | +2 Dourados/onda da onda 2 em diante | +15% |
| Relógio Apertado ⏱ (base) | Ondas −20% de tempo, +30% XP | +10% |
| Estabilidade Frágil ♥ (base) | Kubo perdido custa 40 (era 25) | +20% |
| Slimes Famintos ◉ | Montam +50% rápido, drenam 2× energia | +10% |
| Escudos Reforçados ⬢ | Escudo pede 5 cliques (pips acompanham) | +15% |
| Combo Selvagem ♨ | Fever com combo 3, estabilidade máx. −20 | +15% |
| Kubos Gigantes ■ | Kubos +25% de tamanho, +2 giros | +20% |
| Mão Lenta ☾ | Intervalo entre giros +25% | +25% |

Dois mutadores fortes = até +45% de moedas na run — contra uma
renda base de ~2.146, é o caminho rápido para financiar equipe de
slimes NV3 (1.450) sem inflar a economia de quem joga clássico.
Slimes reagem: Famintos acelera montagem/dreno de verdade e a
equipe comemora na entrada; carta Fome de Slime multiplica junto
(até 1,5 × 1,6 = 2,4× de velocidade de montagem).

SFX novos sintetizados: `unlock` (fanfarra) e `mutator` (varredura),
total 26. Partículas reduzidas valem para a celebração.

## Testes

- `tests/unit/test_pacote3.gd`: catálogos, curva rápida, próximo
  desbloqueio com progresso, cartas/cores gated, bônus e seleção
  (teto 2), mutador do dia determinístico e variado no mês, pool
  de cartas respeitando o gate, serviço persistindo, crédito
  retroativo concedendo e idempotente, save incompatível preservado.
- `tests/integration/test_pacote3_game.gd`: hub (próximo
  desbloqueio, mutador do dia, coleção, seletor com bloqueado
  desabilitado e teto 2, celebração com confete) e partida real
  (chuva de dourados na fila, escudo de 5 cliques/pips, relógio
  curto, fever com 3 e teto −20, famintos 1,5×/2×, penalidade 40,
  gigantes maiores, mão lenta no cooldown, pool gated, registro
  de run idempotente, SFX novos). Registrados no CI
  (`dev/pacote3-**` incluída nos gatilhos).
- Contagens atualizadas de propósito: SFX 24 → 26, paleta de
  slimes 6 → 10 cores, pool de cartas 14 → 17 (3 gated).

## Pendências/riscos honestos

- Playtest do K.A.D.E.C pendente: curva e bônus são cálculo.
  Chuva de Dourados + Escudos pode apertar a onda 3–4; Mão Lenta
  + Relógio Apertado é o combo mais punitivo (+35%).
- Modal de jogar ficou alto: cards de modo aparecem ao rolar
  (scroll visível). Se incomodar no olho dele, encurtar mais.
- Crédito retroativo de kubos/moedas usa o que os saves provam
  (histórico guarda só as últimas 12 runs; bestiário conta por
  espécie) — pode subestimar veterano antigo, nunca superestimar.
- Próximos na fila: celular/touch; drafts #16–#19 aguardando ele.
