---
name: Qio
description: Fila presencial sem instalar nada; o celular substitui a senha de papel e a sala de espera.
colors:
  qio-blue: "#2563EB"
  lit-blue: "#1D4ED8"
  lit-blue-night: "#60A5FA"
  counter-ground: "#EEF1F5"
  counter-ground-night: "#0A0E15"
  cell: "#FFFFFF"
  cell-night: "#121822"
  wire: "#DCE1E8"
  wire-night: "#232C3A"
  unlit: "#7B8494"
  unlit-night: "#8A93A5"
  ink: "#111827"
  slate-text: "#5B6472"
  status-open-text: "#047857"
  status-paused-text: "#92400E"
  status-closed-text: "#B91C1C"
  glass-tint: "#FFFFFFC7"
  glass-tint-night: "#161D29C7"
  glass-edge: "#0F172A1F"
  selected-tint: "#2563EB1A"
  board: "#0E1726"
  board-on-dark: "#141E31"
  board-lit: "#60A5FA"
  board-unlit: "#6B7689"
  board-text: "#F1F5F9"
  board-muted: "#A3AEC2"
  board-edge: "#2A3547"
typography:
  page-title:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "32px"
    fontWeight: 700
    lineHeight: 1.2
  panel-number:
    fontFamily: "Barlow Semi Condensed, Inter, sans-serif"
    fontSize: "32px"
    fontWeight: 600
    lineHeight: 1
    fontFeature: "tnum"
  board-number:
    fontFamily: "Barlow Semi Condensed, Inter, sans-serif"
    fontSize: "96px"
    fontWeight: 600
    lineHeight: 1
    fontFeature: "tnum"
  panel-number-small:
    fontFamily: "Barlow Semi Condensed, Inter, sans-serif"
    fontSize: "22px"
    fontWeight: 600
    lineHeight: 1
    fontFeature: "tnum"
  group-title:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "15px"
    fontWeight: 600
    lineHeight: 1.3
  body-medium:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "14px"
    fontWeight: 500
    lineHeight: 1.5
  label:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 500
    lineHeight: 1.4
  tab-label:
    fontFamily: "Inter, system-ui, sans-serif"
    fontSize: "11px"
    fontWeight: 500
    lineHeight: 1.1
rounded:
  tick: "2px"
  block: "14px"
  sheet: "20px"
  tab: "26px"
  pill: "32px"
spacing:
  xs: "4px"
  sm: "8px"
  gutter: "16px"
  bar-gap: "12px"
components:
  glass-bar:
    backgroundColor: "{colors.glass-tint}"
    rounded: "{rounded.pill}"
    height: "64px"
    padding: "6px"
  glass-tab-selected:
    backgroundColor: "{colors.selected-tint}"
    textColor: "{colors.lit-blue}"
    rounded: "{rounded.tab}"
    typography: "{typography.tab-label}"
  create-queue-button:
    backgroundColor: "{colors.qio-blue}"
    textColor: "{colors.cell}"
    rounded: "{rounded.pill}"
    height: "52px"
    padding: "0 16px"
  group-block:
    backgroundColor: "{colors.cell}"
    rounded: "{rounded.block}"
  queue-row:
    backgroundColor: "{colors.cell}"
    height: "64px"
    padding: "8px 4px 8px 0"
  queue-row-selected:
    backgroundColor: "{colors.selected-tint}"
  panel-number-lit:
    textColor: "{colors.lit-blue}"
    typography: "{typography.panel-number}"
  call-board:
    backgroundColor: "{colors.board}"
    textColor: "{colors.board-text}"
    rounded: "{rounded.block}"
    padding: "18px 12px 12px 20px"
  action-pill:
    backgroundColor: "{colors.glass-tint}"
    rounded: "{rounded.pill}"
    height: "64px"
    padding: "6px"
  panel-number-unlit:
    textColor: "{colors.unlit}"
    typography: "{typography.panel-number}"
---

# Design System: Qio

## Overview

**Creative North Star: "Painel de senha"**

A lista de filas do dono é um painel de senhas de guichê: o número de quem espera é a informação que manda. Aceso em azul quando há gente, apagado em cinza quando não há. O dono bate o olho na coluna de números (7, 0, 12), acha o aceso e toca a linha. Tudo o mais (nome, estado, cor da fila) é secundário e fica à esquerda, pequeno.

O mundo é material de balcão: chão cinza-frio, células brancas coladas em blocos e separadas por fio de 1 px, numeral condensado tabular. O vidro existe só na pílula flutuante de navegação, que paira sobre a lista; nada mais no app é translúcido. Este mundo substitui "O Balcão Calmo" e recusa o padrão da categoria: cards brancos altos com badge colorido e botões dentro de cada card.

**Estado da migração.** O shell (barra de vidro + abas), a aba Filas (`home_screen.dart`, `widgets/shell/`) e o painel da fila (`queue_panel_screen.dart`, `widgets/queue_panel/call_board.dart`, `waiting_tile.dart`, `queue_action_bar.dart`) estão construídos neste mundo. Configurações, Métricas, Conta e a web do cliente (`web/src/styles.css`) ainda usam os tokens anteriores (`background`, `surface`, `card`, `gray*` de `QioPalette`; cards com raio próprio) e ganham briefs próprios. Esses tokens antigos não fazem parte deste sistema; não os use em superfície nova.

**Key Characteristics:**
- O numeral de espera é o maior elemento de cada linha, sempre tabular.
- Aceso/apagado é o único uso de azul na lista.
- Células coladas em blocos de 14 px, nunca cards soltos.
- Estado = lâmpada (forma) + texto; cor nunca sozinha.
- Vidro só nas pílulas flutuantes inferiores (abas, seleção, ação do painel), sólido com alto contraste.
- No painel da fila, a senha chamada é o maior objeto da tela, num bloco escuro.

## Colors

Neutros frios de guichê com um único acento: o azul Qio, que acende números e ações.

### Primary
- **Azul Qio** (#2563EB): ação primária (Criar fila, Mover para grupo) e tinta da seleção (`selected-tint`, 10%). Cor da marca e do logotipo.
- **Azul Aceso** (#1D4ED8; noite #60A5FA): numeral com gente esperando e aba selecionada.

### Neutral
- **Chão de Guichê** (#EEF1F5; noite #0A0E15): fundo de toda a aba Filas.
- **Célula** (#FFFFFF; noite #121822): fundo dos blocos de grupo e das linhas.
- **Fio** (#DCE1E8; noite #232C3A): divisor de 1 px entre linhas, recuado 16 px.
- **Apagado** (#7B8494; noite #8A93A5): numeral zero, lâmpada apagada e trilho da escala.
- **Tinta** (#111827) e **Ardósia** (#5B6472): nome da fila e textos de apoio.
- **Texto de estado**: aberta #047857, pausada #92400E, fechada #B91C1C (noite #34D399 / #FBBF24 / #FCA5A5), sempre junto da lâmpada.

### Bloco de chamada
Único campo escuro do app, igual nos dois temas: **Painel** (#0E1726; no tema escuro #141E31, mais claro que o chão #0A0E15), senha **acesa** (#60A5FA, em atendimento) ou **apagada** (#6B7689, última senha chamada, ou "—" se nenhuma), texto #F1F5F9 e apoio #A3AEC2; contorno #2A3547 nos botões e no fio interno. No tema escuro o bloco ganha fio de 1 px (#2A3547) para se separar do chão. Bloco vs chão fica em ~1,2:1 (fio 1,6:1) de propósito: o bloco não é componente interativo (WCAG 1.4.11 não se aplica) e quem o identifica é o conteúdo (texto AA; senha apagada #6B7689 só em 96 px, texto grande). Um fio de 3:1 (~#5B6579) pesaria mais que a senha.

### Cor da fila
As 8 cores de `brand_palette.dart` (`brandColor`) aparecem só como tique de 4×28 px na borda inicial da célula e como barra de 4 px no cabeçalho do grupo (`colorHex`). Nunca preenchem a célula.

### Named Rules
**The Aceso Rule.** Azul na lista significa "tem gente esperando" ou "ação". Um zero é sempre apagado; nada decorativo é azul.

**The Fio Rule.** Linhas de um grupo se separam por fio de 1 px dentro da mesma célula de 14 px; não há sombra nem espaço entre elas.

## Typography

**Numeral: Barlow Semi Condensed** (família `QioPanel`, pesos 500/600/700, só no app), com algarismos tabulares, para que a coluna de números alinhe como num painel. **UI: Inter** em todo o resto; Inter continua sendo a fonte do logotipo.

### Hierarchy
- **Título de página** (Inter 700, 32, 1.2): "Filas", à esquerda, uma vez por aba.
- **Numeral de painel** (Barlow SC 600, 32 / 22 compacto, 1.0, tnum): espera por fila e soma do grupo; 72 no estado vazio.
- **Título de grupo** (Inter 600, 15): nome do grupo no cabeçalho do bloco.
- **Nome da fila** (Inter 500, 14, 1.25): esquerda da linha, até duas linhas.
- **Rótulo** (Inter 500, 12): estado, contadores e metadados.
- **Rótulo de aba** (Inter 500, 11, 1.1): sob o ícone na barra; a barra limita o texto a 1.3× e troca para só ícone quando não cabe.

## Layout

Coluna única com margem de 16 px, centralizada em telas largas. Linha com altura mínima de 64 dp: tique de cor (16 px de faixa), nome + lâmpada/estado à esquerda, numeral à direita sobre um trilho de escala comum (40×4 px, preenchido na proporção da maior fila visível). Cabeçalho de grupo com 28 px acima e 10 px abaixo. A lista reserva no rodapé a altura da barra (64) + 12 de folga, para o último item não ficar sob o vidro. Busca só com mais de 5 filas.

## Elevation & Depth

A lista é plana: profundidade vem só do contraste chão/célula e do fio. A única elevação é a barra flutuante.

**Shadow Vocabulary**
- **bar-float** (blur 16, sombra baixa e difusa): só a pílula de vidro e o botão Criar fila acoplado.

**The Um Vidro Rule.** Vidro (blur 24, tinta 78%, fio claro de borda) existe só nas pílulas flutuantes inferiores: barra de abas, barra de seleção e pílula de ação do painel da fila. Com `MediaQuery.highContrast` a barra vira sólida (sem blur). Nenhum card, sheet ou cabeçalho usa vidro.

## Shapes

Raio 14 px para blocos de grupo, 20 px no topo de bottom sheets, pílula (metade da altura) para barra e botões nela, 26 px na aba selecionada, 2 px em tiques e trilhos. Fio de 1 px como única borda da lista.

## Components

**Barra de vidro.** Pílula de 64 px, largura máxima 420, centralizada a 12 px do fundo (acima da área segura). Abas Filas · Métricas · Conta com ícone + rótulo; selecionada ganha fundo `selected-tint` e texto aceso, transição de 180 ms (zero com `disableAnimations`). Botão Criar fila acoplado à direita: azul cheio, alvo mínimo 52×52.

**Barra de seleção.** Mesma pílula: "N selecionadas", ✕ e "Mover para grupo" em azul cheio (alvo 48×52).

**Bloco de grupo.** Célula de 14 px; cabeçalho com barra de cor do grupo, nome, soma de espera em numeral, seta de colapso e menu ⋮.

**Linha de fila.** 64 dp, toque abre o painel; pausar e QR no menu da linha; long-press entra em seleção (fundo `selected-tint`, 150 ms). Rótulo falado reúne nome, estado e espera.

**Bloco de chamada (painel da fila).** Raio 14, campo #0E1726 (#141E31 no tema escuro, com fio #2A3547). Rótulo de estado 13/500 em tom de apoio ("Chamando agora", "Última senha chamada"; nenhum com a fila fechada), senha Barlow SC 600 de 96. Com chamado: senha acesa, nome 18/600, tempo 13 e uma faixa reservada de 48 dp com "Chamar de novo" + ligar. Ocioso: senha apagada = última chamada (`meta/serving`; "—" se nenhuma), sem nome, e a faixa de 48 dp mostra "Próxima: 216 · Nome" (ou "Ninguém na fila"), seguida da linha de meta em risco. A senha troca no lugar: sai para cima e entra por baixo em 220 ms, com a cor indo de apagada para acesa; zero com `disableAnimations`.

**Tempo de espera.** < 60 min "12 min"; < 24 h "1 h 05"; ≥ 24 h "Desde 26/11" em tom de alerta. Hora marcada, relativo ao horário: "18:00 · em 15 min", "18:00 · agora" (até 15 min depois), "18:00 · atrasado 40 min".

**Pílula de ação (painel da fila).** Mesma pílula de vidro da barra. Sem chamado: "Chamar próximo" azul cheio (some com a fila vazia). Com chamado: "Não compareceu" (texto) + "Atendido" (azul cheio). Fila fechada: "Reabrir" só para o dono. Em telas ≥ 900 dp ela deixa de flutuar, perde o vidro e a cápsula (botão azul simples, sem anel duplo) e fica sob o bloco, na coluna da esquerda de 400 dp. Topo e corpo compartilham a largura máxima de 1100 dp, centralizada; o cabeçalho da lista traz "Na fila · 2 · ~20 min de espera" (sem estimativa em hora marcada).

**Linha de senha.** 64 dp em bloco de 14 com fio: senha em Barlow 22 à esquerda (acesa se a pessoa está em atendimento), nome 15/500 e "Esperando há N min" / horário / "Adicionada no balcão". Toque abre a sheet de ações (Chamar agora, Mover para o fim, Ligar); a linha não tem botões.

**Lâmpada de estado.** Círculo pequeno + texto: cheia (aberta), tracejada em 4 arcos (pausada), contorno apagado (fechada).

## Do's and Don'ts

### Do:
- **Do** mostrar a espera no numeral Barlow SC tabular, aceso (#1D4ED8) se > 0 e apagado (#7B8494) se 0.
- **Do** separar linhas com fio de 1 px (#DCE1E8) dentro de blocos de 14 px sobre o chão #EEF1F5.
- **Do** manter alvos de no mínimo 48 dp e contraste WCAG 2.2 AA nos dois temas.
- **Do** pôr a cor da fila (uma das 8 de `brand_palette.dart`) só no tique de 4 px.
- **Do** cair para barra sólida com alto contraste e cortar animações com `disableAnimations`.

### Don't:
- **Don't** usar vidro fora das pílulas flutuantes inferiores.
- **Don't** usar o campo escuro do bloco de chamada em outra superfície.
- **Don't** colocar botões de ação dentro de cada linha; ações ficam no menu ou na barra.
- **Don't** comunicar estado só por cor: lâmpada e texto juntos.
- **Don't** reintroduzir cards soltos com badge colorido para filas.
- **Don't** usar Barlow SC em texto corrido ou rótulos; ele é só numeral.
