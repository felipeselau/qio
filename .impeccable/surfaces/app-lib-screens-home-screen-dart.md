---
version: 1
slug: "app-lib-screens-home-screen-dart"
primary_target: "app/lib/screens/home_screen.dart"
related_targets: ["app/lib/screens/app_shell.dart"]
---

# Surface brief: shell do app + aba Filas

Scope: barra flutuante de vidro (Filas · Métricas · Conta + Criar fila), shell de abas e aba Filas.
Mode: Operate. Audience: dono e operador no balcão, celular numa mão. Job: em até 2 toques abrir a
fila certa e chamar o próximo; de relance, onde tem gente esperando e onde a fila parou.
Fonte: docs/redesign/brief-app-shell.md (confirmado 2026-12-16). Fora: painel, Métricas, Conta, web.
Decisões que o brief deixou para o new-work: numeral de painel = Barlow Semi Condensed (tnum);
neutros frios de guichê; raio 14 (grupo) / pílula (barra); vidro = blur 24 + tinta 78% + fio claro,
sólido com alto contraste.

## Direction contract

THESIS: A lista de filas é um painel de senhas: o número de quem espera manda, aceso em azul Qio
quando há gente, apagado quando não há. Recusa o padrão da categoria (cards brancos de 120 px com
badge colorido e botões em cada card).

OWN-WORLD: Chão cinza-frio de guichê (#EEF1F5 / #0A0E15), células brancas coladas em blocos de 14 de
raio separadas por fio de 1 px, numeral Barlow Semi Condensed tabular grande, sinal de estado como
lâmpada (cheia, tracejada, apagada) + texto, cor da fila só como tique fino na borda da célula.
Vidro só na pílula inferior.

STORY: O dono abre o app, vê "Filas" grande e uma coluna de números: 7, 0, 12. Bate o olho no 12
aceso, toca a linha e está no painel. Pausar e QR ficam no menu da linha. Long-press vira seleção e
a pílula vira "3 selecionadas · Mover para grupo · ✕".

FIRST VIEWPORT: Título "Filas" 32/700 à esquerda; abaixo, busca (>5 filas); depois blocos de grupo:
cabeçalho com nome, soma de espera em numeral e seta; linhas de 64 dp com nome+estado à esquerda e o
numeral 30 sp à direita sobre trilho de escala comum. Pílula de vidro centralizada a 12 dp do fundo,
Criar fila acoplado à direita em azul cheio.

FORM: Painel de senha (direção do shape, posição 1 da mão); seed: 116fe283c6e17494.

FINISH: "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"
