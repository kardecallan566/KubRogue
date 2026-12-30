# Pacote Ajudantes — slimes que devoram kubos

Branch local `dev/pacote-ajudantes`, empilhada sobre
`dev/pacote-dopamina` (5 commits sobre a `main` `9466ac4`).
Redirecionamento do K.A.D.E.C em 29/12/2026: os ajudantes são
**slimes** — forma gelatinosa de cores alteráveis, comem os kubos e
dentro deles o kubo vai montando; montar dois ou três ao mesmo
tempo exige crescer/upar; caminham pelo mapa até os kubos para
devorar. Sem push/PR/merge; patch empilhado pelo PC dele depois do
patch dopamina.

**Anti-idle preservado:** slime monta, mas quem estoura a
recompensa é o clique do jogador no slime pronto (brilhando, com
"!"). Se demorar, ele espera segurando — não paga sozinho.

## Como funciona (`scripts/ajudantes/`)

- **Corpo gelatinoso premium**: mesh 3D translúcido com shader
  fresnel + brilho especular + emissão, bolhas internas subindo,
  carinha (olhos com brilho, bochechas, boquinha), squash & stretch
  ao pular pelo mapa, rastro de brilho pela `juice_layer`, sombra
  de contato. **Cores alteráveis** na oficina (6 cores, grátis,
  persistem no save em `settings.slime_colors`; saves antigos
  ganham o padrão sem migração destrutiva).
- **Comer e montar dentro**: slime pula até o kubo, engole com
  "glup" sintetizado; o kubo real sai do campo e fica visível
  dentro do corpo translúcido, girando um giro a cada
  2,2/1,7/1,3 s (NV1/2/3) até montar. Pronto: brilha, pula, sino
  brilhante, pips de capacidade (● pronto / ◐ montando / ○ livre).
  Clique do jogador coleta com a festa completa da dopamina
  (explosão, +N gigante, moedas, crédito único pela mesma
  resolução do giro manual).
- **Capacidade e crescimento**: NV1 pequeno, 1 kubo por vez; NV2
  maior, 2 simultâneos; NV3 grande, 3 simultâneos (corpo estica,
  cheio anda 18% mais devagar por kubo). Até **3 slimes** na
  equipe. Contratar 90/140/200, crescer 130/210 — equipe máxima
  (3×NV3) = 1.450 moedas contra ~2.146 base da run; mesmo bolso
  da oficina, desconto da fase Oficina vale. Roguelite: slimes e
  níveis resetam entre runs, cores ficam.
- **Alvos e limites**: come Aprendiz/Reforçado/Elite; Dourado
  fugitivo ele persegue (2,05–2,55 u/s contra 1,7 da fuga) e só
  engole se alcançar; Blindado só depois do escudo quebrado pelo
  jogador; Mestre/Titã grandes demais; **chefe/mini-chefe nunca é
  comido** — nas ondas 5/10 sem alvo comum, slimes torcem da borda.
- **Regra da onda (justa e documentada)**: kubo comido continua
  contando como ativo — a onda só fecha quando a recompensa é
  coletada. Se o relógio zerar com kubo já **montado** dentro, ele
  é auto-coletado antes do resumo (não vira penalidade); kubo
  ainda montando conta como não resolvido, como no campo.
- **Energia**: montar/caminhar com alvo drena 5/s (~20 s de
  trabalho por carga); dormir recarrega devagar (3/s) com Zzz;
  resolver +20, moeda +5, ponto fraco +10 recarregam rápido.
  **Fever**: frenesi — pula e monta 40% mais rápido, não drena,
  chamas da dopamina por cima. Comemora cada resolução do jogador.
- **Som**: 4 SFX novos sintetizados (glup, sino de pronto, arpejo
  de contratação, bocejo), total 24; volumes das configurações
  mandam. Partículas reduzidas desligam rastro/bolhas.

## Impacto estimado (cálculo, não playtest)

Um slime NV1 (90 moedas) monta um Aprendiz de ~3 giros em ~7 s de
canalização + caminhada, liberando o jogador para os kubos
difíceis; energia limita a ~3 kubos por carga sem recarga do
jogador. Equipe máxima tira da mão do jogador a maior parte dos
kubos comuns, mas coleta, escudo, chefe e ritmo continuam dele —
e custa 68% da renda base da run. Balanceamento é cálculo;
playtest do K.A.D.E.C pendente (velocidade, dreno, preços, tamanho).

## Testes

- `tests/unit/test_ajudantes.gd`: preços/capacidade/crescimento,
  quem pode ser comido (chefe/Blindado com escudo nunca), cores,
  energia drena/dorme/recarrega, bolso compartilhado, cor
  persistida no disco.
- `tests/integration/test_ajudantes_game.gd`: contratar/upar na
  partida real, devorar (kubo dentro do corpo, fora do alvo do
  jogador), montar dentro, clique coleta e credita, capacidade 2,
  chefe não comido + torcida, dorme trabalhando e acorda
  descansando, cor trocada e salva, SFX.
- Contagem de SFX atualizada (20 → 24). Registrados no CI.
- Suíte completa e cold-start: ver relatório da entrega.

## Prints (1280×720, reais, via Xvfb)

Em `shots/ajudantes/`: `slimes-campo.png`, `montando-dentro.png`
(kubo visível dentro do corpo), `capacidade-3.png` (NV3 com 3
dentro), `oficina-slimes.png` (contratar/crescer/cor),
`fever-frenesi.png`, `chefe-torcida.png`, `dormindo.png`.

## Pendências e riscos honestos

- Playtest do K.A.D.E.C pendente: legibilidade do kubo dentro do
  corpo, tamanho dos slimes e ritmo de montagem pelo olho dele.
- Kubo comido ocupa vaga de spawn (continua ativo no diretor):
  equipe cheia pode segurar o fluxo de kubos novos até coletar —
  é o custo de segurar recompensa, documentado acima.
- Pacote 3 (desbloqueios/mutadores) e celular/touch na fila.
