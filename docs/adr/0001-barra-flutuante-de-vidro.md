---
status: accepted
---

# Barra de navegação flutuante de vidro, única entre plataformas

No redesign do app do dono, a navegação passa a ser uma barra inferior flutuante translúcida, com
três abas (Filas, Métricas, Conta) e a ação "Criar fila" acoplada. Ela aparece só nas telas-raiz.
O painel da fila e as telas empilhadas não mostram a barra: o painel ganha a própria ação primária
flutuante no mesmo material. A barra tem um visual só do Qio, igual em Android, iOS e Flutter web,
em vez de seguir o iOS 26 num lugar e o Material 3 Expressive no outro. Duas linguagens dobrariam
o custo e os goldens de um app Android-first. O vidro é um material **funcional**, restrito à barra
e às ações flutuantes, com fallback sólido. A web do cliente não usa vidro (não tem navegação, e
blur pesa em celular barato).

## Consequences

- Isto contradiz de propósito a regra "sem glassmorphism" do `DESIGN.md` anterior ("O Balcão
  Calmo"). O redesign substitui aquele mundo visual; o vidro decorativo continua proibido fora da
  barra e das ações flutuantes.
- Operadores sem filas próprias veem as mesmas três abas. Métricas mostra um estado vazio, para a
  barra não mudar de forma conforme o papel.
