# Conventions

Read the entries below, then the files relevant to the task.

- [Controllers follow the controller-patterns skill](conventions/controllers.md) — load the skill before writing a controller or route; no custom actions; never the `layout` class method. <!-- paths: app/controllers/**/*.rb, config/routes.rb -->
- [Logic lives in models](conventions/logic-in-models.md) — models, POROs and form objects; app/services only for external boundaries; jobs call one method; logic about children lives in the child class, called through the association. <!-- paths: app/controllers/**/*.rb, app/jobs/**/*.rb, app/models/**/*.rb, app/forms/**/*.rb, app/services/**/*.rb -->
- [Callbacks stay guarded](conventions/callbacks.md) — the record, its siblings, or a Turbo refresh; guarded state-transition jobs; never mail or API calls. <!-- paths: app/models/**/*.rb -->
- [String-backed enums, referenced by key](conventions/string-enums.md) — explicit string values, never a magic string. <!-- paths: app/models/**/*.rb, db/migrate/*.rb, spec/factories/**/*.rb -->
- [Queries live in model scopes](conventions/reuse-scopes.md) — named scopes, no order/where/group_by in templates. <!-- paths: app/controllers/**/*.rb, app/jobs/**/*.rb, app/models/**/*.rb, app/views/**/*.slim -->
- [No SQL strings in queries](conventions/no-sql-strings.md) — hashes, ranges, association joins, in_order_of; Arel only as a last resort. <!-- paths: app/**/*.rb, lib/**/*.rb, spec/**/*.rb -->
- [Eager load in the query that feeds the view](conventions/eager-loading.md) — includes up front; includes plus joins becomes eager_load. <!-- paths: app/controllers/**/*.rb, app/models/**/*.rb, app/jobs/**/*.rb, app/views/**/*.slim -->
- [Views are Slim; forms are simple_form](conventions/views-and-forms.md) — Slim, simple_form and app/inputs, nested builders are ff, render records by to_partial_path, shared partials in app/views/application, Optics. <!-- paths: app/views/**/*.slim, app/inputs/**/*.rb, app/helpers/**/*.rb, app/assets/stylesheets/**/*.css -->
- [Partials declare their locals](conventions/partial-locals.md) — locals on the first line; never an instance variable. <!-- paths: app/views/**/_*.slim -->
- [Reach for Turbo before Stimulus](conventions/stimulus.md) — TurboForm and Turbo refreshes first; Stimulus only for browser-only interactions. <!-- paths: app/javascript/**/*.js, app/views/**/*.slim -->
- [Generate migrations; never renumber one](conventions/migrations.md) — generator timestamps, data__ migrations with their own models, schema.rb column order. <!-- paths: db/migrate/*.rb, db/schema.rb -->
- [Test layers](conventions/test-layers.md) — system specs for flows, request specs for page-less endpoints, no controller specs. <!-- paths: spec/**/*.rb -->
- [A fix ships with the spec that proves it](conventions/reproduce-the-bug.md) — failing-first specs with factories; don't stub the app's own models. <!-- paths: spec/**/*.rb -->
- [System specs assert what a user sees](conventions/system-spec-assertions.md) — labels and text for targets, data_test for scoping, flash for success. <!-- paths: spec/system/**/*.rb, app/views/**/*.slim -->
