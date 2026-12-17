# Example: widget_shop

A full example of the database change that `references/database.md` makes. `before/` has an older app's files. `after/` has the same files after those steps. To see every change, run:

```bash
diff -ru "$SKILL_DIR/references/example/before" "$SKILL_DIR/references/example/after"
```

The app has two databases, `primary` and `reports`. In `before/`, `database.yml` calls an app method, `WidgetShop.database_pool_size`. The `default:` block in `after/config/database.yml` is a copy of the gem's template. When they differ, the template wins.

## What changed, and why

| File | Change | Why |
|---|---|---|
| All files | `DATABASE_HOST` and `POSTGRES_HOST` become `DB_HOST`. `DATABASE_USER` becomes `POSTGRES_USER`. | These are the gem's names. |
| `config/database.yml` | The `default:` block is the template's. | Every connection setting now comes from ENV through `EnvValue`. |
| | `pool: <%= WidgetShop.database_pool_size %>` becomes the template's `max_connections:` line, which uses `EnvValue`. | The template line reads `DB_POOL`, or else adds 2 to `RAILS_MAX_THREADS` for background threads. This app runs Rails 8.1, which reads `max_connections`. Step 3 of `database.md` removes the method, because nothing else calls it. |
| | `connect_timeout`, `statement_timeout` and `lock_timeout` become the template's `EnvValue` lines. | The old `ENV.fetch` and literal values gave the same defaults: 15, `15s` and `10s`. |
| | The `<% if ENV.has_key?("POSTGRES_USER") %>` block in `test:` is gone. | Older `rolemodel:github` versions added it. Step 3 of `database.md` removes it. |
| | The `reports` databases, `migrations_paths`, `url:` and `TEST_ENV_NUMBER` stay. | They are the app's own settings. |
| `.devcontainer/devcontainer.json` | `POSTGRES_USER: postgres` is new. | The old file fell back to `postgres` when no user was set. The template has no fallback user. |
| `.devcontainer/compose.yaml` | No change. | No database key needs renaming here. The `postgres` service's `POSTGRES_USER` and `POSTGRES_PASSWORD` belong to the Postgres image, so leave them. The `rails-app` service sets no database keys. |
| `.github/workflows/*.yml` | Only the renames above. | `POSTGRES_USER` and `POSTGRES_PASSWORD` already use the gem's names. |

## What changes when the app connects

Step 4 of `database.md` checks what Rails reads in each place the app runs, with the ENV from the files above. For this example:

| Setup | Change | Why |
|---|---|---|
| No settings | Every database loses `host: localhost` and `username: postgres`. | Expected. With no settings, the app connects through the local socket as the logged-in user, as a new Rails app does. A developer who runs PostgreSQL in Docker adds `POSTGRES_USER` and `POSTGRES_PASSWORD` to `.env.local`. In production, `DATABASE_URL` and `REPORTS_DATABASE_URL` set the connection. |
| Devcontainer | None. | The new `POSTGRES_USER: postgres` in `devcontainer.json` replaces the old fallback. |
| CI | Every database except the `primary` test database changes `username: postgres` to `username: root`. | A fix. `ci.yml` sets `POSTGRES_USER: root`. The old file read `DATABASE_USER`, which CI does not set, so most databases used the fallback `postgres` user. The `primary` test database already used `root`, because its old `rolemodel:github` block read `POSTGRES_USER`. Now every database uses CI's real user. |
| Copilot setup steps | None. | Only the host key was renamed. |
