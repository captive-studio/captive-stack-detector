# Glossaire — captive-stack-detector

## Stack

Type de framework d'un repo, déterminé à partir du contenu de ses fichiers de configuration.

Valeurs supportées :

| Valeur | Condition |
| --- | --- |
| `rails` | Gemfile présent contenant `gem 'rails'` |
| `node` | package.json présent avec un script `"start"` ou `"build"`, sans dépendance `expo` ; ou Site statique |
| `expo` | package.json présent avec la dépendance `expo` (script `"start"` non requis) |
| `php` | Sans Gemfile, `public/index.php` ou `index.php` présent, même à côté d'un package.json |

Tout autre cas lève `CaptiveStackDetector::UnsupportedStack`, avec une **UnsupportedReason**. Un package.json sans script `"start"` ni `"build"` (package npm, monorepo racine) n'est pas une stack déployable.

_Avoid_ : "type d'app", "langage", "framework détecté"

---

## SPA

Stack `node` sans subtype : le dépôt est buildé (`build` produit `dist/`) puis servi en fichiers statiques, sans process Node au runtime.

_Avoid_ : "static", "site statique", "front Vite"

---

## Site statique

Stack `node` sans subtype d'un dépôt sans Gemfile ni package.json, qui a `public/index.html` ou `index.html` : rien n'est buildé, les fichiers sont servis tels quels. Le backend Supabase se reconnaît à `supabase/config.toml`.

_Avoid_ : "SPA" (une SPA est buildée), "site HTML"

---

## Préfixe public

Préfixe des variables d'environnement que le bundler front d'une stack JS expose au navigateur : `EXPO_PUBLIC_` (expo), `NEXT_PUBLIC_` (next), `VITE_` (vite), dans cet ordre de priorité. `nil` sans bundler front. La plateforme pose sous ce préfixe ce que le front doit lire au build, comme l'URL et la clé publique Supabase.

_Avoid_ : "préfixe Next", "variables front"

---

## UnsupportedReason

Raison pour laquelle un dépôt n'est pas une Stack déployable.

| Valeur | Cas |
| --- | --- |
| `no_manifest` | Ni Gemfile, ni package.json, ni `index.php`, ni `index.html` (racine ou `public/`) |
| `no_php_entry` | composer.json sans `index.php` (racine ou `public/`), ni autre stack reconnue |
| `php_version` | Aucune version de PHP maintenue ne satisfait l'app et ses dépendances verrouillées |
| `wordpress` | WordPress : il écrit médias et extensions sur son disque, qui n'est pas conservé |
| `no_rails` | Gemfile sans la gem `rails` |
| `no_node_entry` | package.json sans dépendance `expo` ni script `start` ou `build` |

---

## StackResult

Résultat complet de la détection, retourné par `CaptiveStackDetector.detect(...)`. Structure :

```json
{
  "type": "rails",
  "subtype": "app",
  "services": {
    "database": "postgres",
    "queue": "redis"
  },
  "worker": { "command": "bundle exec sidekiq" },
  "runtime": { "ruby": "3.4", "node": null },
  "env_vars": { "S3_BUCKET": "placeholder" }
}
```

- `type` — valeur de Stack (`rails`, `node`, `expo`, `php`)
- `subtype` — précision sur le type Rails : `app` (assets présents) ou `api` (pas d'assets). Voir **RailsSubtype**. Pour Node : `server` avec Next, Nuxt, SvelteKit, Remix, l'adaptateur `@astrojs/node`, ou un serveur HTTP (`express`, `koa`, `fastify`, `@nestjs/core`, `@hapi/hapi`) dans `dependencies` ; `nil` pour les fichiers statiques, dont Astro sans adaptateur Node. `nil` pour Expo. Pour PHP : `symfony`, `laravel`, ou `nil` sans framework.
- `services.database` — `"postgres"` si dépendance détectée (`gem 'pg'` pour Rails ; `pg` ou `postgres` (postgres.js) pour Node ; les ORM comme Prisma ou Drizzle ne comptent pas, ils parlent aussi d'autres moteurs), `nil` sinon. Pour PHP, `"postgres"` ou `"mariadb"` (MySQL compris), lu dans la configuration versionnée, à défaut dans les extensions exigées, à défaut dans le code sans framework.
- `services.queue` — `"redis"` si dépendance détectée (`gem 'redis'`, `gem 'sidekiq'` pour Rails ; `redis` ou `ioredis` pour Node), `nil` sinon.
- `worker.command` — commande du worker, par ordre de priorité : ligne `worker:` du Procfile ; `"bundle exec sidekiq"` si `gem 'sidekiq'` ; `"bin/jobs"` si `gem 'solid_queue'` **et** un **SolidQueueUsage**. `nil` sinon. Voir ADR 0002.
- `runtime.ruby` — version Ruby extraite de `.tool-versions`, `nil` si absente.
- `runtime.node` — version Node extraite de `.nvmrc`, `.tool-versions`, ou `package.json engines.node`, `nil` si absente.
- `runtime.php` — version PHP maintenue la plus récente que composer.json, composer.lock, `.php-version` et `.tool-versions` acceptent, `nil` hors PHP.
- `php_extensions` — extensions `ext-*` exigées par composer.json et composer.lock, sans préfixe ni dépendances de développement, `[]` hors PHP.
- `env_vars` — Hash des variables d'environnement requises détectées dans `config/storage.yml` (clé → `"placeholder"`). `{}` si aucune.
- `recommendations` — liste de **Recommandation**, `[]` par défaut et pour tout backend autre que Supabase.

---

## Recommandation

Option d'add-on que la détection propose d'activer, avec sa raison : `Recommendation(addon:, option:, reason:)`, par exemple `addon: "supabase", option: "smtp", reason: "votre code appelle signUp"`. La gem recommande, le dashboard affiche la raison, le provisionnement active l'option.

| Option | Signal |
| --- | --- |
| `smtp` | Le code JS/TS appelle `signUp`, `resetPasswordForEmail`, `signInWithOtp`, `inviteUserByEmail` ou `updateUser({ email`. `signInWithPassword` et `auth.mfa.*` n'envoient pas d'email. |
| `realtime` | Le code JS/TS appelle `.channel(` ou écoute `postgres_changes`. |
| `pg_cron` | Un fichier `.sql` appelle `cron.schedule` ou `net.http_` (pg_net va avec pg_cron). |
| `vault` | Un fichier `.sql` appelle `vault.` (`vault.create_secret`, `vault.decrypted_secrets`…). |

Les sources sont choisies comme pour les variables d'environnement : dépendances, builds, tests et fichiers vendored sont ignorés.

_Avoid_ : "suggestion", "option détectée" (l'option n'est pas active tant que le provisionnement ne l'a pas appliquée)

---

## RailsSubtype

Précision sur une stack Rails indiquant si le repo gère des assets frontend.

| Valeur | Condition |
| --- | --- |
| `app` | Gemfile contient au moins une gem d'assets : `sprockets`, `sprockets-rails`, `propshaft`, `importmap-rails`, `cssbundling-rails`, `jsbundling-rails`, `dartsass-rails`, `tailwindcss-rails` |
| `api` | Aucune gem d'assets détectée |

Le subtype détermine quel Dockerfile est utilisé : `rails-app` (avec pipeline Node) ou `rails-api` (Ruby seul).

_Avoid_ : "mode API", "API-only"

---

## SolidQueueUsage

Preuve qu'une app Rails utilise réellement Solid Queue, au-delà de la gem ajoutée par défaut par Rails 8. Au moins un signal parmi :

- **Tâche récurrente** : `config/recurring.yml` déclare une tâche (tous environnements) autre que `clear_solid_queue_finished_jobs`, générée par défaut.
- **Job applicatif** : `app/jobs/` contient un fichier `.rb` autre que `application_job.rb`.

_Avoid_ : "solid_queue détecté" (la gem seule n'est pas un usage)

---

## FileContents

La gem opère dans deux modes :

**Mode local** (`local_path:`) : la gem lit directement les fichiers depuis le filesystem. Utilisé en CI (workflow `build-app.yml` via `captive-admin app:detect-stack`).

**Mode GitHub** (`github_token:` + `repo:`) : la gem fetche les fichiers via l'API GitHub REST avec le token fourni. Utilisé dans captive-dashboard lors de la création d'une app.

Dans les deux modes, les fichiers lus sont : `Gemfile`, `package.json`, `Procfile`, `.tool-versions`, `.nvmrc`, `config/storage.yml`, `config/recurring.yml`. Le dossier `app/jobs/` est listé (sans lecture du contenu). Pour PHP s'ajoutent `composer.json`, `composer.lock`, `.php-version`, les modèles d'environnement et le `.env` versionné, dont seul le moteur de la base est lu ; sans framework, jusqu'à 50 fichiers `.php`.

---

## UnsupportedStack

Erreur levée quand aucun type supporté ne peut être déterminé à partir des fichiers fournis. Distinct d'une erreur technique : les fichiers ont bien été lus, mais leur contenu ne correspond à aucune stack connue.

_Avoid_ : "UnknownAppType" (terme interne hérité de captive-ruby)
