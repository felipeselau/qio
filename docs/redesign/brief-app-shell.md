# Brief: shell do app + aba Filas (redesign)

Status: **confirmado** (2026-12-16). Saída do `/impeccable shape` de 2026-12-16. Base:
`PRODUCT.md`, `docs/redesign/inventario.md`, `docs/adr/0001-barra-flutuante-de-vidro.md`,
`GLOSSARY.md`.

## 1. Trabalho e público
Dono e operador, em pé no balcão, celular numa mão, atendendo gente. Modo **Operate**: achar a
fila, ver quem espera, chamar o próximo. Do dono de 2 filas (padaria) à rede de 20 filas em grupos
(ótica) e ao operador puro de 4 estabelecimentos.

## 2. Resultado
De qualquer lugar do app, em no máximo 2 toques: abrir a fila certa e chamar o próximo. A aba
Filas responde de relance "onde tem gente esperando e onde a fila parou". Verdade do produto: o
cliente está no celular dele, sem app; o que o dono chama aparece na tela do cliente.

## 3. Direção escolhida: "Painel de senha"
Mundo: o painel de LED de senha do banco, da clínica, do INSS. Todo brasileiro conhece o número
grande que troca com um "ding", o guichê ao lado e a fila que anda por número, não por nome.

- **Momento-herói:** a senha chamada. No painel da fila, no card "Chamando agora" e na web do
  cliente, o número é monumental e troca como num painel (flip/troca rápida, sem animação com
  `disableAnimations`).
- **Material:** fundo escuro de painel *só* no bloco de chamada; o resto do app é superfície clara
  e calma. O azul Qio é a cor do "aceso"; a cor da fila (`brandColor`) identifica a fila, não o
  estado.
- **Números:** a senha e as contagens usam numerais tabulares de display, com caráter de painel
  (fonte a escolher no new-work, sem matriz de pontos literal).
- **Disciplinas herdadas dos desafiantes recusados:**
  - *Estado pela forma, não só pela cor:* aberta, pausada e fechada também diferem em forma
    (sinal contínuo, tracejado, apagado), além do texto.
  - *Densidade em células:* a lista de filas é uma grade de linhas compactas, não cards de 120 px.
  - *Mesma escala para comparar:* contagens e barras de filas diferentes usam a mesma escala.
  - *Fio, não sombra:* separação por fios finos e tom; sombra só na barra de vidro.
- **Risco honesto:** é o caminho mais familiar da categoria e pode virar retrô kitsch. A regra que
  segura isso: o painel é uma *ideia de hierarquia* (o número manda), nunca uma fantasia de LED
  (sem pixels, sem vermelho de LED, sem ruído).

## 4. Escopo e limites
- **Neste brief:** a barra flutuante de vidro (Filas · Métricas · Conta + Criar fila), o shell de
  abas e a aba Filas (lista, grupos, busca, seleção em lote, estados vazios).
- **Fora:** painel da fila, Métricas, Conta e web (briefs próprios, mesmo mundo).
- **Intocado:** azul Qio `#2563EB`, símbolo do Q, Inter no logotipo, i18n pt/en/es, regras de
  dados e de negócio.
- **Anti-metas:** glassmorphism fora da barra; LED literal; cards brancos iguais para tudo; ícones
  sem rótulo; verde de sucesso como "selecionado".

## 5. Estados e faixas
- Filas por dono: 0, 1–3, 20 (limite). Grupos: 0, 1–5, até 20. Espera por fila: 0 a 60+.
- Estados: primeiro acesso (zero filas, um só CTA: criar fila; "entrar como operador" secundário),
  carregando, erro de rede, busca sem resultado, fila pausada/fechada, operador puro (só a seção
  de operador), seleção em lote ativa, texto 2.0x, 320 px, escuro.

## 6. Interação e layout
- **Barra:** pílula de vidro flutuante, centralizada, largura máx. ~420 px, 3 abas com ícone +
  rótulo e o botão "Criar fila" acoplado à direita. Só nas raízes. Some ao empilhar telas. No modo
  seleção, a mesma pílula vira "N selecionadas · Mover para grupo · ✕".
- **Linha de fila (célula):** nome, contagem de espera em numeral de painel (o dado mais
  importante), sinal de estado (forma + texto), cor da fila como marca lateral fina. Toque abre a
  fila; ações rápidas (pausar, QR) vão para um menu, não para a célula.
- **Grupos:** seções com cabeçalho (nome, soma de espera, recolher). "Sem grupo" por último.
  Gerenciar grupos por sheet.
- **Topo:** título "Filas" grande, busca quando há mais de 5 filas, sem ícones soltos.
- **Responsivo:** uma coluna até 600 px; acima, conteúdo centralizado com largura máxima e a barra
  sempre centralizada.

## 7. Restrições e decisões em aberto
- Flutter (Android-first, também web), `QioPalette`/`ThemeExtension`, goldens Ahem 0,5%; claro e
  escuro; WCAG 2.2 AA; alvos de 48 dp; vidro vira sólido com alto contraste ou "Reduzir
  transparência".
- **Para o new-work decidir (não inventar no build):** fonte numérica de painel, paleta neutra
  nova, raio de canto e o material exato do vidro.
- Próximo passo após confirmação: new-work (contrato de direção e `DESIGN.md` novo, substituindo
  "O Balcão Calmo") e então a fundação.
