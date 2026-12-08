# Github Generator

## Prerequisites

You can run `rolemodel:github` before or after these 2 generators, but its CI workflow fails on GitHub until you run both:

- `rolemodel:testing:parallel_tests`
- [`rolemodel:dotenv`](../dotenv). CI connects to PostgreSQL with `POSTGRES_USER` and `POSTGRES_PASSWORD`. The `config/database.yml` that `rolemodel:dotenv` writes reads both keys. If you kept your own file, make it read them too, or CI can't connect.

## What you get

- CI workflow
  - A `ci.yml` that calls RoleModel/actions' reusable [`rails-ci.yml`](https://github.com/RoleModel/actions#rails-ci-reusable-workflow) workflow: RuboCop, ESLint, Brakeman, and the full RSpec suite in parallel. Pass `--no-playwright` to run system tests in Chrome instead of Playwright.
- Deploy workflows
  - `deploy-staging.yml` deploys to Heroku on every push to `main` (or manually); `deploy-production.yml` deploys manually via `workflow_dispatch`.
  - Both target a GitHub deployment environment (`Staging`/`Production`) that provides `HEROKU_APP_NAME` and `HEROKU_APP_URL` variables, and authenticate with the org-level `HEROKU_IT_SUPPORT_API_KEY` secret and `HEROKU_IT_SUPPORT_EMAIL` variable.
  - Note: the staging workflow will fail on pushes to `main` until the environment exists — run the `deploy-app` agent skill (installed by the heroku generator) to create the Heroku app and the GitHub environment.
- Pull Request Template
  - When you open a Pull Request in Github it will use the Markdown file as a [template](./templates/pull_request_template.md) for the content of the PR.
  - Helpful for reminding collaborators to add specific details to the PR.
- Dependabot Configuration
  - defines a set of rules that dependabot will use to keep your applications dependencies up-to-date on a weekly basis.
