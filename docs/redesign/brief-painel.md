# Brief: painel da fila (redesign)

Status: **confirmado** (2026-12-16). Saída do `/impeccable shape painel-da-fila`. Base:
`PRODUCT.md`, `DESIGN.md` ("Painel de senha"), `docs/redesign/inventario.md`,
`docs/redesign/brief-app-shell.md`, `GLOSSARY.md`.

## 1. Trabalho e público
Dono e operador, em pé no balcão, celular numa mão. Modo **Operate**, tarefa repetida de 50 a 200
vezes por dia: chamar o próximo, fechar o atendimento, ver quem espera.

## 2. Resultado
Chamar o próximo e fechar o atendimento com 1 toque cada. De relance: quem estou atendendo,
quantos esperam, qual a próxima senha. Verdade do produto: a senha no painel é o mesmo número que
aparece no celular do cliente.

## 3. Direção (mundo "Painel de senha", já estabelecido)
- **Bloco de chamada escuro, altura fixa, sempre presente.** Com chamado: senha acesa em Barlow SC
  monumental, nome, "chamada há 2 min" e "Chamar de novo". Sem chamado: última senha chamada apagada ("—" se
  nenhuma) e faixa "Próxima: 43 · Nome" ("Ninguém na fila" quando vazia, sem pílula). O número troca no lugar (virada rápida), sem a lista pular; sem animação com
  `disableAnimations`.
- **Pílula de vidro flutuante que troca de estado.** Sem chamado: "Chamar próximo". Com chamado:
  "Atendido" (primário) + "Não compareceu". O SnackBar de desfazer (5 s) fica acima da pílula.
- **Tempo de espera:** < 60 min "12 min", < 24 h "1 h 05", ≥ 24 h "Desde 26/11" em alerta; hora
  marcada relativa ao horário ("18:00 · em 15 min" / "agora" / "atrasado 40 min").
- **Tela larga (≥ 900 dp):** topo e corpo em 1100 dp centralizados, coluna esquerda de 400 (bloco +
  botão simples), lista à direita com "Na fila · N · ~X min de espera". Tema escuro: bloco #141E31 com fio #2A3547.
- **Consequência no sistema:** The Um Vidro Rule passa a ser "vidro só nas pílulas flutuantes
  inferiores (abas, seleção, ação do painel)".

## 4. Escopo e limites
- **Dentro:** `queue_panel_screen`, `queue_panel_body`, `queue_action_bar`, `current_called_card`,
  `waiting_tile` e a barra do topo.
- **Fora:** Configurações em seções, Compartilhar, Histórico, Operadores (telas próprias; o painel
  só leva até elas).
- **Intocado:** lógica (desfazer de 5 s, `_claimEntry`, `isMine`, retry de `permission-denied`),
  i18n, `ValueKey`s.
- **Anti-metas:** configurações dentro do painel; botões desabilitados à vista; verde/vermelho
  cheios como fundo de botão; LED literal.

## 5. Estados e faixas
- Espera 0, 1–5 e 60+; com limite, contador "12/40".
- Chamado por mim, por outros operadores, pelos dois.
- Pausada (continua chamando quem já está na fila).
- Fechada: bloco apagado com "Fila fechada"; pílula vira "Reabrir" para o dono; operador sem
  pílula. "Excluir fila" sai do painel e vai para Configurações.
- Hora marcada (horário na linha), meta em risco (linha dentro do bloco, não banner que empurra),
  sem conexão, carregando, operador removido, selo "Adicionada no balcão", nomes longos, texto
  2.0x, 320 px, escuro.

## 6. Interação e layout
- **Topo:** voltar, nome da fila + lâmpada de estado (toque abre a sheet pausar/fechar/reabrir para
  o dono), "Adicionar pessoa" e menu ⋮ (Compartilhar, Histórico, Operadores, Configurações). Grupo
  como subtítulo.
- **Corpo:** bloco de chamada → "Em atendimento por outros" (linhas compactas) → "Na fila · 12".
- **Linha da fila:** célula de 64 dp em blocos de 14 de raio com fio; senha à esquerda em numeral;
  nome + "esperando há 12 min" (ou horário marcado, ou selo de balcão). A ordem é a posição. Tocar
  na linha abre o menu (Chamar agora, Mover para o fim, Ligar); sem botões dentro da linha.
- **Tela larga (≥ 900 px):** à esquerda bloco de chamada + ação fixos; à direita a lista rolando.

## 7. Restrições e decisões em aberto
- 48 dp, WCAG 2.2 AA nos dois temas; vidro vira sólido com alto contraste/"Reduzir transparência".
- Golden `panel_390_*` regenerado; o tour do painel se ancora no `_qrKey`, que vai para o menu
  (re-ancorar).
- Para o new-work decidir: tempo exato da virada do número e cor da senha acesa no bloco escuro.

## Decisão pós-review (#288)

- Critério "bloco vs chão ≥ 3:1" no tema escuro foi **relaxado**: `#141E31` sobre `#0A0E15` dá ~1,2:1 e o fio `#2A3547` ~1,6:1. O bloco não é componente interativo (WCAG 1.4.11 não exige) e o conteúdo dele segue AA. Detalhe em `DESIGN.md` (Painel).
- Tempo de chamada usa a mesma regra da espera (`describeCalled`/`calledText` em `services/wait_text.dart`): minutos, depois "h mm", depois "Chamada desde dd/MM".
