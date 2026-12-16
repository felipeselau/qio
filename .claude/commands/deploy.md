---
description: Dispara o workflow Deploy (Firebase) no GitHub Actions e acompanha até o fim
argument-hint: <functions|rules-rtdb|rules-firestore|rules-storage|indexes|hosting|hosting-app|all-ordered> [dry]
---

Alvo e opções: `$ARGUMENTS`

1. Valide o alvo contra a lista do `argument-hint`. Sem alvo, pergunte qual.
2. Confira que `main` local está igual a `origin/main` (`git fetch` + `git status`) e que o
   último run do CI em `main` passou (`gh run list --branch main --workflow ci.yml --limit 1`).
   O workflow publica o commit de `origin/main`, não o working tree.
3. Releia no `CLAUDE.md` a ordem de deploy da feature envolvida. Se o alvo depende de outro
   (ex.: rules depois de functions), diga isso antes de disparar.
4. Dispare. Com `dry` nos argumentos: `-f dry_run=true`; senão `-f dry_run=false`.
   - `gh workflow run deploy.yml --ref main -f target=<alvo> -f dry_run=<bool>`
   - `all-ordered` exige `-f backfill_done=true`: só passe se o backfill foi feito ou é
     desnecessário (`docs/deploy.md` seção 5); na dúvida, pergunte.
5. Pegue o id (`gh run list --workflow deploy.yml --limit 1 --json databaseId -q '.[0].databaseId'`)
   e acompanhe com `gh run watch <id> --exit-status` em background.
6. Falhou: `gh run view <id> --log-failed` e cite a linha decisiva. Passou: mostre o resumo e
   o checklist "Depois" de `docs/deploy.md` relevante ao alvo.
