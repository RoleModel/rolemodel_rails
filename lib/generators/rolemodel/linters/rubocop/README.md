# Rubocop Generator

Run `bin/rails generate rolemodel:linters:rubocop` to install RuboCop and write the standard `.rubocop.yml`. This replaces any existing `.rubocop.yml`.

## What you get

A custom cop that ensures form validation error responses use the correct status of `422 Unprocessable Entity`.
A custom cop that ensures the :chrome tag does not exist in specs.
A custom cop that keeps controllers from calling the `layout` class method, which breaks Turbo Frame requests. See the [modals generator](../../turbo/modals/README.md#important-notes) for what to do instead.

## When RuboCop flags an environment variable

`Rails/EnvironmentVariableAccess` flags direct `ENV` access in Ruby files under
`app/`, `lib/`, and `config/initializers/`. Define the setting once in
`config/application.rb` so every caller gets the same default.

If you use the [dotenv generator](../../dotenv/README.md), its `EnvValue`
helper reads `ENV` for you. For example, replace `ENV['DEFAULT_URL']` with
`Rails.configuration.x.default_url` after adding this line in `config/application.rb`.

```ruby
config.x.default_url = EnvValue.url('DEFAULT_URL', default: 'http://localhost:3000')
```

The rule exempts `lib/env_value.rb` and allows calls to `EnvValue`.
