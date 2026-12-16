# Inventário crítico do redesign

Data: 2026-12-16. Base: render real (Flutter web nos emulators + universo demo, 390×844, Chromium
headless) e leitura do código. Decisões de partida: `docs/adr/0001-barra-flutuante-de-vidro.md` e a
sessão de alinhamento (Q1–Q20). Termos: `GLOSSARY.md`.

Personas renderizadas: Helena (padaria, dono simples, 2 filas), Marcos (rede de óticas, 20 filas em
grupos), Ana (operadora em 4 estabelecimentos), Lívia (conta nova, escuro). Web do cliente: landing,
entrada, senha, widget, link inválido. **Não renderizados** (lidos só no código): "É a sua vez",
avaliação, "Você saiu", fila pausada/fechada na web, `data_subject_screen`, diálogos do painel.

Severidade: **P0** impede a tarefa · **P1** confunde ou atrasa muito · **P2** incômodo com
contorno · **P3** acabamento.

## Placar geral (Nielsen, 0–4)

| # | Heurística | App | Web | Motivo principal |
|---|---|---|---|---|
| 1 | Visibilidade do estado | 3 | 3 | Status por badge bom; Métricas fica >10 s em skeleton sem progresso |
| 2 | Linguagem do mundo real | 2 | 3 | "0 pessoa esperando", "Fuso America/Sao_Paulo", selo "Balcão" em fila chamada Balcão |
| 3 | Controle e liberdade | 3 | 3 | Desfazer de 5 s no painel; tour sem "não mostrar de novo" que persista |
| 4 | Consistência | 1 | 2 | Seleção em verde de sucesso, 3 tipos de seletor, QR que abre Configurações, senha azul sob marca laranja |
| 5 | Prevenção de erro | 3 | 3 | Atendido/Não compareceu aparecem mesmo sem ninguém chamado |
| 6 | Reconhecer em vez de lembrar | 2 | 3 | Navegação escondida em 4 ícones sem rótulo na AppBar |
| 7 | Flexibilidade e eficiência | 2 | n/a | Rede com 20 filas rola ~2.400 px de cards altos; sem atalho de "chamar" na lista |
| 8 | Estético e minimalista | 1 | 3 | Métricas com ~15 blocos de mesmo peso; Configurações com 15 cards soltos |
| 9 | Recuperação de erro | 3 | 3 | Mensagens claras; link inválido sem ação de saída |
| 10 | Ajuda | 2 | 3 | Tour genérico ("Crie sua primeira fila" para quem já tem filas) |
| | **Total** | **22/40** | **26/36** | App: aceitável, precisa de redesign estrutural. Web: boa base, falta coerência |

## Problemas transversais (valem para todas as telas)

- **T1 · P1 · Navegação escondida.** Grupos, Métricas, Selecionar e Conta são ícones de 40 px sem
  rótulo na AppBar da home; "Entrar como operador" está dentro do avatar. Resolve com a barra
  flutuante (ADR 0001).
- **T2 · P1 · Verde de sucesso usado como "selecionado".** Chips (histórico, métricas, cartaz,
  idioma) e segmented (aparência) usam #10B981 com ✓, competindo com o verde de "Aberta/Atendido".
  Seleção precisa de cor própria (marca), não de estado.
- **T3 · P2 · Três controles para a mesma ideia.** FilterChip com fundo rosado do Material 3
  (#FFF8FF, fora da paleta), SegmentedButton e ChoiceChip convivem para "escolha um".
- **T4 · P1 · Sem hierarquia de leitura.** Cards brancos idênticos de 12 px para tudo (fila,
  configuração, métrica, operador); nada se destaca. É o efeito "painel de ERP" vetado no `DESIGN.md`.
- **T5 · P2 · Alvos de toque de 40 px** na AppBar (Voltar, ações) e nos controles do topo da web;
  o sistema pede 48.
- **T6 · P2 · Tour desalinhado.** Home mostra "1 de 3 · Crie sua primeira fila" a donos com filas;
  painel tem tour próprio; ambos voltam a cada login no Flutter web.
- **T7 · P2 · Ação duplicada em estados vazios.** Conta nova e Grupos mostram botão "Criar" e FAB
  "+" ao mesmo tempo.
- **T8 · P3 · Emoji como ícone** na web (ℹ️ do aviso, ✓ e ★), contra o `DESIGN.md`.

## App do dono/operador (16 telas)

| Tela | Nota | Principais achados | Destino |
|---|---|---|---|
| `login_screen` | Boa | Limpa, logo correto. Slogan "Sistema de filas inteligente" genérico. Alvo do olho 40 px | **Manter** (refazer no mundo novo) |
| `home_screen` | Fraca | T1, T7. Card de fila com 120 px para 3 informações + "Criada em" irrelevante no dia a dia. 20 filas = ~17 telas de rolagem. "0 pessoa esperando" (P2, gramática). Operador puro vê ícone de Métricas e FAB "Criar fila" sem contexto. Pausar/QR no card competem com abrir | **Dividir** → aba **Filas** (lista densa, grupos como seções, busca) |
| `groups_screen` | Ok | Vazio com 2 CTAs (T7). Gerenciar grupos é tarefa rara | **Fundir** em Filas (sheet "Gerenciar grupos") |
| `queue_panel_screen` | Boa base | Card "Chamando agora" (operador) é a melhor tela do app. Problemas: Atendido/Não compareceu visíveis e "desabilitados" sem chamado (P1); 3 botões empilhados ocupam ~180 px fixos (P2); banner de meta em risco empurra o essencial (P2); selo "Balcão" para entrada manual colide com fila de nome "Balcão" (P1, ver glossário); tempo "48 min" sem rótulo; posição não aparece na lista | **Manter**, redesenhar com ação flutuante própria |
| `queue_settings_screen` | Fraca | 15 cards sem seções; mistura compartilhar (QR), equipe, privacidade, funcionamento, identidade e ações destrutivas. "QR code da fila" no menu do painel abre esta tela (P1). Link copiável duas vezes | **Dividir**: "Compartilhar" (QR, link, cartaz) vira tela própria; Configurações em seções |
| `edit_queue_screen` | Ok | 3 campos + Salvar; texto de ajuda técnico sobre estimativa automática | **Fundir** em Configurações (seção "Sobre a fila") |
| `alerts_settings_screen` | Fraca | Dois interruptores parecidos ("nesta conta" / "desta fila") e regras escondidas até ligar | **Fundir** em Configurações (seção "Alertas", regras inline) |
| `operators_screen` | Ok | Código grande e claro. 4 ações no cartão do convite (Copiar, Compartilhar, Revogar, Gerar novo) | **Manter**, reduzir a 2 ações + menu |
| `qr_poster_screen` | Ok | Prévia boa. QR azul sob faixa laranja da fila; seleção verde (T2) | **Manter** dentro de Compartilhar |
| `history_screen` | Ok | 8 chips em 3 linhas para período + resultado (P2); resumo em grade irregular | **Manter**; período e resultado como 2 seletores compactos |
| `metrics_screen` | Fraca | >10 s em skeleton sem progresso (P1). ~15 seções e ~7 telas de rolagem, todas com o mesmo peso (P1, T4). Tabelas cortadas na horizontal. Barras de "taxa por faixa" com laranja de destaque sem legenda | **Dividir** → aba **Métricas** com resumo de 1 tela + abas internas (Espera, Equipe, Desistências, Metas) |
| `account_screen` | Ok | "Sair da conta" em vermelho sólido (ação não destrutiva com cor de perigo, P2). Aparência em segmented e idioma em chips (T3) | **Manter** → aba **Conta** |
| `join_operator_screen` | n/v | Acesso escondido no menu do avatar | **Fundir** em Conta ("Entrar como operador") |
| `data_subject_screen` | n/v | Não renderizada; entrada em Conta faz sentido | **Manter** em Conta |
| `create_queue_screen` | Boa | Wizard claro, um passo por decisão. 5 de 7 passos opcionais deixam o caminho longo. "Fuso America/Sao_Paulo" exposto (P2). "Hora marcada" sem horário trava em silêncio até ler o erro pequeno | **Manter**; nome + entrada obrigatórios, opcionais num passo "Ajustes" |
| `queue_created_screen` | Boa | Momento de vitória bem resolvido (✓, QR, compartilhar). Atalhos em chips pequenos | **Manter** |

## Web do cliente

| Fase | Nota | Principais achados | Destino |
|---|---|---|---|
| Landing `/` | Ok | Título forte. CTA preto ("Criar minha fila") fora da paleta da marca; mockup de celular com dados fictícios | Manter, alinhar ao mundo novo |
| Entrada | Boa | Logo, status, estimativa e formulário curtos. Estimativa em faixa ("23–45 min") difere da senha ("~32") e do widget ("~37") (P1, confiança) | Manter; uma regra de estimativa |
| Senha | Boa | Senha grande e central. **Número em azul Qio sob marca laranja** (P1, viola The One Brand Rule). Aviso com emoji ℹ️ (T8). "Sair da fila" como link vermelho solto | Manter; senha na cor da fila |
| É a sua vez | n/v | Tela inteira verde fixa (#047857) ignora a cor da fila; ✓ em texto (código) | Manter conceito; ícone SVG |
| Avaliação / Saiu / Pausada / Fechada | n/v | Lidas no código: estrelas ★ em texto, avisos em blocos tonais | Revisar no PR da web |
| Widget `/w/` | Boa | Número grande, sóbrio, bom para TV | Manter |
| Link inválido | Fraca | Mensagem sem ação (nenhum botão ou link para sair dali) (P2) | Adicionar saída |

## Mapa de telas proposto (para aprovar)

```
Barra flutuante (raízes)
├── Filas ─── lista densa (seções por grupo, busca, seleção em lote)
│   ├── [sheet] Gerenciar grupos            ← groups_screen
│   └── Fila (painel) ─ ação flutuante "Chamar próximo"
│       ├── Compartilhar (QR, link, cartaz)  ← QR de settings + qr_poster
│       ├── Histórico
│       ├── Operadores
│       └── Configurações em seções          ← + edit_queue + alerts_settings
├── Métricas ─ resumo + abas internas
│   └── Histórico do grupo
├── Conta ─── perfil, aparência, idioma, entrar como operador, dados de cliente (LGPD), sair, excluir
│   └── ← join_operator, data_subject
└── [+] Criar fila ─ wizard (2 passos + Ajustes opcionais) → Fila criada
Fora da barra: Login
```

16 telas viram 12 destinos (3 raízes, 7 empilhadas, wizard, login); `groups`, `edit_queue`,
`alerts_settings` e `join_operator` deixam de ser telas próprias.

## Decisões tomadas (2026-12-16)

1. Mapa de telas acima **aprovado**.
2. Selo de entrada manual vira **"Adicionada no balcão"** (glossário: "Entrada manual").
3. Estimativa única `~N min` (sem faixa), uma função compartilhada para entrada, senha e widget.
4. Senha, "É a sua vez" e destaques da web na cor da fila (`--brand`, via `safeBrandColor`).
5. Wizard: nome + tipo de entrada obrigatórios, "Ajustes opcionais" numa tela recolhível, revisão.

6. Tour visto vira marca em `owners/{uid}` (Firestore), uma vez por conta; o passo "crie sua
   primeira fila" só aparece para quem tem zero filas. Deploy: rules de `owners` antes do APK.
