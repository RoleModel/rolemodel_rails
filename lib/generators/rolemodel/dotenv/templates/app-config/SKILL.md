---
name: app-config
description: Brings an older Rails app's settings in line with the rolemodel:dotenv generator from rolemodel-rails. Moves env.rb and .env_overrides.rb values to EnvValue defaults in config/application.rb and to .env.local, reads every app setting once with EnvValue, renames old ENV keys to the gem's names (DB_HOST, POSTGRES_USER, DEFAULT_URL and others), and moves an existing config/database.yml to the generator's template. Use when rolemodel:dotenv points to this skill, when an app still has env.rb or .env_overrides.rb, or when the user asks to update, migrate or clean up app settings, ENV keys or config/database.yml.
---

# app-config

The `rolemodel:dotenv` generator in the `rolemodel-rails` gem sets up how a Rails app reads its settings:

- Local values go in `.env.local`. The `dotenv` gem loads it in development.
- `lib/env_value.rb` adds `EnvValue`. It reads a setting from ENV, and gives a default when the setting is unset.
- `config/application.rb` reads each setting once with `EnvValue`, as a `config.x` value.
- `config/database.yml` reads every connection setting with `EnvValue`.
- The app no longer loads `env.rb` or `.env_overrides.rb`.

This skill changes an older app to match. Move all the settings in one change. The generator stops loading `env.rb`, so the app breaks until every value in it has moved. Do the database change in the same change too. Its keys are set in the same files as the other settings: `env.rb`, the devcontainer and the CI workflows.

`SKILL_DIR` is the folder this SKILL.md was loaded from. `$SKILL_DIR/references/database.md` has the steps for `config/database.yml` and the database keys.

## Before you start

1. This skill ships inside the `rolemodel-rails` gem, in the `rolemodel:dotenv` generator's `templates` folder. Find the generator folder from it:

   ```bash
   G=$(cd "$SKILL_DIR/../.." && pwd)
   T=$G/templates
   ls "$G/README.md" "$T/config/database.yml.tt"
   ```
2. Read these sections of `$G/README.md`: "Put a local value in `.env.local`", "Read a setting with `EnvValue`", "Move from `env.rb`" and "Generators that add settings". When this skill and the README differ, follow the README.
3. Make sure that the generator has run, and that `lib/env_value.rb` is the latest copy from the gem. An older copy may not have every method that the template and the new settings call.
   - If `lib/env_value.rb` is missing, stop. Ask the user to run `bin/rails generate rolemodel:dotenv`, and to answer `n` when it asks to overwrite `config/database.yml`. When they have run it, start again at item 1.
   - If it exists, replace it when it differs from the gem's copy. Do the same for `spec/lib/env_value_spec.rb` when the app has a `spec` folder. The gem owns these files, so do not keep app changes in them. Tell the user when you replaced a file.

     ```bash
     diff -q "$T/lib/env_value.rb" lib/env_value.rb || cp "$T/lib/env_value.rb" lib/env_value.rb
     [ -d spec ] && { diff -q "$T/spec/lib/env_value_spec.rb" spec/lib/env_value_spec.rb || cp "$T/spec/lib/env_value_spec.rb" spec/lib/env_value_spec.rb; }
     ```
4. If this computer has `.env_overrides.rb`, move each `ENV['KEY'] ||= 'value'` line to `.env.local` as `KEY=value`, then delete `.env_overrides.rb`. Git ignores both files, so the values stay on this computer. Do this before item 6. While `.env_overrides.rb` exists, `env.rb` loads it, so item 6 would save this computer's own values instead of the shared ones.
5. Run the whole test suite, and save the list of failing specs. Step 4 compares against it, so you can tell a failure that the change caused from one that was there before. Right now every spec fails: the generator stopped loading `env.rb`, and the app needs its values to start. If `env.rb` is still there, load it for this run only:

   ```sh
   RUBYOPT=-r./env bundle exec rspec
   ```

   If part of the suite can't run on this computer, such as system specs that need built JavaScript, leave that part out of this run and out of the run in Step 4, and say so in the Step 5 report.
6. Do "Before you change anything" in `references/database.md`. It saves what Rails reads now, for the check in Step 4. Do it before Step 1, while `env.rb` is still there.

## Step 1: Read every setting with EnvValue

Find each place that reads ENV:

```bash
grep -rnE 'ENV(\[|\.fetch|\.key\?|\.has_key\?|\.include\?)' app config lib spec --include='*.rb' --include='*.yml' --include='*.erb'
```

For each read:

1. Read the key once in `config/application.rb`, as a `config.x` value. Choose the `EnvValue` method that gives the same result for the values in the repo's `.env*` files, devcontainer and workflows. Ask the user what production and staging set. For example, `ENV['FEATURE'] == 'true'` becomes `EnvValue.boolean('FEATURE')`. Tell the user when the new method treats a value differently. For example, `EnvValue.boolean` raises on any text that is not a yes or no word.
2. Replace the read with the setting, such as `Rails.configuration.x.sendgrid.api_key`. Change the specs that set the key in ENV to set the setting. The search above finds them in `spec`.
3. If the key is in the gem README's "Generators that add settings" table, use the table's key and `config.x` name. When that generator runs later, it then finds the app's setting. For example, the table's `DEFAULT_URL` replaces both `PRODUCTION_HOST` and `REVIEW_APP`.

Leave these reads:

- `config/database.yml`. `references/database.md` changes it.
- Keys that Rails, a gem or the server reads by name, such as `RAILS_ENV`, `RAILS_MAX_THREADS`, `PORT`, `WEB_CONCURRENCY`, `DATABASE_URL`, `REDIS_URL`, `CI` and `TEST_ENV_NUMBER`.
- Files that run before `config/application.rb`, such as `config/boot.rb`, `config/puma.rb` and the files in `bin/`.
- Keys that only tests or developer tools read, such as a Playwright or Capybara key in `spec/support`, or a key for a script in `lib/`. The app itself never reads them.
- Keys that the operating system sets, such as `USER` and `HOME`.
- Keys whose name is built in code, such as `ENV["BOX_#{scope}_FOLDER_ID"]`. One `config.x` line can't read a name that changes.
- Keys in files that Rails generated, such as `RAILS_LOG_LEVEL` in `config/environments/production.rb`.
- Keys in a YAML file that a gem reads, such as `config/blazer.yml` or `config/queue.yml`.
- `lib/env_value.rb` and its spec. The `rolemodel-rails` gem owns them (item 3 of Before you start copies them in), and they must read ENV directly.

Ask the user about any read that you are not sure of.

For each key that you renamed, change its name everywhere it is set: the `.env*` files, `.devcontainer`, `.github/workflows`, `app.json`, `config/deploy.yml`, `bin/setup` and the docs. Production values live outside the repo, for example in Heroku config vars, Kamal secrets or Cloud 66. Do not change them. Report them in Step 5.

## Step 2: Move the values from env.rb

`env.rb` is committed, so every developer, test run and CI used its values. Do not put them in `.env.local`: tests and CI do not read it.

For each `ENV['KEY'] ||= 'value'` line in `env.rb`:

- A database key, such as `POSTGRES_USER` or `DB_HOST`: write down the key and value, and do not move it yet. Step 3 sets it in the devcontainer, CI or each developer's `.env.local` (Step 2 of `references/database.md`).
- Any other key: give it an `EnvValue` default on the line in `config/application.rb` that reads the key. If no line reads it, ask the user whether the app still needs it. Use `default:`. `env.rb` set its values in every environment, production too, so anything that did not set the key got the `env.rb` value. That includes builds, such as a Docker image that runs `assets:precompile` with `RAILS_ENV=production`. Use `local:` only when the user confirms that every production host and every build sets the key. When Step 1 renamed the key, use the new name.

  ```ruby
  config.x.default_url = EnvValue.url('DEFAULT_URL', default: 'http://localhost:3000')
  ```

- A key that Rails or a gem reads by name, not app code: an `EnvValue` default does not reach it. Ask the user where it goes.

Then delete `env.rb`. If a file still loads `env.rb`, remove that line. Keep these two lines that name `.env_overrides.rb`, for a teammate who still has the file:

- The generator's warning in `config/application.rb`, so they see that the file is no longer loaded.
- The entries in `.gitignore`, so they can't commit the file by mistake.

Change these lines, because the app now reads `.env.local`:

- A script that copies `.env_overrides.rb`, such as one that sets up a worktree: make it copy `.env.local` instead. If the script fails when `.env.local` is missing, make it skip the file.
- A doc that tells people to put a value in `.env_overrides.rb`: make it say `.env.local`, with a `KEY=value` line.

## Step 3: Change the database settings

Do Steps 1 to 3 in `references/database.md`.

## Step 4: Check the change

1. For each value that you moved from `env.rb`, check that the app gives that value with the key unset. `RAILS_ENV=test` keeps dotenv from loading `.env.local`:

   ```bash
   env -u DEFAULT_URL RAILS_ENV=test bin/rails runner 'p Rails.configuration.x.default_url'
   ```

2. Do Step 4 in `references/database.md`.
3. Run the whole test suite. Compare the failing specs with the list that you saved before the change. Fix each new failure.
4. Push, and wait for CI. If CI cannot connect to the database, run `db_config` (from `references/database.md`) with the keys in the CI workflow. Compare the output with the CI file that you saved before the change.

## Step 5: Report

Tell the user:

- The files that you changed.
- Each key that you renamed, and where.
- Each key that the user must set or rename on a production or staging host, before the deploy. For example, `DEFAULT_URL` in place of `PRODUCTION_HOST`.
- Where each `env.rb` value went.
- Each ENV read that you left, and why.
- Each read where the new `EnvValue` method treats a value differently.
- The lines each developer adds to `.env.local`, if a fallback went away.
- That each teammate must move the values in their own `.env_overrides.rb` to `.env.local`, then delete it. Until then, the app warns them when it starts.
- The items in "What to report" in `references/database.md`.
- Each setting that you asked about, and the answer.

## Gotchas

- **The app does not start after the generator runs.** The generator removed the line in `config/application.rb` that loads `env.rb`. Step 2 moves the values from `env.rb`.
- **A setting works on your computer but not in tests or CI.** Its value is in `.env.local`, which tests and CI do not read. Give it a `local:` or `default:` value, as Step 2 says.
