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
  - Database settings in `config/database.yml` that come from ENV. See [Connect to a different database server](#connect-to-a-different-database-server).
  - A warning in development and test when `.env_overrides.rb` still exists. See [Move from `env.rb`](#move-from-envrb).

## Put a local value in `.env.local`

Create `.env.local` in the project root. Add one `KEY=value` line for each setting:

```
SENDGRID_API_KEY=xxxxxxxxx
```

Restart the server after you change the file.

To copy values from a Heroku app, run `heroku config -s -a <app>`. It prints `KEY=value` lines. Paste the lines you need into `.env.local`.

The dotenv gem loads `.env.local` in development. Tests don't read `.env.local`, so a test run never depends on your machine. Put a value that tests need in `.env.test`, or give it a `local:` or `default:` value (see [Defaults for each environment](#defaults-for-each-environment)). Production reads its values from the host, for example Heroku config vars.

## Connect to a different database server

If PostgreSQL runs on your computer with its usual settings, leave `DB_HOST`, `DB_PORT`, `POSTGRES_USER` and `POSTGRES_PASSWORD` unset. The app connects the way a new Rails app does: through the local socket on port 5432, as your computer's user.

For PostgreSQL in Docker, put the user and password in `.env.local`. Add the port if it isn't 5432. When `POSTGRES_USER` is set, the app connects to `localhost` over TCP instead of the local socket:

```
POSTGRES_USER=postgres
POSTGRES_PASSWORD=password
DB_PORT=5433
```

For a database server on another computer, also set `DB_HOST`:

```
DB_HOST=db.example.com
```

You don't need to change production. In production, the `username:` and `password:` lines in the `production:` block take the place of `POSTGRES_USER` and `POSTGRES_PASSWORD`. On Heroku, `DATABASE_URL` takes the place of all four keys.

### What the generator changes in `config/database.yml`

It adds these lines to the `default:` block. Every environment that starts with `<<: *default` gets them:

```yaml
host: <%= EnvValue.string('DB_HOST') { 'localhost' if EnvValue.string('POSTGRES_USER') } %>
port: <%= EnvValue.string('DB_PORT') %>
username: <%= EnvValue.quoted_string('POSTGRES_USER') %>
password: <%= EnvValue.quoted_string('POSTGRES_PASSWORD') %>
```

If `config/database.yml` has no `default: &default` block, the generator changes nothing in it and prints a message. Add the lines by hand.

If your `test:` block has these lines from an older `rolemodel:github`, the generator removes them. The test database then uses `DB_HOST` like every other environment:

```yaml
<% if ENV.has_key?("POSTGRES_USER") %>
username: <%= ENV.fetch("POSTGRES_USER") %>
password: <%= ENV.fetch("POSTGRES_PASSWORD") { nil } %>
host: localhost
<% end %>
```

### Connections and timeouts

The generator also sets the connection pool and some timeouts in the `default:` block:

| ENV key | Setting | When unset |
|---|---|---|
| `DB_POOL` | `max_connections`. Files made before Rails 8.1 call it `pool`, and Rails 8.1 reads both. | `RAILS_MAX_THREADS` plus 2, or 7 when that is unset too. The 2 extra connections are for background threads such as GoodJob's. Set `DB_POOL` only if you see "could not obtain a connection from the pool" errors. |
| `DB_CONNECT_TIMEOUT` | Seconds to wait while opening a new connection to PostgreSQL. Use a whole number. | `15` |
| `DB_STATEMENT_TIMEOUT` | Longest time one SQL statement can run. Use a PostgreSQL duration such as `30s` or `5min`. A bare number means milliseconds. | `15s`. PostgreSQL cancels a statement that runs longer, and Rails raises `ActiveRecord::QueryCanceled`. That stops one bad query from tying up a connection. |
| `DB_LOCK_TIMEOUT` | Longest time a statement waits for a lock. Use a duration, as for `DB_STATEMENT_TIMEOUT`. | `10s` |

The generator changes the pool line only if it still has the value a new Rails app gives it. If you set your own pool size, it stays.

If the `default:` block already has a `variables:` map, the generator adds `statement_timeout` and `lock_timeout` to it instead of adding a second map.

If a migration or import that you commit always needs more time, raise the statement timeout for its transaction in the code:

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
| `string!` | the text | raises | raises when blank |
| `quoted_string` | the text in double quotes, for ERB in a YAML file such as `config/database.yml`. YAML then reads `01234` or `abc #def` as typed. | `nil` | — |
| `array` | the comma-separated items, trimmed | `[]` | — |
| `boolean` | `true` for `true`, `t`, `1`, `yes`, `y`, `on`, `enabled`. `false` for `false`, `f`, `0`, `no`, `n`, `off`, `disabled`. Case does not matter. | `false` | raises on any other text, naming the key |
| `url` | the URL | `nil` | raises when it has no scheme or host |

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

  1. Run the generator.
  2. Move each `ENV['KEY'] ||= 'value'` line from `env.rb` and `.env_overrides.rb` to `.env.local` as `KEY=value`.
  3. If `env.rb` set a value that production uses, add it as a default in `config/application.rb` with `EnvValue`.
  4. Remove the line that requires `env.rb` from `config/application.rb`.
  5. Delete `env.rb` and `.env_overrides.rb`.

If the app prints this warning when it starts in development or test, your computer still has a `.env_overrides.rb` file, and the app no longer reads it:

```
.env_overrides.rb is no longer loaded. Move its values to .env.local as KEY=value lines, then delete it.
```

Git ignores `.env_overrides.rb`, so each developer has their own copy, and step 5 deletes only yours. After your change merges, ask each teammate to move their values and delete their copy.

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
