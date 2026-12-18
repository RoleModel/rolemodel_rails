# Changelog

## [v2.11.1] Dec 18, 2026

- Drop turbo_tests from the parallel_tests generator (#239)

## [v2.11.0] Dec 17, 2026

- Read DB_PORT as an integer and add bang EnvValue readers (#238)

## [v2.10.0] Dec 17, 2026

- Read database settings from ENV and warn about .env_overrides.rb (#228)
- Updates to default convention docs (#237)
- Ship an aws-setup skill beside deploy-app (#236)
- Add a Heroku setup script to the deploy-app skill (#217)
- Let the RuboCop template favor readability over terseness (#235)

## [v2.9.1] Dec 2, 2026

- Generate ci.yml as a caller of RoleModel/actions' rails-ci workflow (#234)

## [v2.9.0] Dec 2, 2026

- Add rolemodel:agent_docs and run it from core_setup (#233)
- Install the controller-patterns skill in core_setup (#232)
- Fix bin/console and quiet core_setup spec output (#230)

## [v2.8.0] Nov 24, 2026

- Add rmr executable for new app generation (#229)
- Add --skip-kamal to the README's rails new command (#227)
- Build email links from DEFAULT_URL (#225)
- Switch from env.rb to .env (#224)
- Bump Ruby to 4.0.10 (#223)

## [v2.7.1] Nov 6, 2026

- `core_setup` installs the `polymorphic-parent-resources` and `rake-tasks` skills (#222)
- `TaskTools` keeps rake arguments that contain an underscore. Only a bare `_` or a blank value falls back to the default (#222)
- Bring the `core_setup` and `ui_components` READMEs up to date (#222)

## [v2.7.0] Nov 4, 2026

- Generators may now use `install_skill(name)` to install a project level skill from RoleModel/skills (#208)
- Initial generators that do so:
  - optics:base → optics-context
  - testing:rspec → tdd
  - turbo:modals → turbo-modals
  - turbo:form → dynamic-forms
  - soft_destroyable → soft-destroyable

## [v2.6.1] Oct 14, 2026

- Make rails new with core_setup run unattended and produce a working app (#215)

## [v2.6.0] Oct 14, 2026

- Add basic tom_select generator (#210)
- Install the turbo_form gem from the turbo:form generator (#214)
- Speed up the spec suite with parallel runs and a lighter app copy (#213)

## [v2.5.0] Oct 12, 2026

- Use the shared release workflow from RoleModel/actions (#212)
- Make CustomIconBuilder work for SVG icon sets on Propshaft (#211)
- Bump Rails to 8.1.4 (#209)
- Bump Ruby version to 4.0.7 (#207)

## [v2.4.1] Aug 19, 2026

- `rolemodel:all` no longer fails calling the Semaphore generator, which was removed in 2.2.0.

## [v2.4.0] Aug 4, 2026

- `resource_for`, a private method on every controller, serves a child resource with many possible
  parents (comments, attachments, reports) from one controller. A route concern sets the parent's
  type as a route default, and `resource_for` finds the parent from it and its id param. See the
  README's routing and security notes.

## [v2.3.2] Jul 28, 2026

- Generators run Yarn through `yarn_command` on `GeneratorBase`, which sets up Corepack and Yarn 4+
  first if the app doesn't have them yet. It replaces the per-generator `ensure_yarn` calls.

## [v2.3.1] Jul 22, 2026

- Release tooling only: removes a `vendor/bundle` that had been committed and fixes the version bump
  workflow. The gem's behavior doesn't change.

## [v2.3.0] Jul 22, 2026

- `rolemodel:turbo` generators replace `rolemodel:ui_components:modals`, so each part can be
  installed on its own: `turbo:ready`, `turbo:confirm`, `turbo:form`, `turbo:modals [--panels]`, and
  `turbo:all` for everything. `core_setup` uses them.
- `rolemodel:yarn:setup` sets up Corepack and Yarn 4+ as a command of its own.
- The Sentry generator's per-user error context is a controller concern, `SentryUser`.
- Generators no longer write to `application.scss`; the Shoelace component styles are plain CSS.
- Version bumps, tags, GitHub releases, and RubyGems publishing run from GitHub Actions.

## [v2.2.0] Jul 14, 2026

- `rolemodel:core_setup` runs only the generators a brand-new app needs. `rolemodel:all` still runs
  everything.
- Sentry replaces Honeybadger for Ruby and JavaScript error reporting, with source map upload from
  webpack and the current user in error context.
- Projects use Corepack-managed Yarn 4+ instead of Yarn 1.22.
- A Heroku deploy-app agent skill, with GitHub Actions workflows to deploy staging and production.
- The generated Gemfile pins the Ruby version, and the production database config reads
  `DATABASE_URL`, so a new app deploys to Heroku as is.
- The Tailored Select input is offered during Simple Form setup instead of always installed.
- The Semaphore generator is gone.

## [v2.1.0] Jul 6, 2026

- `Rolemodel::Utility::TaskTools` adds `dry_run?` and `sanitize_arguments` for rake tasks, and the
  README documents the module.

## [v2.0.1] Jul 3, 2026

Everything since 1.1.0 ships together here, including the 1.2.0 and 1.3.0 bumps that never reached
RubyGems.

- The MCP generator is gone; that work lives in the standalone `mcp_rails` gem.
- `rolemodel:testing:all` installs the Jasmine/Playwright runner only with `--js-runner`, instead of
  asking.
- Icon builders live in `lib/rolemodel/optics` under a `Rolemodel::Optics` module, and the Icon
  generator installs an `IconBuilder` into the app only when asked.
- `Rolemodel::Utility::TaskTools`, helpers for writing rake tasks.
- The README's `rails new` command passes `--skip-solid`.

## [v1.0.0] Mar 18, 2026

- Finishes the plugin rework from 0.26.0.
- The GitHub generator's CI workflow is reworked, and a Dependabot config generator joins it.
- The Playwright helper for generated system tests is reworked.
- Example apps are built with Rails' `AppGenerator` (`dummy_app: true`), the way Rails' own plugin
  generator builds its test app.

## [v0.26.0] Mar 1, 2026

The first release on RubyGems.

- The gem is `rolemodel-rails`, following the `-rails` convention of `rspec-rails` and
  `slim-rails`, under a single `Rolemodel` namespace in place of `RolemodelRails`.
- A Rails engine lets the host app discover the generators lazily instead of loading them at boot.

[v2.11.1]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.11.1
[v2.11.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.11.0
[v2.10.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.10.0
[v2.9.1]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.9.1
[v2.9.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.9.0
[v2.8.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.8.0
[v2.7.1]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.7.1
[v2.7.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.7.0
[v2.6.1]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.6.1
[v2.6.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.6.0
[v2.5.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.5.0
[v2.4.1]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.4.1
[v2.4.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.4.0
[v2.3.2]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.3.2
[v2.3.1]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.3.1
[v2.3.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.3.0
[v2.2.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.2.0
[v2.1.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.1.0
[v2.0.1]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v2.0.1
[v1.0.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v1.0.0
[v0.26.0]: https://github.com/RoleModel/rolemodel_rails/releases/tag/v0.26.0
