# Qio

Sistema de filas presenciais: o dono cria filas e o cliente entra pelo navegador, sem instalar nada.

## Pessoas

**Dono**:
Quem cria e administra filas; é o único que configura, convida operadores e vê métricas.
_Avoid_: Proprietário, owner, administrador

**Operador**:
Pessoa convidada por um dono para atender numa fila específica (chamar, finalizar, adicionar no balcão).
_Avoid_: Atendente, funcionário, staff

**Cliente**:
Pessoa que entra numa fila pelo navegador para ser atendida.
_Avoid_: Usuário, visitante, consumidor

## Fila e atendimento

**Fila**:
Uma linha de espera de um estabelecimento, com QR próprio; o dono pode ter várias.
_Avoid_: Lista, sala

**Senha**:
O número sequencial que identifica o cliente dentro de uma fila.
_Avoid_: Ticket, ficha, número

**Entrada manual**:
Pessoa colocada na fila pelo dono ou operador no próprio estabelecimento, sem usar o celular. Na interface aparece como "Adicionada no balcão".
_Avoid_: Balcão (como selo), avulso

**Hora marcada**:
Modo de fila em que o cliente escolhe um horário diário com capacidade, em vez de entrar por ordem de chegada.
_Avoid_: Agendamento, reserva, slot (na UI)

**Grupo**:
Conjunto de filas de um mesmo dono, para organizar e agir em lote; uma fila está em no máximo um grupo.
_Avoid_: Pasta, loja, unidade

**Painel**:
A tela de operação de uma fila (chamar, finalizar, ver quem espera). Termo interno: na interface ela leva só o nome da fila.
_Avoid_: Balcão, dashboard
