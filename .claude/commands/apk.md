---
description: Gera o APK de release assinado no GitHub Actions (e publica como GitHub Release)
argument-hint: [test|pre]
---

Opções: `$ARGUMENTS` (vazio = release normal; `test` = só artefato, sem release; `pre` = pré-lançamento)

1. Leia `version:` em `app/pubspec.yaml`. Para publicar, a tag `app-v<nome>-<build>` não pode
   existir (`gh release view app-v<nome>-<build>`). Se existir, proponha o bump (nome e `+build`;
   o `+build` sempre sobe) num PR antes; não dispare.
2. Confira `main` local = `origin/main` e CI verde em `main`. Lembre a ordem de deploy: functions
   e rules que o APK novo exige precisam estar no ar antes (seção da feature no `CLAUDE.md`).
3. Dispare:
   - normal: `gh workflow run release-apk.yml --ref main -f publish=true`
   - `test`: `-f publish=false`
   - `pre`: `-f publish=true -f prerelease=true`
4. Acompanhe com `gh run watch <id> --exit-status` em background.
5. Ao fim, mostre o link da release (`gh release view <tag> --json url -q .url`) ou, em `test`,
   `gh run download <id> -n apk -D <scratchpad>`. Nunca baixe o APK para dentro do repo.
