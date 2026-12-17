# Dotenv Generator

[USAGE](./USAGE)

Sets up local settings in a `.env.local` file, and adds `EnvValue` to read settings from ENV.

Run it with:

```
bin/rails generate rolemodel:dotenv
```

## What you get

  - The `dotenv` gem in the `development` and `test` groups.
  - `/.env*` in `.gitignore`, so Git never commits your local values. New Rails apps already ignore it.
  - `lib/env_value.rb`, required from `config/application.rb`.
  - `spec/lib/env_value_spec.rb`, when the app has a `spec` folder.
  - A new `config/database.yml` that reads its settings from ENV. See [Connect to a different database server](#connect-to-a-different-database-server).
  - `config/application.rb` no longer loads `env.rb`, in apps that had it. See [Move from `env.rb`](#move-from-envrb).
  - A warning in development and test if your computer still has an old `.env_overrides.rb` file. See [Move from `env.rb`](#move-from-envrb).

## Put a local value in `.env.local`

Create `.env.local` in the project root. Add one `KEY=value` line for each setting:

```
SENDGRID_API_KEY=xxxxxxxxx
```

Restart the server after you change the file.

To copy values from a Heroku app, run `heroku config -s -a <app>`. It prints `KEY=value` lines. Paste the lines you need into `.env.local`.

The dotenv gem loads `.env.local` in development. Tests don't read `.env.local`, so a test run never depends on your machine. Put a value that tests need in `.env.test`, or give it a `local:` or `default:` value (see [Defaults for each environment](#defaults-for-each-environment)). Production reads its values from the host, for example Heroku config vars.

## The generator replaces `config/database.yml`

The generator writes a new `config/database.yml`. A new Rails app already has one, so the generator asks before it overwrites it. Type `d` to see the changes first. With no terminal, for example when an agent runs the generator, it overwrites the file without asking. To see what changed, run `git diff config/database.yml`.

If the app uses Solid Cache, Solid Queue or Solid Cable, the new file has a production database for each one, as a new Rails app does.

If you answer `n`, the generator leaves your `config/database.yml` alone and prints a request to paste into your AI coding agent. The request names the `app-config` skill. The skill updates your file to read its settings from ENV, as the generated file does, and keeps the settings that your app added. See [The app-config skill](#the-app-config-skill).

## Connect to a different database server

If PostgreSQL runs on your computer with its usual settings, leave `DB_HOST`, `DB_PORT`, `POSTGRES_USER` and `POSTGRES_PASSWORD` unset. The app connects the way a new Rails app does: through the local socket on port 5432, as your computer's user.

For PostgreSQL in Docker, put the user and password in `.env.local`. Add the port if it isn't 5432:

```
POSTGRES_USER=postgres
POSTGRES_PASSWORD=password
DB_PORT=5433
```

Setting `POSTGRES_USER` makes the app connect to `localhost` over TCP instead of the local socket.

For a database server on another computer, also set `DB_HOST`:

```
DB_HOST=db.example.com
```

On Heroku, you don't need to set anything. Heroku sets `DATABASE_URL`, and it takes the place of all four keys. When you deploy somewhere other than Heroku, set `DATABASE_URL`, or set `DB_HOST`, `POSTGRES_USER` and `POSTGRES_PASSWORD`.

### Connections and timeouts

`config/database.yml` also reads these keys to set the connection pool and timeouts in every environment:

| ENV key | Setting | When unset |
|---|---|---|
| `DB_POOL` | `max_connections`, the most connections that each process opens. | `RAILS_MAX_THREADS` plus 2, or 7 when that is unset too. The 2 extra connections are for background threads such as GoodJob's. Set `DB_POOL` only if you see "could not obtain a connection from the pool" errors. |
| `DB_CONNECT_TIMEOUT` | Seconds to wait while opening a new connection to PostgreSQL. Use a whole number. | `15` |
| `DB_STATEMENT_TIMEOUT` | Longest time one SQL statement can run. Use a PostgreSQL duration such as `30s` or `5min`. A bare number means milliseconds. | `15s`. PostgreSQL cancels a statement that runs longer, and Rails raises `ActiveRecord::QueryCanceled`. |
| `DB_LOCK_TIMEOUT` | Longest time a statement waits for a lock. Use a duration, as for `DB_STATEMENT_TIMEOUT`. | `10s` |

To give a setting a different default, change the Ruby block (`{ ... }`) at the end of its line in `config/database.yml`. See [Defaults for each environment](#defaults-for-each-environment).

For example, if your GoodJob queues run their own threads, write a method that adds those threads to the web threads. Then call it in the `DB_POOL` block:

```erb
max_connections: <%= EnvValue.integer('DB_POOL') { MyApp.database_pool_size } %>
```

If a migration or import in your code fails with `ActiveRecord::QueryCanceled` every time it runs, raise the statement timeout for its transaction:

```ruby
ApplicationRecord.transaction do
  ApplicationRecord.connection.execute("SET LOCAL statement_timeout = '30min'")
  # the slow work
end
```

For a one-off run, turn the timeout off on the command line:

```
DB_STATEMENT_TIMEOUT=0 bin/rails db:migrate
```

## Read a setting with `EnvValue`

`EnvValue` reads a value from ENV. A blank value counts as unset. When the value is unset, `EnvValue` uses a default.

Read each setting once in `config/application.rb`, and keep it as a `config.x` value:

```ruby
config.x.sendgrid.api_key = EnvValue.string('SENDGRID_API_KEY')
config.x.report_emails = EnvValue.array('REPORT_EMAILS', default: %w[team@example.com])
config.x.serve_static_files = EnvValue.boolean('RAILS_SERVE_STATIC_FILES')
config.x.default_url = EnvValue.url('DEFAULT_URL', default: 'http://localhost:3000')
```

Then read it in app code:

```ruby
Rails.configuration.x.sendgrid.api_key
```

| Method | Returns | When unset, with no default | When the value is not valid |
|---|---|---|---|
| `string` | the text | `nil` | — |
| `quoted_string` | the text in double quotes, for ERB in a YAML file such as `config/database.yml`. YAML then reads `01234` or `abc #def` as typed. | `nil` | — |
| `array` | the comma-separated items, trimmed | `[]` | — |
| `boolean` | `true` for `true`, `t`, `1`, `yes`, `y`, `on`, `enabled`. `false` for `false`, `f`, `0`, `no`, `n`, `off`, `disabled`. Case does not matter. | `false` | raises on any other text, naming the key |
| `url` | the URL | `nil` | raises when it has no scheme or host |
| `integer` | the whole number | `nil` | raises on anything but a whole number, naming the key |

Use a bang method, such as `string!`, `integer!` or `url!`, for a key that must be set. Each method above has one, and it takes no default. If the key is unset or blank, it raises. Otherwise it reads the value as the method without the bang does. `array!` also raises when the value has no items.

Read settings in `config/application.rb`, so a raise stops the app when it starts. Then you see a bad value at once.

### Defaults for each environment

A default can be different in each environment. `EnvValue` uses the first of these that applies:

  1. A key named for the current environment, such as `production:` or `staging:`. A key set to `nil` counts, and gives `nil`.
  2. `local:`, in development and test only.
  3. A block.
  4. `default:`.

```ruby
# Every environment except production falls back to dev-key. Staging gets dev-key too.
# Production gets nil unless ENCRYPTION_KEY is set.
EnvValue.string('ENCRYPTION_KEY', default: 'dev-key', production: nil)

# Only development and test fall back to dev-client-id. Staging and production get nil.
EnvValue.string('API_CLIENT_ID', local: 'dev-client-id')

# The block runs only when the key is unset.
EnvValue.url('DEFAULT_URL') { "https://#{EnvValue.string('HEROKU_APP_NAME')}.herokuapp.com" }
```

## Move from `env.rb`

Some RoleModel apps keep local settings in `env.rb` and `.env_overrides.rb`. Those are Ruby files, so only Ruby can read them. A `.env` file holds plain `KEY=value` lines that Ruby, Node, Docker Compose, foreman and 1Password can all read.

If the app has `env.rb` or `.env_overrides.rb`:

  1. Run the generator. After it runs, the app reads neither `env.rb` nor `.env_overrides.rb`, so their values stop working until you finish steps 2 and 3. The generator removes the line in `config/application.rb` that loads `env.rb`, and `env.rb` is what loads `.env_overrides.rb`.
  2. Move each `ENV['KEY'] ||= 'value'` line from `.env_overrides.rb` to `.env.local` as `KEY=value`. Git ignores both files, so these values stay on your computer.
  3. Don't put the values from `env.rb` in `.env.local`. Git commits `env.rb`, so every developer, test run and CI used its values, and tests and CI don't read `.env.local`. Instead, move each `ENV['KEY'] ||= 'value'` line to an `EnvValue` default, on the line in `config/application.rb` that reads the key. If no line reads it yet, add one (see [Read a setting with `EnvValue`](#read-a-setting-with-envvalue)). Use `default:`. `env.rb` set its values in every environment, production too, so a build or host that did not set the key used the `env.rb` value. For example:

     ```ruby
     EnvValue.url('DEFAULT_URL', default: 'http://localhost:3000')
     ```

     Use `local:` only when you know that every production host and every build sets the key.

  4. Delete `env.rb`, and commit the deletion. Then delete your own copy of `.env_overrides.rb`.

To have an AI coding agent do steps 2 to 4, point it at the `app-config` skill. [The app-config skill](#the-app-config-skill) says where to find it.

If the app prints this warning when it starts in development or test, your computer still has a `.env_overrides.rb` file, and the app no longer reads it:

```
.env_overrides.rb is no longer loaded. Move its values to .env.local as KEY=value lines, then delete it.
```

Each developer has their own copy of `.env_overrides.rb`, and step 4 deletes only yours. After your change merges, ask each teammate to move their values and delete their copy.

## The app-config skill

The `app-config` skill is a set of instructions that your AI coding agent follows. It does steps 2 to 4 of [Move from `env.rb`](#move-from-envrb): it moves values to `.env.local` and to `EnvValue` defaults in `config/application.rb`, then deletes `env.rb`. If you kept your own `config/database.yml`, it also updates that file to read its settings from ENV. You review and commit the result.

The skill ships inside the `rolemodel-rails` gem. Nothing is copied into your app. The generator prints the path to its `SKILL.md`. To print the path yourself, run this in the app's folder:

```sh
echo "$(bundle show rolemodel-rails)/lib/generators/rolemodel/dotenv/templates/app-config/SKILL.md"
```

Paste the path into your agent, and ask it to use the skill.

## Generators that add settings

These generators add their settings to `config/application.rb` with `EnvValue`. If the app has no `lib/env_value.rb`, they run this generator first.

| Generator | ENV key | Setting |
|---|---|---|
| `rolemodel:heroku` | `LOG_LEVEL` | `config.x.log_level` (default `INFO`) |
| `rolemodel:sentry` | `SENTRY_DSN` | `config.x.sentry.dsn` |
| `rolemodel:mailers` | `WHITELISTED_EMAILS` | `config.x.whitelisted_emails` |
| | `DEFAULT_URL` | `config.x.default_url`: the app's full URL, such as `https://app.example.com`, used for links and assets in emails. Set it in production. Without it, a Heroku review app uses `https://<HEROKU_APP_NAME>.herokuapp.com`, and development uses `http://localhost:3000`. It replaces `PRODUCTION_HOST` and `REVIEW_APP`. The generator comments out the `default_url_options` line in development.rb and production.rb, so set the URL here, not there. |
| | `HEROKU_APP_NAME` | `config.x.heroku_app_name` |
| | `SENDGRID_API_KEY` | `config.x.sendgrid.api_key` |
| `rolemodel:saas:devise` | `DEFAULT_URL` | `config.x.default_url`, the same setting as `rolemodel:mailers` |
| `rolemodel:source_map` | `SOURCE_MAPS_ALLOWED_USERS_EMAILS` | `config.x.source_maps.allowed_user_emails` |
| `rolemodel:good_job` | `GOOD_JOB_QUEUES` | `config.x.good_job.queues` (default `pdf:1;-pdf`) |
