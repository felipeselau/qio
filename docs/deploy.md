# Deploy e CI/CD

Tudo sai pelo GitHub Actions a partir de `main`. **Não existe staging**: a validação é
testes + emulators + `firebase deploy --dry-run`; o primeiro ambiente real é `qio-app`.

## 1. O que existe

| Peça | Gatilho | O que faz |
| --- | --- | --- |
| `ci.yml` | PR e push em `main` | flutter (format, analyze, test, goldens), web (lint, test, build), functions (test), rules (emulators); APK debug em PR que mexe em `app/android`/pubspec |
| `ci.yml` → `deploy-web` | push em `main` com CI verde | Publica **os dois sites**: `hosting:qio` (cliente, `web/dist`) e `hosting:qio-app` (app do dono em Flutter web, `app/build/web`) |
| `deploy.yml` | manual (`workflow_dispatch`) | Testes do alvo → dry-run → deploy real (se `dry_run=false`). Functions, rules, índices e hosting avulso |
| `release-apk.yml` | manual | APK de release assinado → artefato e GitHub Release `app-v<nome>-<build>` |
| `.github/actions/firebase-setup` | (composite) | `firebase-tools@15.33.0` + autenticação (WIF, `GCP_SA_KEY` ou `FIREBASE_TOKEN`) |
| `.github/scripts/deploy-target.sh` | (script) | Alvo → `firebase deploy --only ...` na ordem certa |

Functions e rules **nunca** publicam sozinhas no merge: exigem `/deploy` (ou `gh workflow run`).
Sem aprovação manual (projeto solo): `dry_run=false` publica direto depois dos testes e do dry-run.

### Alvos do `deploy.yml`

`functions` | `rules-rtdb` | `rules-firestore` | `rules-storage` | `indexes` | `hosting` |
`hosting-app` | `all-ordered`. `all-ordered` exige `backfill_done=true`.

Testes por alvo (job `test`, sem credenciais): `functions`/`all-ordered` rodam `functions` +
`rules-tests` completo; rules rodam `npm run test:rules`; `hosting` faz lint + build do web;
`hosting-app` faz `flutter build web --release --pwa-strategy=none`; `indexes` não testa.

### Ordem do `all-ordered`

`indexes` → `functions` → (backfill manual) → `hosting:qio` → `hosting:qio-app` → `database` →
`firestore:rules` → `storage`. Segue o CLAUDE.md (functions → backfill → hosting → rules do RTDB
→ rules do Firestore). `--force` só no deploy real de `functions`/`all-ordered` (apaga do
projeto qualquer função que não existe mais no código).

### Hosting: dois sites

| Site | URL | Conteúdo |
| --- | --- | --- |
| `qio` | https://qio.web.app | página do cliente (`web/dist`, com as `vars.VITE_*`) |
| `qio-app` | https://qio-app.web.app | app do dono em Flutter web (sem `USE_EMULATORS`) |

O Flutter web não gera nomes com hash, então `firebase.json` serve tudo com `no-cache`.

## 2. Configuração (uma vez)

### 2.1 Service account do deploy

Console GCP do `qio-app` → IAM → Service accounts → criar `github-deploy` com os papéis:

- Firebase Admin (`roles/firebase.admin`)
- Cloud Functions Admin (`roles/cloudfunctions.admin`)
- Service Account User (`roles/iam.serviceAccountUser`)
- Cloud Run Admin (`roles/run.admin`), Eventarc Admin (`roles/eventarc.admin`)
- Cloud Scheduler Admin (`roles/cloudscheduler.admin`)
- Artifact Registry Administrator (`roles/artifactregistry.admin`)
- Cloud Build Editor (`roles/cloudbuild.builds.editor`)
- Service Usage Consumer (`roles/serviceusage.serviceUsageConsumer`)
- API Keys Viewer (`roles/serviceusage.apiKeysViewer`)

Fonte: firebase.google.com/docs/projects/iam/permissions e
docs.cloud.google.com/functions/docs/reference/iam/roles. Se um deploy falhar com
`PERMISSION_DENIED`, o log diz a permissão que falta; acrescente o papel e rode de novo.

Crie uma chave JSON, grave como secret e **apague o arquivo**:

```bash
gh secret set GCP_SA_KEY < ~/Downloads/qio-app-xxxx.json && rm ~/Downloads/qio-app-xxxx.json
```

Com `GCP_SA_KEY` o dry-run e o deploy usam a mesma conta. Opcional, mais seguro: WIF
(`vars.GCP_WORKLOAD_IDENTITY_PROVIDER` + `vars.GCP_SERVICE_ACCOUNT`) tem precedência sobre a
chave; uma conta só leitura para o dry-run (`vars.GCP_RO_*` ou `secrets.GCP_RO_SA_KEY`) também.
`FIREBASE_TOKEN` é o último fallback (obsoleto).

### 2.2 Assinatura do APK

Secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
`ANDROID_KEY_PASSWORD`, gerados do `app/android/release.keystore` + `key.properties` locais
(mesma chave dos APKs já instalados; perder a chave impede atualizar o app). Guarde uma cópia
do keystore fora do Mac (gerenciador de senhas).

### 2.3 Variáveis do build do web

`vars.VITE_RECAPTCHA_SITE_KEY`, `VITE_VAPID_KEY`, `VITE_MEASUREMENT_ID`, `VITE_OWNER_APP_URL`,
`VITE_PRIVACY_CONTACT` (Settings → Variables).

## 3. Como usar

No Claude Code (comandos em `.claude/commands/`):

| Comando | Faz |
| --- | --- |
| `/deploy functions` | testes + dry-run + deploy das functions; acompanha até o fim |
| `/deploy rules-firestore dry` | só valida |
| `/apk` | APK assinado + GitHub Release (`/apk test` = só artefato, `/apk pre` = pré-lançamento) |

Equivalente direto:

```bash
gh workflow run deploy.yml --ref main -f target=functions -f dry_run=false
gh workflow run release-apk.yml --ref main -f publish=true
gh run watch $(gh run list --limit 1 --json databaseId -q '.[0].databaseId') --exit-status
```

Os sites não precisam de comando: merge em `main` publica. Para republicar sem merge:
`/deploy hosting` ou `/deploy hosting-app`.

Release do APK: suba `version:` em `app/pubspec.yaml` (o `+build` sempre sobe) num PR; depois do
merge, `/apk`. Se existir `docs/releases/v<nome>.md`, ele vira a nota da release.

## 4. Checklists

### Antes

- [ ] `main` verde no CI (flutter, web, functions, rules).
- [ ] Dry-run do alvo passou.
- [ ] Backup recente do Firestore (`docs/backup.md`); para mudança de rules/dados do RTDB,
      `ops/backup-rtdb.sh`.
- [ ] Ordem de deploy da feature relida no CLAUDE.md (cada seção traz a sua).
- [ ] Mudança em `functions/.env` conferida (`ENFORCE_APP_CHECK*` seguem `false` salvo rollout
      planejado, `docs/APPCHECK.md`).
- [ ] Orçamento/alertas ativos (`docs/monitoring.md`).

### Depois

- [ ] Functions: `firebase functions:list --project qio-app` (todas `ACTIVE`, runtime nodejs22);
      logs sem erro (`firebase functions:log` ou Cloud Logging) por alguns minutos.
- [ ] Fluxo de ponta a ponta: abrir `https://qio.web.app/q/<fila>`, entrar na fila, chamar no
      app, finalizar.
- [ ] Hosting: confira o bundle publicado em `qio.web.app` (hash do `index-*.js`).
- [ ] Rules: tente uma leitura/escrita negada pelo cliente e uma permitida.
- [ ] Índices: console Firestore -> Índices com estado `Ready`.
- [ ] Alertas de erro do Cloud Monitoring sem disparo.

## 5. Backfills (manuais, fora do workflow)

Credencial Admin, ex. `GOOGLE_APPLICATION_CREDENTIALS` e `GOOGLE_CLOUD_PROJECT=qio-app`:

```bash
node functions/scripts/backfill-public.js          # public/ para entries existentes
node functions/scripts/backfill-waiting-count.js   # contador de espera
```

Rode depois das functions e antes de hosting/rules.

## 6. Rollback

| Alvo | Como |
| --- | --- |
| Hosting (qualquer site) | Console -> Hosting -> escolha o site -> Histórico de versões -> **Rollback**; ou `firebase hosting:clone qio:<VERSION_ID> qio:live` |
| Functions | `git revert` do commit e novo deploy do alvo `functions` (não há rollback nativo). Para uma função com defeito, `firebase functions:delete <nome>` só se nada depender dela |
| Rules (RTDB, Firestore, Storage) | `git revert` e redeploy do alvo da rule. Console -> Rules mostra o histórico e permite republicar uma versão anterior |
| Índices | Aditivos; remover só se necessário, pelo console (remover derruba consultas que dependem deles) |
| Dados | Restaurar backup em banco **novo** (`docs/backup.md`) |
| App (APK) | Redistribuir o APK anterior; o app antigo continua compatível com as rules novas salvo nota em contrário no CLAUDE.md |

Antes de reverter rules, lembre da ordem: reverter rules **antes** de reverter hosting/app
quando a rule nova bloqueia o cliente, e o contrário quando a rule antiga bloqueia o
cliente novo.

## 7. O que o CI NÃO faz

- Não publica functions, rules nem índices no merge (só via `/deploy`).
- Não roda backfills nem rollback automático.
- Não publica na Play Store (o APK sai em GitHub Release).
- Não cria/ativa App Check, Cloud Scheduler, orçamento, alertas, Analytics (console).
- Não tem staging nem smoke test pós-deploy.

## 8. Ações manuais acumuladas do roadmap

Marque conforme concluir. Use o alvo indicado do workflow ou o comando equivalente.
Conferir antes se já foi feito: `firebase functions:list --project qio-app`.

### Functions (alvo `functions`; ou `--only functions:<nome>`)

- [ ] `joinQueue` (claim/atualizações do join, slots, capacidade) -> antes das rules do RTDB.
- [ ] `resolveSlug` (callable nova).
- [ ] `findCustomerData`, `exportCustomerData`, `eraseCustomerData` (DSR; `ENFORCE_APP_CHECK_DSR=false`;
      `DSR_HASH_PEPPER` opcional como segredo, ver `functions/.env`).
- [ ] `expireStaleEntries` (agendada; exige Cloud Scheduler / Blaze).
- [ ] `onQueueOpened` (trigger RTDB; avisos "me avise quando abrir").
- [ ] `mirrorQueueToRtdb`, `mirrorOperatorToRtdb` (#164; triggers Firestore -> RTDB; antes de qualquer
      APK; `--only functions:mirrorQueueToRtdb,functions:mirrorOperatorToRtdb`; só escrevem no RTDB,
      rollback = `firebase functions:delete` das duas só vale enquanto o APK distribuído for anterior à
      1.5.0; com o APK 1.5.0 em uso, as duas são obrigatórias).
- [ ] `deleteQueue`, `deleteAccount` (antes de distribuir o APK; `ENFORCE_APP_CHECK_DELETE=false`).
- [ ] Demais já documentadas: `submitFeedback`, `updateServiceEstimate`, `evaluateQueueAlerts`,
      `applyQueueSchedules`, `syncPublicTicket` (roteador único de `entries/{id}`: sync do
      `public`, push de nova entry, "é a sua vez" e "você é o próximo"),
      `reconcileWaitingCounts`, `purgeOldHistory`, `addManualEntry`.
      Um deploy completo de `functions` cobre todas.
- [ ] Consolidação dos triggers de entries (#165): o deploy completo de `functions` apaga
      `onEntryCalled`, `onEntryJoined` e `onQueueAdvanced` (ver CLAUDE.md, "Estrutura das
      functions"). Sem TTY o CLI recusa apagar funções; por isso `deploy-target.sh` passa
      `--force` **só** no deploy real (não no dry-run) dos alvos `functions` e `all-ordered`,
      nunca em rules/hosting/índices. Atenção: `--force` remove do projeto **qualquer** função
      que não exista mais no código, não só estas três. A remoção das 3 antigas é um passo
      único, no primeiro deploy após o merge. Durante a transição (segundos) o push de "nova
      entry" (`onEntryJoined` não tem dedupe) e o de "é a sua vez" podem chegar duplicados;
      "você é o próximo" é protegido por `nextNotifiedAt`. Não use `--only functions:syncPublicTicket`
      isolado (as antigas continuariam e duplicariam push até serem apagadas).

### Rules e índices

- [ ] Rules do RTDB (`database.rules.json`), por último entre functions/hosting.
- [ ] Rules do Firestore (`firestore.rules`); antes do APK que grava campos novos
      (`groupId`, `recalls`/`skips`, alertas, slots).
- [ ] Rules do Storage (`storage.rules`) se mudaram.
- [ ] Índices do Firestore (`firestore.indexes.json`), incl. `history: result ASC,
      finishedAt DESC` e os mais novos.

### Hosting, backfill e APK

- [ ] Hosting (`qio.web.app` e `qio-app.web.app`): automático no merge em `main` (exige `GCP_SA_KEY`).
- [ ] Backfill de `public/` e do contador de espera (seção 5), se faltarem dados.
- [ ] APK: `/apk` (GitHub Release) e distribuição;
      depois das functions e rules correspondentes.
      **APK 1.5.0 exige `mirrorQueueToRtdb` e `mirrorOperatorToRtdb` no ar antes de ser
      distribuído** (#164 etapa 2): ele só escreve no Firestore nos setters de fila/operador;
      sem os triggers o RTDB (e a web) ficam desatualizados. Confira com
      `firebase functions:list --project qio-app`. APK antigo segue funcionando.
- [ ] Atualizar `web/public/.well-known/assetlinks.json` com o SHA-256 da chave de release.

### Console / ações do dono

- [ ] App Check: ativar e medir antes de `ENFORCE_APP_CHECK=true` (`docs/APPCHECK.md`).
- [ ] Teste manual do push em segundo plano (`docs/FCM.md`).
- [ ] Alertas de erro, uptime check, orçamento e Analytics (`docs/monitoring.md`).
- [ ] Backups agendados do Firestore (`docs/backup.md`, seção 7).
- [ ] Criar a service account e o secret `GCP_SA_KEY` (seção 2.1).
