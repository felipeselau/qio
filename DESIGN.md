---
name: Qio
description: Fila presencial sem instalar nada; o celular substitui a senha de papel e a sala de espera.
colors:
  qio-blue: "#2563EB"
  qio-blue-deep: "#1D4ED8"
  qio-blue-night: "#60A5FA"
  turn-green: "#10B981"
  turn-green-strong: "#047857"
  amber-pause: "#F59E0B"
  amber-pause-text: "#92400E"
  signal-red: "#EF4444"
  signal-red-strong: "#DC2626"
  signal-red-text: "#B91C1C"
  ink: "#111827"
  slate-text: "#5B6472"
  hint-gray: "#626B7A"
  control-border: "#7B8494"
  hairline: "#E5E7EB"
  mist: "#F3F4F6"
  paper: "#F9FAFB"
  white: "#FFFFFF"
  night-bg: "#0B1220"
  night-surface: "#111827"
  night-card: "#1F2937"
  night-text: "#F9FAFB"
  night-muted: "#A3ABB8"
typography:
  ticket:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "48px"
    fontWeight: 800
    lineHeight: 1.1
  display:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "32px"
    fontWeight: 700
    lineHeight: 1.2
  headline:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "24px"
    fontWeight: 700
    lineHeight: 1.3
  title:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "20px"
    fontWeight: 600
    lineHeight: 1.3
  subtitle:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "16px"
    fontWeight: 600
    lineHeight: 1.4
  body:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.5
  body-medium:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "14px"
    fontWeight: 500
    lineHeight: 1.5
  label:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "12px"
    fontWeight: 500
    lineHeight: 1.4
  caption:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "12px"
    fontWeight: 400
    lineHeight: 1.4
  button:
    fontFamily: "Inter, system-ui, -apple-system, sans-serif"
    fontSize: "16px"
    fontWeight: 600
    lineHeight: 1.2
rounded:
  hairline: "2px"
  sm: "8px"
  md: "10px"
  lg: "12px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
  2xl: "24px"
  3xl: "32px"
components:
  button-primary:
    backgroundColor: "{colors.qio-blue}"
    textColor: "{colors.white}"
    typography: "{typography.button}"
    rounded: "{rounded.md}"
    padding: "14px 24px"
  button-secondary:
    backgroundColor: "{colors.white}"
    textColor: "{colors.qio-blue}"
    typography: "{typography.button}"
    rounded: "{rounded.md}"
    padding: "14px 24px"
  button-danger:
    backgroundColor: "{colors.signal-red-strong}"
    textColor: "{colors.white}"
    typography: "{typography.button}"
    rounded: "{rounded.md}"
    padding: "14px 24px"
  input:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.md}"
    padding: "14px 16px"
  card:
    backgroundColor: "{colors.white}"
    rounded: "{rounded.lg}"
    padding: "20px"
  badge-open:
    textColor: "{colors.turn-green-strong}"
    typography: "{typography.label}"
    rounded: "{rounded.lg}"
    padding: "4px 10px"
  badge-paused:
    textColor: "{colors.amber-pause-text}"
    typography: "{typography.label}"
    rounded: "{rounded.lg}"
    padding: "4px 10px"
  badge-closed:
    textColor: "{colors.signal-red-text}"
    typography: "{typography.label}"
    rounded: "{rounded.lg}"
    padding: "4px 10px"
  ticket-card:
    backgroundColor: "{colors.white}"
    textColor: "{colors.qio-blue}"
    typography: "{typography.ticket}"
    rounded: "{rounded.lg}"
    padding: "24px"
  called-screen:
    backgroundColor: "{colors.turn-green-strong}"
    textColor: "{colors.white}"
    typography: "{typography.headline}"
    padding: "32px"
---

# Design System: Qio

## Overview

**Creative North Star: "O Balcão Calmo"**

O Qio ocupa o lugar da senha de papel e da cadeira na sala de espera. A tela tem que deixar a
espera mais leve: uma informação grande por vez (a senha, a posição, "é a sua vez"), o resto
recuado e em silêncio. Quem segura o celular está em pé num balcão ou numa fila. Pode estar
atendendo alguém, com sol na tela, ou só passando os olhos entre uma conversa e outra. Por isso a
calma vem da legibilidade e da hierarquia, nunca de decoração.

O sistema é o mesmo nas duas superfícies: o app do dono (Flutter, `QioPalette`/`QioTextStyles`)
e a página do cliente (React, `web/src/styles.css`). Azul Qio para ação e marca, verde para "é a
sua vez", âmbar para pausa, vermelho para fechado ou erro. Superfícies brancas sobre um fundo
papel quase branco no claro, e azul-noite no escuro. Cada fila pode vestir a página do cliente com
a própria cor (8 opções) e logo, por cima desse esqueleto neutro.

Rejeitados: o visual de SaaS genérico (gradientes, hero roxo, glassmorphism decorativo), a
densidade intimidante de app de banco, emoji no lugar de ícone e o painel cinza de ERP, onde tudo
tem o mesmo peso.

**Key Characteristics:**
- Uma informação protagonista por tela; a senha (48/800) é o maior texto do produto.
- Cor carrega estado (aberta/pausada/fechada/chamado), sempre acompanhada de texto.
- Quase plano: superfícies tonais, sombra ambiente leve só no card.
- Inter em tudo; hierarquia por tamanho e peso, sem segunda família.
- Claro e escuro de primeira classe nas duas superfícies.

## Colors

Paleta contida: um azul de marca, três cores de estado e uma escada de cinzas frios.

### Primary
- **Azul Qio** (#2563EB): botão primário, FAB, foco, número da senha, links de ação. 5,2:1 com
  branco. No escuro, texto/links em azul passam a **Azul Noturno** (#60A5FA).
- **Azul Profundo** (#1D4ED8): variação pressionada/escura da marca.

### Secondary
- **Verde da Vez** (#10B981): status "aberta", sucesso, fundo translúcido do badge aberto (20%).
- **Verde Forte** (#047857): fundo da tela "É a sua vez" na web, texto do status aberto no claro.

### Tertiary (estados)
- **Âmbar Pausa** (#F59E0B), texto em #92400E no claro e #FBBF24 no escuro: fila pausada, avisos,
  estrelas da avaliação.
- **Vermelho Sinal** (#EF4444), forte #DC2626, texto #B91C1C (claro) / #FCA5A5 (escuro): fechada,
  erro, ações destrutivas.

### Neutral
- **Tinta** (#111827): texto principal no claro; superfície no escuro.
- **Ardósia** (#5B6472): texto secundário; **Cinza Dica** (#626B7A): placeholder e hint.
- **Borda de Controle** (#7B8494): contorno de input e de opção de horário na web (contraste 3:1).
- **Linha** (#E5E7EB), **Névoa** (#F3F4F6), **Papel** (#F9FAFB), **Branco** (#FFFFFF): divisores,
  fundo da web, fundo do app/input, superfícies.
- **Noite** (#0B1220 fundo, #111827 superfície, #1F2937 card), texto #F9FAFB e secundário
  #A3ABB8 no escuro.

### Brand palette por fila
Oito cores permitidas para `brandColor`: azul #2563EB, teal #0F766E, verde #047857, roxo #7C3AED,
rosa #BE185D, vermelho #B91C1C, laranja #C2410C, ardósia #334155 (`brand_palette.dart`). Na web
viram `--brand` (botão primário, logo de fallback, horário escolhido); no app, barra de 4 dp do
grupo passa por `ensureContrast` (3:1 contra o fundo).

### Named Rules
**The Status Speaks Twice Rule.** Toda cor de estado vem com texto ("Aberta", "Pausada",
"Fechada", "É a sua vez"). Cor sozinha nunca carrega informação.

**The One Brand Rule.** Só uma cor de marca por tela: o azul Qio ou a `brandColor` da fila, nunca
as duas competindo por ação.

## Typography

**Fonte única:** Inter (variável 100–900, `app/assets/fonts/`, `web/public/fonts/`), fallback
`system-ui, -apple-system, sans-serif`. Neutra e legível em tela pequena e com texto ampliado;
a hierarquia vem de tamanho e peso.

### Hierarchy
- **Ticket** (800, 48px, 1.1): o número da senha. Só ele usa esse tamanho e peso.
- **Display** (700, 32px, 1.2): título de tela de destaque (fila criada, estados vazios grandes).
- **Headline** (700, 24px, 1.3): título de página, "É a sua vez".
- **Title** (600, 20px, 1.3): título da AppBar e de seção.
- **Subtitle** (600, 16px, 1.4): cabeçalho de card/grupo; também o rótulo de botão (Button 600/16).
- **Body** (400 e 500, 14px, 1.5): texto corrido, campos, listas.
- **Label / Caption** (500 / 400, 12px, 1.4): rótulos de campo, badges, metadados, hints.

Escala ~1,2 de 12 a 32, com o salto deliberado para 48 na senha. Páginas legais da web usam
medida de 720px e entrelinha 1.55.

## Layout

- **Página do cliente:** coluna única com `max-width: 480px` centralizada (`.app-shell`), padding
  16px, `gap` 16px entre blocos; estados vazios/erro centralizados com 32px 24px. Grade de horários
  `repeat(auto-fill, minmax(120px, 1fr))` com gap 8px. Textos legais em 720px.
- **App do dono:** padding de tela 16–24px (`EdgeInsets.all(16)` é o padrão; 20 nos passos do
  wizard, 24 em diálogos/estados vazios). Conteúdo largo limitado por `QioResponsiveBody`
  (560 dp no wizard de criação) e centralizado em tablets/web. Testado em 320, 390 e 900 px e com
  texto 1.0/1.3/2.0x.
- Ritmo de espaçamento em múltiplos de 4: 4, 8, 12, 16, 20, 24, 32.
- Alvo de toque mínimo de 48 dp/px (botões do topo da web têm 40px e são a exceção a corrigir).

## Elevation & Depth

Quase plano. Camadas se separam por tom (papel → branco no claro; noite → superfície → card no
escuro) e por linhas de 1px; sombra é só ambiente, nunca estrutural.

**Shadow Vocabulary:**
- **card-ambient** (`0 2px 8px rgba(0,0,0,0.1)` na web; `elevation: 1` com sombra #111827 a 8% no
  app): cards de conteúdo.
- **control-float** (`0 2px 8px rgba(0,0,0,0.2)`): só os controles flutuantes do topo da web
  (tema, idioma).
- **fab** (`elevation: 2`): botão flutuante do app.
- AppBar, botões e inputs: `elevation: 0`.

### Named Rules
**The Quiet Surface Rule.** Nada além de cards, FAB e controles flutuantes ganha sombra. Para
separar mais, use tom ou linha (#E5E7EB / #374151), não uma sombra maior.

## Shapes

Cantos suaves e consistentes, nada de pílulas gigantes nem cantos vivos.

- **12px:** cards, banners, avisos (`.notice`), badges de status.
- **10px:** botões e inputs do app.
- **8px:** botões, inputs, opções de horário e skeletons da web.
- **2px:** trilhos e barras finas (indicador de progresso, barra de cor do grupo).
- **Círculo:** FAB, logo da fila (64px), controles de tema.

Bordas de 1px: #E5E7EB (claro) / #374151 (escuro) para divisão; #7B8494 para contorno de controle
na web. Foco: contorno de 3px no azul (`outline-offset: 2px`) na web; borda de 2px azul no input
do app.

## Components

### Buttons
Firmes e largos, feitos para o polegar.
- **Primário:** fundo azul Qio (ou `--brand` na web), texto branco 16/600, padding 14px 24px,
  canto 10px (app) / 8px (web), largura total na web. Desabilitado com opacidade 0.6.
- **Secundário/contorno:** fundo da superfície, texto azul, borda #D1D5DB (app) ou azul (web).
- **Perigo:** fundo #DC2626, texto branco. **Perigo fantasma:** sem fundo, texto vermelho 14/500.
- **Texto:** azul, 14/500, para ações terciárias.

### Badges de status
Pílula de canto 12px, padding 4px 10px, 12/500. Fundo na cor do estado a 20% e texto na versão
escura do estado (aberta #047857, pausada #92400E, fechada #B91C1C; no escuro #34D399, #FBBF24,
#FCA5A5).

### Cards
Superfície branca (#1F2937 no escuro), canto 12px, padding 20px (24px no card da senha), sombra
ambiente. Conteúdo empilhado com gap 16px.

### Inputs
App: preenchido em #F9FAFB, borda 1px #E5E7EB, canto 10px, padding 14px 16px, foco com borda azul
de 2px, erro em #EF4444. Web: fundo da superfície, borda 1px #7B8494, canto 8px, padding 12px
16px, foco com borda azul. Rótulo 14/500 acima do campo, hint 12px em ardósia.

### Avisos (notice)
Bloco de canto 12px, padding 12px 16px, fundo do estado a 12–16% com borda do estado a 40–50%.
Usado para pausa, fechamento e mensagem de status com horário de retorno.

### Cartão da senha (signature)
Card centralizado: logo da fila (64px, círculo; fallback é a inicial sobre `--brand`), rótulo
"SUA SENHA" 12/500 com tracking 1px, número `#N` em Ticket (48/800) azul, nome da fila 14px,
posição e espera estimada em linhas 14px rótulo/valor. Sem estimativa no modo hora marcada.

### Tela "É a sua vez" (signature)
Página inteira em verde forte (#047857), texto branco, conteúdo centralizado com gap 16px: ícone
de confirmação grande, "É a sua vez" 24/700, nome da fila, senha 18/600, instrução 14px e
cronômetro desde a chamada. Anúncio `aria-live="assertive"` e vibração/som acompanham.

### Opção de horário
Cartão de canto 8px, borda #7B8494, horário 18/700 e info 12px; selecionado ganha borda e anel de
2px na `--brand`; cheio/passado fica a 55% de opacidade e não é clicável.

### Movimento
Entradas curtas: `fade-in` 220ms ease-out (6px de subida) e `pop` 280ms (escala 0.8 a 1) na web;
transições de 200–250ms no app (`AnimatedSize` dos grupos, passos do wizard). Skeleton pulsa em
1,1s. `prefers-reduced-motion` e `disableAnimations` zeram tudo.

## Do's and Don'ts

### Do:
- **Do** dar a cada tela do cliente um único protagonista (senha, posição ou "É a sua vez") e
  recuar o resto para 14px ou menos.
- **Do** ler cores do tema pela paleta (`context.qio`, `var(--...)`), nunca hex solto em widget
  ou componente.
- **Do** acompanhar toda cor de estado com texto e, na chamada, com vibração/som/anúncio.
- **Do** manter o contraste AA: texto secundário em #5B6472 (claro) / #A3ABB8 (escuro), contorno
  de controle em #7B8494.
- **Do** usar `ensureContrast` ou `safeBrandColor` sempre que a `brandColor` da fila tocar texto
  ou fundo.
- **Do** desenhar claro e escuro juntos e testar com texto 2.0x e 320px de largura.

### Don't:
- **Don't** usar gradientes, hero roxo, glassmorphism ou qualquer ornamento de SaaS genérico.
- **Don't** usar emoji como ícone (os ✓, ℹ️ e ★ atuais da web são dívida a trocar por ícones
  SVG); emoji só dentro de conteúdo do usuário.
- **Don't** empilhar letra miúda, termos legais ou muitos números na mesma tela (efeito app de
  banco).
- **Don't** fazer tabelas e listas em que tudo pesa igual (efeito ERP): métricas têm um número
  destaque e o resto recua.
- **Don't** adicionar sombra maior que `0 2px 8px` nem sombra em botão, input ou AppBar.
- **Don't** introduzir uma segunda família tipográfica nem usar 48/800 fora da senha.
- **Don't** criar cor fora desta paleta nem da lista de 8 `brandColor`.

### Divergências conhecidas entre app e web
O código manda (ver `CLAUDE.md`); estas diferenças existem hoje e devem convergir para o app
quando a tela for tocada:
- Texto principal da web é #000000 (app: #111827).
- Canto de botão/input: web 8px, app 10px.
- Texto do badge "aberta" na web é #065F46 (app: #047857).
- Botão secundário da web tem borda azul (app: #D1D5DB).
- Controles do topo da web têm 40px (mínimo do sistema: 48px).
