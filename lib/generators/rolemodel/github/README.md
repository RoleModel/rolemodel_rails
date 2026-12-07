# Github Generator

## Prerequisites

It doesn't need to be run first, but the parallel_tests generator must be run in order for the CI workflow to run successfully on GitHub.

## What you get

- CI workflow
  - A `ci.yml` that calls RoleModel/actions' reusable [`rails-ci.yml`](https://github.com/RoleModel/actions#rails-ci-reusable-workflow) workflow: RuboCop, ESLint, Brakeman, and the full RSpec suite in parallel. Pass `--no-playwright` to run system tests in Chrome instead of Playwright.
  - Along with the `ci.yml`, your `database.yml` will be modified to be able to be run in GHA. If [`rolemodel:dotenv`](../dotenv) already reads the database settings from ENV, the generator leaves `database.yml` alone.
- Deploy workflows
  - `deploy-staging.yml` deploys to Heroku on every push to `main` (or manually); `deploy-production.yml` deploys manually via `workflow_dispatch`.
  - Both target a GitHub deployment environment (`Staging`/`Production`) that provides `HEROKU_APP_NAME` and `HEROKU_APP_URL` variables, and authenticate with the org-level `HEROKU_IT_SUPPORT_API_KEY` secret and `HEROKU_IT_SUPPORT_EMAIL` variable.
  - Note: the staging workflow will fail on pushes to `main` until the environment exists — run the `deploy-app` agent skill (installed by the heroku generator) to create the Heroku app and the GitHub environment.
- Pull Request Template
  - When you open a Pull Request in Github it will use the Markdown file as a [template](./templates/pull_request_template.md) for the content of the PR.
  - Helpful for reminding collaborators to add specific details to the PR.
- Dependabot Configuration
  - defines a set of rules that dependabot will use to keep your applications dependencies up-to-date on a weekly basis.
