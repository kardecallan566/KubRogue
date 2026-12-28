# Pacote 1 — 10 ondas em 2 atos, mecânicas ativas e eventos

Branch local `dev/pacote1-10-ondas` (a partir de `bd4e419`), aprovada pelo
K.A.D.E.C em 28/12/2026. Sem push/PR/merge até ele julgar pelos prints.
Objetivo: partida mais longa e divertida **sem ficar chata** — nada de
minigames separados; mecânicas novas dentro da partida, estreando ao longo
das ondas, para o jogador ficar ativo o tempo todo.

## Calibragem

| Onda | Tempo | Cubos | Composição | Moedas base | XP | Giros ~ |
|---|---|---|---|---|---|---|
| 1 | 40s | 5 | 5 Aprendiz | 50 | 5 | 15 |
| 2 | 50s | 7 | Aprendiz/Reforçado + 1 Dourado (fugitivo estreia) | 108 | 10 | 29 |
| 3 | 55s | 8 | + 1 Blindado (escudo estreia), 1 Dourado | 146 | 14 | 42 |
| 4 | 60s | 9 | + Mestre 4×4, ponto fraco e evento estreiam | 206 | 18 | 47 |
| 5 | 75s | 9 | **Mini-chefe: Elite 3×3 obrigatória** (entra aos 15s) | 240 | 20 | 49 |
| 6 | 65s | 9 | Ato 2: Mestre se divide, evento | 236 | 20 | 52 |
| 7 | 70s | 9 | 2 Blindados, 2 Dourados, Mestre, evento | 248 | 21 | 55 |
| 8 | 75s | 9 | Titã 5×5 (se divide), evento | 276 | 24 | 60 |
| 9 | 80s | 10 | Pressão máxima do Ato 2, evento | 266 | 23 | 61 |
| 10 | 90s | 10 | **Chefe final: Titã 5×5 (18s) + Elite 3×3 (45s), os dois obrigatórios** | 370 | 30 | 66 |
| **Total** | **660s (teto 11min)** | **85** | | **2.146** | **185** | **~474** |

- Filhos da divisão (Mestre ondas 6/7/9 + Titã onda 8): até +8 cubinhos
  Aprendiz = +80 moedas, +8 XP, ~20 giros. Cubo Gigante de evento: +68/+5.
- XP: limiares `[5, 12, 21, 32, 45, 60, 77, 96, 117, 140]` (os 5 primeiros
  são os originais) → até **10 escolhas de carta**, a última por volta da
  onda 9. Até o mini-chefe são 6 escolhas.
- Oficina reescalada para a economia nova: Relógio 55, Coração 45,
  Fortuna 80, Mão Veloz 70 (nível multiplica o preço; comprar tudo = 885
  moedas, ~41% da base da run). Fase Oficina mantém -20%.
- Contratos reescalados: 12 cubos (+50), 6 especiais (+80), 2 grandes
  (+120); teto de bônus 250/run. Rotas oferecidas após cada onda 1–9.
- Medalhas: ouro = vitória com estabilidade ≥60, 2+ contratos e combo ≥4;
  prata ≥30; bronze = vitória. Respiro entre atos: vencer o mini-chefe
  devolve +20 de estabilidade (até o teto).
- Duração estimada (conta: ~474 giros + cliques de escudo/fugitivo):
  rápido (~0,55s/giro + pausas curtas) ≈ 8–9min; normal (~0,9s/giro +
  cartas/oficina/rotas) ≈ 10–12min; lento usa o teto do relógio (11min) +
  pausas ≈ 12–13min. Alvo de 10–13min no ritmo normal/lento.
- Desafio do Dia: mesma estrutura de 10 ondas; seed do dia sorteia cartas,
  embaralhamentos e eventos. Saves sem migração destrutiva: "melhor onda"
  antiga (0–5) continua legível; teto novo é 10 no histórico e no diário.

## Mecânicas ativas (estreia escalonada, dica curta na 1ª aparição)

- **Cubo Fugitivo (onda 2+)**: o Dourado foge do cursor dentro do campo
  (nunca sai da área jogável nem entra sob a HUD), com rastro dourado.
  Clicar nele **trava por 4s** (anel + "TRAVADO!") — janela para resolver;
  se não resolver, volta a fugir. Giros só valem travado.
- **Escudo do Blindado (onda 3+)**: cúpula violeta sobre o cubo; **3 cliques
  rápidos** quebram (racha visualmente a cada clique); ficar 2,5s sem clicar
  regenera as rachaduras. Só então os giros valem. Quebrado não regenera.
- **Ponto fraco (onda 4+)**: a cada ~14s um cubo em campo pulsa com esfera
  dourada por 4s. Regra única: clicar no cubo marcado = **+15 moedas**
  (sem giro grátis). Ignorar faz sumir sem punição.
- **Cubo que se divide (Ato 2, ondas 6–9)**: resolver Mestre 4×4 ou Titã
  5×5 racha em **2 cubinhos Aprendiz** (2–3 giros, recompensa própria
  10 moedas/1 XP cada). A onda só fecha quando os filhos forem resolvidos
  ou o tempo acabar (filho não resolvido penaliza como qualquer cubo).
  O Titã chefe da onda 10 **não** se divide.
- **Eventos de onda** (sorteados pela seed da run, sem repetir em sequência;
  banner animado anuncia): estreia na onda 4; Ato 2 (ondas 6–9) tem evento
  em todas; chefes (5 e 10) não têm evento.
  - **Ventania**: rajadas de 1,2s a cada 6s empurram os cubos (direção
    alterna a cada rajada), sem sair do campo.
  - **Chuva de Moedas**: moedas clicáveis caem durante a onda (+5 cada,
    somem em 6s, até 6 em campo).
  - **Eclipse**: o campo escurece e todos os cubos ganham anel em destaque.
  - **Cubo Gigante**: um Mestre 4×4 gigante surge no centro aos 2,5s
    (recompensa de Mestre; se divide no Ato 2 como os outros).
- **Arrastar para girar: fora do pacote.** O input atual é segurar com
  cooldown e `solve_next_move` não tem direção; mapear gesto→camada sem
  quebrar clique do escudo/fugitivo/ponto fraco é risco alto para ganho
  incerto. Reavaliar junto do input touch (Fase 2 do plano).

## Juice

Spawn quicando (elástico), resolução com confete + moedas voando até a
pílula de moedas, banner animado de onda/evento/chefe, combo pulsa ao
subir, Fever com pulso de borda da tela, chefe entra com tremor (se a
opção estiver ligada) e banner, vitória com comemoração. Configurações
existentes honradas: **partículas reduzidas** (sem confete extra, rastro,
moedas voando nem quique) e **tremor de câmera** opcional (desligado por
padrão, como antes).

## Onde mora o código

- `scripts/c3/roguelite_director.gd` — 10 ondas, plano de chefes com slot
  reservado, respiro entre atos, cubos dinâmicos (filhos/gigante).
- `scripts/c7/special_director.gd` — overlay de especiais nas 10 ondas e
  chefe final Titã + Elite. Cenas antigas C3–C6 (diretor base) jogam as
  10 ondas só com Aprendiz/Reforçado + Elite; mecânicas ativas/eventos
  vivem na cena atual C12 (hub C13).
- `scripts/pacote1/active_mechanics.gd` — regras puras testáveis
  (fugitivo, escudo, ponto fraco, divisão, sorteio de eventos).
- `scripts/c12/game_stage.gd` — integração visual/input/juice;
  `scripts/c12/hub_stage.gd` — textos 10 ondas/tutorial.
- Economia: `run_build.gd` (XP), `workshop.gd` (preços),
  `journal_service.gd` (contratos), `route_service.gd` (transições 0–8),
  `history_service.gd`/`challenge_service.gd` (onda até 10, medalhas).

## Testes

- Novos: `tests/unit/test_pacote1_mecanicas.gd` (ondas/chefes/economia/
  estreias/fugitivo/escudo/eventos determinísticos/divisão/save antigo) e
  `tests/integration/test_pacote1_game.gd` (cena real: travar fugitivo,
  quebrar escudo, ponto fraco, 4 eventos, divisão, vitória 10 ondas).
- Atualizados os que assumiam 5 ondas/preços/contratos antigos
  (C3, C5–C10, C12, fases, oficina, jornal, rotas, histórico, diário).
- Prints reais 1280×720 em `shots/pacote1/` (fora do repo) para o olho do
  K.A.D.E.C: hub, onda 1, fugitivo, escudo, evento, mini-chefe, ato 2,
  chefe final e vitória.
