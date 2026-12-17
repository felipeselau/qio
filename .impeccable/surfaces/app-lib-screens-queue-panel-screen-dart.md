---
version: 1
slug: "app-lib-screens-queue-panel-screen-dart"
primary_target: "app/lib/screens/queue_panel_screen.dart"
related_targets: ["app/lib/widgets/queue_panel/queue_panel_body.dart","app/lib/widgets/queue_panel/queue_action_bar.dart","app/lib/widgets/queue_panel/current_called_card.dart","app/lib/widgets/queue_panel/waiting_tile.dart"]
---

# Surface brief: painel da fila

Scope: painel da fila (topo, bloco de chamada, listas, pílula de ação, layout largo).
Mode: Operate. Audience: dono e operador no balcão, celular numa mão, 50–200 chamadas/dia.
Job: 1 toque para chamar, 1 toque para fechar; de relance: quem atendo, quantos esperam, próxima senha.
Fonte: docs/redesign/brief-painel.md (confirmado 2026-12-16). Fora: Configurações, Compartilhar,
Histórico, Operadores, web. Intocado: lógica de chamada/desfazer/claim, i18n, ValueKeys.
Decisões do new-work: virada do número = saída para cima + entrada por baixo, 220 ms easeOutCubic
(zero com disableAnimations); senha acesa no bloco escuro = #60A5FA, apagada = #6B7689 (última senha chamada); bloco
#0E1726 no claro e #141E31 no escuro (fio #2A3547). Sistema: The Um Vidro Rule passa a cobrir a pílula
de ação do painel.

## Direction contract

THESIS: O painel da fila é o próprio painel de senha do guichê: um bloco escuro fixo no topo onde a
senha chamada é o maior objeto da tela, e uma única ação flutuante que muda conforme o momento.
Recusa o padrão da categoria: cartão azul de destaque + três botões empilhados com metade
desabilitada.

OWN-WORLD: Chão de guichê #EEF1F5/#0A0E15; bloco de chamada #0E1726 (#141E31 no escuro) de raio 14 com senha Barlow SC
600 de 96 sp acesa em #60A5FA ou apagada em #6B7689; fila de espera em células brancas coladas com
fio de 1 px e senha tabular de 22 sp à esquerda; lâmpada de estado no título; pílula de vidro
inferior com ação azul cheia; sem cor da fila no painel (desvio aceito: o tique viraria barra lateral, recusada pelo craft floor).

STORY: O operador abre a fila, vê a última senha apagada e "Próxima: 43 · Nome" na faixa do bloco e "Chamar próximo" na pílula. Toca;
o 43 sobe aceso no bloco, a pílula vira Atendido + Não compareceu. Toca Atendido, o bloco apaga na senha 43 e
mostra "Próxima: 44 · Nome". Linha da lista tocada abre Chamar agora, Mover para o fim, Ligar.

FIRST VIEWPORT: Topo 56 dp: voltar, nome + lâmpada + grupo, Adicionar pessoa, ⋮. Bloco escuro de
altura fixa (~212 dp) a 16 dp das margens: rótulo, senha 96 sp, nome e tempo, Chamar de novo.
"Na fila · 12" e células de 64 dp. Pílula de vidro centralizada a 12 dp do fundo, largura máx. 420.

FORM: Painel de senha estendido ao painel da fila; seed: none (pinned) "Pílula de vidro", "Painel sempre fixo", "Duas colunas" (respostas confirmadas) e brief §3 "Painel de senha".

FINISH: "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"
