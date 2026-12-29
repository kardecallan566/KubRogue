# Pacote 2 — Música por fase e cartas novas

Branch local `dev/pacote2-musica-cartas`, sobre a `main` com o Pacote 1
mergeado (10 ondas, mecânicas ativas). Aprovado pelo K.A.D.E.C em
28/12/2026: jogo que não enjoa, mecânicas ativas dentro da partida,
nada de minigames separados. Sem binários novos: toda a música e os
SFX são sintetizados em código, como desde o C5.

## Música por fase

Um tema original por fase, troca com crossfade de ~0,8 s ao entrar na
partida; a hub volta ao tema neutro/alegre. Temas restantes são
pré-sintetizados numa thread trabalhadora enquanto o jogador está na
hub, então nem o boot nem a troca pagam a síntese na thread principal
(boot medido ~0,6 s; um tema leva 0,27–0,89 s para sintetizar).

| Tema | Caráter | BPM | Compassos | Loop | RMS | Pico |
|---|---|---|---|---|---|---|
| Jardim Vivo (= hub) | alegre, plucks brilhantes, C–F–Am–G com variação | 132 | 16 | 29,1 s | 0,085 | 0,59 |
| Oficina Arcade | percussão de ferramenta/martelo, baixo marcado, bancada | 112 | 8 | 17,1 s | 0,085 | 0,61 |
| Crepúsculo Mágico | sinos/plucks espaçados, harmonia menor noturna | 84 | 8 | 22,9 s | 0,085 | 0,46 |

Normalização por RMS comum (0,085): nenhum tema estoura ou some em
relação aos outros. Volumes de música/SFX das configurações mandam em
todos os players; mute pausa e resume tudo.

**Intensidade dinâmica:** camada percussiva extra sincronizada no BPM
do tema, com fade. Fever ou últimos 10 s da onda = intensidade total;
mini-chefe (onda 5) e chefe final (onda 10) = tensão média (0,55);
resto da partida = tema limpo.

**SFX novos** combinando com o Pacote 1 e as cartas: `fugitive_lock`,
`shield_crack`, `shield_break`, `weak_point`, `split`, `event`,
`freeze`, `bomb`, `mirror`, `magnet`. Os 10 originais continuam.

## Cartas novas (pool 8 → 14, 10 escolhas por run)

Cada carta muda o jeito de jogar, com ícone vetorial próprio. Rank
máximo 3, oferta de 3, reroll 1×/run — e nunca o mesmo trio em
ofertas consecutivas enquanto houver alternativa no pool.

| Carta | Regra por rank 1/2/3 |
|---|---|
| **Chuva de moedas** | Resolver solta **1/2/3 moedas clicáveis de +5** ao redor do cubo (teto de 9 no campo, somando com o evento) |
| **Mão dupla** | A cada **6/5/4 giros** seus, o vizinho elegível mais próximo ganha **1 giro grátis** animado; se fechar, recompensa normal |
| **Congelar o tempo** | Ao **ativar** o Fever, o relógio da onda congela por **2/3/4 s** (jogador, animações e Fever seguem; HUD mostra ❄) |
| **Cubo bomba** | Resolver gira os vizinhos num raio de 2,7 por **1/2/3 giros**, em cadeia até 3 explosões; cubinhos da divisão entram no raio |
| **Ímã de cubos** | Cubos a até **2,2/2,6/3,0** do cursor deslizam até ele a **0,55/0,85/1,15 un/s**; disputa com a fuga do Dourado sem travar |
| **Espelho mágico** | **1/2/3 cargas por onda**; o próximo cubo resolvido paga **o dobro** no mesmo crédito; HUD mostra 🪞 |

Giros grátis (Mão dupla/Bomba) respeitam as mecânicas do Pacote 1:
Blindado com escudo intacto e Dourado destravado continuam pedindo
clique. Um único `credit_cube` por cubo — Espelho dobra o total
(inclusive contrato) sem duplicar crédito.

## Testes

- Novos: `tests/unit/test_pacote2_audio.gd` (temas, crossfade,
  intensidade, RMS, SFX, volumes) e
  `tests/unit/test_pacote2_cartas.gd` (14 cartas, helpers por rank,
  pool, anti-repetição em 40 seeds × 10 ofertas, reroll).
- Suíte completa local: **50/50 arquivos verdes**, incluindo
  cold-start sem `.godot/`. CI atualizado com os dois testes novos.
- A suíte pegou e corrigiu um bug real: a thread de pré-síntese
  chamava métodos após o autoload ser liberado na saída de testes
  curtos; `_exit_tree` agora espera a tarefa terminar.

## Riscos / sem playtest

- Balanceamento das cartas é cálculo: Espelho rank 3 guardado para o
  Titã é +110 moedas/onda; Bomba rank 3 pode travar o jogador ~1,3 s
  em cadeia enquanto o relógio corre (Congelar é o contrapeso);
  carga do Espelho pode ser consumida por resolução em cadeia.
- Cenas antigas C3–C10 compartilham o catálogo e oferecem as cartas
  novas inertes lá; a cena atual é a C12.
- Música julgada por parâmetros e amostras renderizadas, não por
  ouvido em partida real — amostras dos 3 temas acompanham a entrega.
