# Github Generator

## Prerequisites

It doesn't need to be run first, but the parallel_tests generator must be run in order for the CI workflow to run successfully on GitHub.

## What you get

- CI workflow
  - A `ci.yml` that calls RoleModel/actions' reusable [`rails-ci.yml`](https://github.com/RoleModel/actions#rails-ci-reusable-workflow) workflow: RuboCop, ESLint, Brakeman, and the full RSpec suite in parallel. Pass `--no-playwright` to run system tests in Chrome instead of Playwright.
  - Along with the `ci.yml`, your `database.yml` will be modified to be able to be run in GHA.
- Deploy workflows
  - `deploy-staging.yml` deploys to Heroku on every push to `staging` (or manually); `deploy-production.yml` deploys manually via `workflow_dispatch`.
  - Both target a GitHub deployment environment (`Staging`/`Production`) that provides `HEROKU_APP_NAME` and `HEROKU_APP_URL` variables, and authenticate with the org-level `HEROKU_IT_SUPPORT_API_KEY` secret and `HEROKU_IT_SUPPORT_EMAIL` variable.
  - Note: the staging workflow will fail on pushes to `main` until the environment exists — run the `deploy-app` agent skill (installed by the heroku generator) to create the Heroku app and the GitHub environment.
- Staging branch automation
  - `maintain-staging.yml` rebuilds the `staging` branch whenever a pull request labeled `Staging` changes or any pull request merges: it resets `staging` to the primary branch (`main`, or pass `--primary-branch master`) and squash-merges every open pull request labeled `Staging`. A pull request that won't merge loses the label and gets a comment listing the conflicts.
  - Needs a `staging` branch, a `Staging` label, and an `AUTOMATED_COMMITS_KEY` secret holding a deploy key with write access. Pushing with that key (rather than the default token) lets the push to `staging` trigger `deploy-staging.yml`.
- `db/schema.rb` merge driver
  - Two pull requests that each add a migration both change the `define(version: …)` line, which would stop the second one from merging into `staging`. `bin/schema-merge` sets that line to the newest version and merges the rest as git normally would, so real schema conflicts still fail.
  - `.gitattributes` routes `db/schema.rb` to the driver, and the staging workflow turns it on by running `bin/setup-schema-merge`. Run `bin/setup-schema-merge` yourself to use it in your own checkout; without it, git merges the file as usual.
- Pull Request Template
  - When you open a Pull Request in Github it will use the Markdown file as a [template](./templates/pull_request_template.md) for the content of the PR.
  - Helpful for reminding collaborators to add specific details to the PR.
- Dependabot Configuration
  - defines a set of rules that dependabot will use to keep your applications dependencies up-to-date on a weekly basis.
