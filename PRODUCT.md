# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

Duas superfícies de um mesmo produto:

- **App do dono/operador:** Flutter, Android (APK) como alvo principal; também publicado como
  Flutter web em `https://qio-app.web.app` (só login por e-mail/senha; sem push, Crashlytics nem
  Google). iOS existe no código, sem Associated Domains.
- **Página do cliente:** React no navegador (`https://qio.web.app`), PWA instalável sem cache
  offline. Inclui o widget público de espera `/w/{id}` para embed/TV.

## Users

- **Dono do estabelecimento:** de pequeno comércio (padaria, barbearia, food truck, uma pessoa no
  balcão com o celular na mão) a serviços e redes (clínica, cartório, rede de óticas com dezenas de
  filas, grupos, operadores e métricas). Atendidos igualmente; nenhum porte tem prioridade.
  Trabalho: criar filas, imprimir o QR, chamar a próxima pessoa, pausar/fechar, acompanhar espera
  e equipe.
- **Operador:** funcionário convidado por código; chama, marca atendido/não compareceu, adiciona
  gente no balcão. Não vê grupos nem configurações do dono.
- **Cliente final:** pessoa no local que escaneia o QR, entra na fila pelo navegador sem instalar
  nada e sem cadastro (auth anônima), acompanha senha/posição e é avisada quando é a vez.

## Product Purpose

Sistema de filas presenciais. O dono cria a fila no app e gera um QR; o cliente entra pelo
navegador, vê posição e estimativa em tempo real e recebe aviso (alerta na página e push) quando é
chamado. Sucesso: ninguém precisa ficar parado no balcão esperando, e o dono enxerga espera,
atendimento e demanda para dimensionar a equipe.

## Positioning

O cliente entra sem instalar app e sem criar conta: escaneia o QR e já está na fila. Esse é o
diferencial central e toda tela do cliente deve preservá-lo (nada de exigir download, cadastro ou
login para entrar ou acompanhar).

## Operating Context

- Balcão real: dono/operador com o celular numa mão, atendendo gente ao mesmo tempo; ações rápidas
  e reversíveis ("Atendido"/"Não compareceu" com 5 s de desfazer).
- Cliente em pé no local ou por perto, celular qualquer, rede móvel instável, possivelmente com o
  navegador em segundo plano (iOS só recebe push com a PWA instalada).
- Materiais físicos: cartaz em PDF (A4, A5, cartão de mesa) com QR, cor e logo da fila; QR
  impresso precisa continuar válido (`/q/{id}`; link curto `/n/{slug}`).
- Widget `/w/{id}` em TV ou site do estabelecimento.
- Idiomas: pt (referência), en, es. Fuso fixo `America/Sao_Paulo`.

## Capabilities and Constraints

- Cliente: entrar com nome e telefone opcional, senha e posição em tempo real, estimativa, "Você é
  o próximo", sair da fila, avaliação 1–5 estrelas, escolha de horário em filas por hora marcada,
  "me avise quando abrir", recuperar a própria senha por nome + telefone.
- Dono: filas com QR e cartaz, chamar próximo/de novo/agora, mover para o fim, pausar/fechar com
  mensagem e previsão de retorno, limite de espera, horário de funcionamento, slots diários,
  grupos, operadores, entrada manual no balcão, alertas operacionais, metas, histórico, métricas
  de BI (espera, P90, no-show, demanda dia×hora, planejamento de equipe), exportação CSV/PDF,
  direitos do titular (LGPD).
- Identidade por fila: cor (uma de 8 da paleta) e logo; a página do cliente se veste com elas.
- Limites: 20 filas por dono, 20 grupos, 20 horários por fila, nome 1–60, telefone em máscara BR.
- Privacidade: telefone nunca aparece na web nem em `public/`; exportação sem telefone por padrão;
  estabelecimento é controlador, Qio é operador.
- Orçamento de infraestrutura baixo (R$20/mês); sem staging.
- Termos: fila, senha, chamar, atendido, não compareceu, desistiu, pausada, fechada, hora marcada,
  operador, grupo.

## Brand Commitments

- Nome **Qio**. Símbolo: "Q" em anel cuja cauda são pontos esperando a vez (primeiro ponto = a
  próxima pessoa; segundo, 60% de opacidade). Fonte da verdade em `design/brand/` com regras de
  uso (respiro, tamanho mínimo 32 px, `icon-small.svg` abaixo disso, sem girar/esticar/sombra).
- Azul Qio `#2563EB`; Inter como fonte do logotipo.
- Cores e tipografia do código (`QioPalette`, `design/brand/`) mandam sobre qualquer documento de
  design.

## Evidence on Hand

- Nenhum uso real ainda: sem depoimentos, clientes, números de adoção ou imprensa. Não inventar.
- Universo demo no emulator (`docs/demo/README.md`): 7 contas fictícias (padaria, clínica,
  barbearia, cartório, food truck, rede de óticas, conta nova) com ~120 dias de histórico
  simulado. Serve para screenshots e demonstração, nunca como prova de tração.
- Assets de marca em `design/brand/png/`.

## Product Principles

1. Entrar na fila não pode custar nada ao cliente: sem app, sem conta, sem passo extra.
2. O balcão manda: ações do dono/operador são rápidas, de uma mão e desfazíveis.
3. Tempo real honesto: posição e estimativa refletem o estado do servidor; quando não há
   estimativa (hora marcada), não fingir uma.
4. Privacidade por padrão: o mínimo de dado pessoal, nunca exposto ao público.
5. Serve do balcão único à rede: recursos avançados (grupos, BI, operadores) aparecem quando
   usados, sem pesar no fluxo simples.

## Accessibility & Inclusion

- Meta: WCAG 2.2 AA nas duas superfícies.
- O app já testa texto grande (1.0/1.3/2.0x), larguras 320–900 px, `Semantics` e
  `disableAnimations`; alvos de toque mínimos de 48 dp.
- Avisos de chamada não dependem só de som: vibração, texto e push.
