# Rubocop Generator

## What you get

A Rubocop installation with a standard .rubocop.yml config.
A custom cop that ensures form validation error responses use the correct status of `422 Unprocessable Entity`.
A custom cop that ensures the :chrome tag does not exist in specs.

`Rails/EnvironmentVariableAccess` flags direct `ENV` access in `app/`, `lib/`, and
`config/initializers/`. Define settings in `config/application.rb` and read them
through Rails configuration. The generated `lib/env_value.rb` helper can read
`ENV` directly, and calls to `EnvValue` are allowed.
