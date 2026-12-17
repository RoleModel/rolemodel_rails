# Database settings

These steps move the app's own `config/database.yml` to the generator's template, and rename the database ENV keys to the gem's names. Every connection setting is read from ENV by `EnvValue`. The steps keep the app's own database names and extra databases.

`$SKILL_DIR/references/example/` has a full example: an older app's `config/database.yml`, devcontainer files and workflows in `before/`, and the same files after these steps in `after/`. Its `README.md` says why each line changed. Read its first table before you start. Make the same kinds of changes to the app's files, and keep the app's own names and databases. The template in the installed gem wins over the example's copy of the `default:` block.

## Before you change anything

1. Read `$T/config/database.yml.tt`. The generator runs it as ERB. Its `<%%=` lines become `<%=` in the app's file, so write them as `<%=`. Lines with `<%= app_name %>` or `solid_databases` make the database names and the Solid databases. Keep the app's own names and databases there.
2. Find the Rails version with `bin/rails -v`. Rails 8.1 and later read `max_connections`. Older Rails read only `pool`, so below 8.1 write `pool:` where the template has `max_connections:`.
3. Save what Rails reads now, for the check in Step 4. First run the searches in Step 1, without renaming anything yet. They find each place that sets database keys, and the keys that each app method in `database.yml` reads.

   Save this shell function in `tmp/db_config.sh`. It prints what Rails reads for every database in every environment, one line each. It removes the database keys that your shell sets, so only the keys you pass count. It drops keys with no value, treats `pool` and `max_connections` as one key, and sorts the keys, so `diff` shows only real changes. `RAILS_ENV=test` keeps dotenv from loading `.env.local`. If an app method reads a key that does not start with `POSTGRES_`, `DATABASE_`, `DB_`, `PG` or `RAILS_MAX_THREADS`, such as `GOOD_JOB_MAX_THREADS`, add it to the `grep` pattern. Run `source tmp/db_config.sh` in each new shell before you call `db_config`.

   ```bash
   db_config() {
     env $(env | grep -oE '^(POSTGRES_|DATABASE_|DB_|PG|RAILS_MAX_THREADS)[A-Z_]*' | sed 's/^/-u /') \
       RAILS_ENV=test "$@" \
       bin/rails runner 'ActiveRecord::Base.configurations.configurations.each { |c| next if c.env_name == "default"; h = c.configuration_hash.compact; h[:max_connections] = h.delete(:pool) if h.key?(:pool) && !h.key?(:max_connections); puts "#{c.env_name}.#{c.name}: #{h.sort.to_h}" }'
   }
   ```

   Run it with no settings, and once for each place that sets database keys (the devcontainer, CI and any other workflow), with that place's keys under their old names. The generator stopped loading `env.rb`. If `env.rb` is still there, add `RUBYOPT=-r./env` to each of these runs, so Rails reads `env.rb` as it did before the generator:

   ```bash
   source tmp/db_config.sh
   db_config RUBYOPT=-r./env > tmp/db-before-none.txt
   db_config RUBYOPT=-r./env POSTGRES_HOST=postgres POSTGRES_PASSWORD=password > tmp/db-before-devcontainer.txt
   ```

## Step 1: Find the database keys that the app uses

Search these places:

```bash
grep -rnE 'POSTGRES_|DATABASE_|DB_|PG[A-Z]+|RAILS_MAX_THREADS' \
  config/database.yml env.rb .devcontainer .github/workflows config/deploy.yml app.json \
  $(find . -maxdepth 1 -name '.env*' -type f) bin/setup bin/docker-setup README.md docs 2>/dev/null
```

The search above does not look inside app methods. Open each app method that `database.yml` calls, for example a pool size method in `config/application.rb`, and read its body, and the body of each method it calls. List every ENV key it reads, such as `GOOD_JOB_MAX_THREADS` or `GOOD_JOB_QUEUES`, and add each one to the `grep` pattern in `tmp/db_config.sh` (Before you change anything, item 3).

Also read the env of any shared workflow that `.github/workflows` calls with `uses:`. Those keys count as CI's keys when you run `db_config` for CI. Do not edit the shared workflow. For example, `RoleModel/actions/.github/workflows/rails-ci.yml` sets `POSTGRES_USER` and `POSTGRES_PASSWORD`. To read `uses: OWNER/REPO/PATH@TAG`, run:

```bash
gh api "repos/OWNER/REPO/contents/PATH?ref=TAG" --jq .content | base64 -d
```

Rename each old key to the gem's key everywhere it is set or read. These are the old keys seen in RoleModel apps. Any other key that the old `default:` block reads for a connection setting is renamed the same way, to the key that the template's line for that setting reads.

| Old keys seen in RoleModel apps | Gem key |
|---|---|
| `POSTGRES_HOST`, `DATABASE_HOST` | `DB_HOST` |
| `POSTGRES_PORT`, `DATABASE_PORT` | `DB_PORT` |
| `DATABASE_USER`, `DATABASE_USERNAME` | `POSTGRES_USER` |
| `DATABASE_PASSWORD` | `POSTGRES_PASSWORD` |
| `DATABASE_POOL`, `DB_POOL_SIZE` | `DB_POOL` |

Rules:

- Keep `DATABASE_URL` and `<NAME>_DATABASE_URL`. Rails reads them by name.
- Keep `PGHOST`, `PGUSER` and the other `PG*` keys. The PostgreSQL client library reads them by itself, and so does `psql`.
- Do not change the `environment:` of a `postgres` service in a Docker Compose file. The Postgres image reads `POSTGRES_USER` and `POSTGRES_PASSWORD` there.
- A variable that only one shell script sets and reads is not an app setting. Leave it. Example: `POSTGRES_PORT=5432` at the top of a `bin/` script.
- Production values live outside the repo, for example in Heroku config vars, Kamal secrets or Cloud 66. Do not change them.

## Step 2: Replace the fallbacks that go away

The template has no default user. With no `POSTGRES_USER` and no `DB_HOST`, PostgreSQL connects through the local socket as the user who is logged in. With `POSTGRES_USER` set and no `DB_HOST`, it connects to `localhost`. An old line such as `ENV.fetch('POSTGRES_USER') { 'postgres' }` connected as `postgres` with no setting. A database key that `env.rb` set, such as `ENV['POSTGRES_USER'] ||= 'postgres'`, is a fallback of the same kind.

For each fallback in the old files, find each setup that relied on it, and set the key there:

- The devcontainer: add the key to `containerEnv` in `.devcontainer/devcontainer.json`.
- CI: add the key to the workflow `env:`.
- Developer computers: do not edit. Note the lines that each developer must add to `.env.local`, for example `POSTGRES_USER=postgres`.

Do not put the fallback back into `database.yml`.

## Step 3: Change config/database.yml

1. Replace the `default: &default` block, and the comment above it, with the template's. Copy each line, with the two changes from Before you change anything, items 1 and 2: write `<%%=` as `<%=`, and below Rails 8.1 write `pool:` for `max_connections:`. Remove every old line that sets a key that the template's default block sets. For any other key in the old default block, such as `sslmode`, ask the user (see the end of this step). Every setting that the template's default block sets uses the template's `EnvValue` line, whatever the old file had there: a literal value, `ENV.fetch`, `ENV[]` or an app method. For example, `statement_timeout: 15s` becomes the template's line. If the old line called an app method, item 5 says whether the method stays.
2. In every other block that has `<<: *default`, look at each key that the template's default block sets, and at `pool`. Remove the key when its value is a copy of the old default block's line. Keep a value that differs from the old default line, such as a replica's own host or user, and ask the user whether it should read its own ENV key. A block without `<<: *default` keeps all its keys: ask the user whether it should use `*default`.

   Then pull duplicates up into the default block. Remove any key that gives the same value as the new default block, such as `encoding: unicode`. If every block that uses `*default` sets a key to the same value, move that key into the default block once, below the template's lines, and remove the copies. Do not move `database`, `url` or `migrations_paths`: they differ for each database.
3. If another block has its own `variables:`, ask the user what to do with it. That key replaces the whole `variables:` map of the default block, because `<<: *default` merges only top-level keys. The template's statement and lock timeouts live in that map, so that block would lose them.
4. Remove the block that older versions of `rolemodel:github` put in `test:`:

   ```yaml
   <% if ENV.has_key?("POSTGRES_USER") %>
   username: <%= ENV.fetch("POSTGRES_USER") %>
   password: <%= ENV.fetch("POSTGRES_PASSWORD") { nil } %>
   host: localhost
   <% end %>
   ```

   The template does the same thing: it uses `localhost` when `POSTGRES_USER` is set.
5. For each app method that the old file called for a setting, such as a pool size method:
   - If it always returns what the template line gives with the key unset, use the template's line. Search for other callers (`grep -rn database_pool_size app config lib spec`, with the method's name). If there are none, remove the method and its specs. If there are other callers, keep the method, but do not call it from `database.yml`. The example's `WidgetShop.database_pool_size` is this case.
   - If it can return something else, keep it as the app's default in the template's line. Put the method call inside the `{ }` of the template's line, in place of the template's default value. This is the app's own default, not one of the fallbacks from Step 2. Reword the template's comment above the line to say what the method counts, or remove the comment:

     ```yaml
     max_connections: <%= EnvValue.integer('DB_POOL') { WidgetShop.database_pool_size } %>
     connect_timeout: <%= EnvValue.integer('DB_CONNECT_TIMEOUT') { WidgetShop.connect_timeout } %>
     ```

     Remove the method's own read of the key, under its old or new name (such as `ENV['DB_POOL_SIZE']` or `ENV['DB_POOL']`), because `EnvValue` reads it now. Keep the rest of its calculation, and change its specs to match. Production keeps the same value, so the user does not need to set the key there.

Keep the app's own databases and test names:

- Other databases, such as `reports`, `cable`, `queue` or a replica, with their `database`, `url`, `migrations_paths` and `replica` keys.
- `<%= ENV['TEST_ENV_NUMBER'] %>` in test database names. Parallel tests need it.

Ask the user before you move or remove any other setting, for example `sslmode`, `prepared_statements`, `schema_search_path` or `reaping_frequency`. Ask also when a setting has no clear place. Do not guess.

## Step 4: Check the change

1. Run `db_config` again for each setup, now with the new key names and the keys that Step 2 added, and without `RUBYOPT`. Compare each output with the saved one:

   ```bash
   source tmp/db_config.sh
   db_config > tmp/db-after-none.txt
   db_config DB_HOST=postgres POSTGRES_USER=postgres POSTGRES_PASSWORD=password > tmp/db-after-devcontainer.txt
   diff tmp/db-before-none.txt tmp/db-after-none.txt
   diff tmp/db-before-devcontainer.txt tmp/db-after-devcontainer.txt
   ```

   Expect changes like those in the second table of the example's `README.md`. A change is right when the setup now gets the user or host that it sets, as in the example's CI row, or when it loses a fallback that Step 2 removed, as in the no-settings run. A change that you cannot explain is a bug in your edit. Fix it.
2. Run `bin/rails db:prepare` on this computer. Ask the user to rebuild the devcontainer and run `bin/rails db:prepare` there.

Delete the `tmp/db-*.txt` files when the user is done with them.

## What to report

- Each `PG*` key that you found, and where. The PostgreSQL client reads them, and they can change the connection when `DB_HOST` or `POSTGRES_USER` is unset.
- Each change from Step 4, and why.
- The methods that you removed, the methods that you kept in a template line, and the methods that you kept only for other callers.

## Gotchas

- **The devcontainer app cannot connect after the change.** It connects as the container's login user. Old files fell back to `postgres`, so `devcontainer.json` never set `POSTGRES_USER`. Step 2 adds it.
- **Rails 8.1 raises an error about `pool` and `max_connections`.** An old `pool:` was left beside `max_connections:` with a different value. When the values match, Rails says nothing. On Rails 8.1 and later, remove any old `pool:`.
