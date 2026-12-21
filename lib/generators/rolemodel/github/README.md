# Github Generator

## Prerequisites

You can run `rolemodel:github` before or after these 2 generators, but its CI workflow fails on GitHub until you run both:

- `rolemodel:testing:parallel_tests`
- [`rolemodel:dotenv`](../dotenv). CI connects to PostgreSQL with `POSTGRES_USER` and `POSTGRES_PASSWORD`. The `config/database.yml` that `rolemodel:dotenv` writes reads both keys. If you kept your own file, make it read them too, or CI can't connect.

## What you get

- CI workflow
  - A `ci.yml` that calls RoleModel/actions' reusable [`rails-ci.yml`](https://github.com/RoleModel/actions#rails-ci-reusable-workflow) workflow: RuboCop, ESLint, Brakeman, and the full RSpec suite in parallel. Pass `--no-playwright` to run system tests in Chrome instead of Playwright.
- Deploy workflows
  - `deploy-staging.yml` deploys to Heroku on every push to `staging` (or manually); `deploy-production.yml` deploys manually via `workflow_dispatch`.
  - Both target a GitHub deployment environment (`Staging`/`Production`) that provides `HEROKU_APP_NAME` and `HEROKU_APP_URL` variables, and authenticate with the org-level `HEROKU_IT_SUPPORT_API_KEY` secret and `HEROKU_IT_SUPPORT_EMAIL` variable.
  - Note: the staging workflow will fail on pushes to `main` until the environment exists — run the `deploy-app` agent skill (installed by the heroku generator) to create the Heroku app and the GitHub environment.
- Staging branch automation
  - `maintain-staging.yml` calls the [Maintain Staging reusable workflow](https://github.com/RoleModel/actions#maintain-staging-reusable-workflow), which rebuilds the `staging` branch whenever a pull request labeled `Staging` changes or any pull request merges: it resets `staging` to the primary branch (`main`, or pass `--primary-branch master`) and squash-merges every open pull request labeled `Staging`. A pull request that won't merge loses the label and gets a comment listing the conflicts.
  - The reusable workflow uses the `railsschema` merge driver by default, so two pull requests that each add a migration don't conflict on the `define(version: …)` line in `db/schema.rb`.
  - Needs a `staging` branch, a `Staging` label, and an `AUTOMATED_COMMITS_KEY` secret holding a deploy key with write access. Pushing with that key (rather than the default token) lets the push to `staging` trigger `deploy-staging.yml`.
- Pull Request Template
  - When you open a Pull Request in Github it will use the Markdown file as a [template](./templates/pull_request_template.md) for the content of the PR.
  - Helpful for reminding collaborators to add specific details to the PR.
- Dependabot Configuration
  - defines a set of rules that dependabot will use to keep your applications dependencies up-to-date on a weekly basis.
