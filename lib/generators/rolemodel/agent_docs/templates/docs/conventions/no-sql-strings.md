# No SQL strings in queries

Build queries from ActiveRecord, never from SQL string fragments. That rules out `select('...')`, `order('...')`, `pluck('...')`, `joins('...')`, `group('...')`, `where('start_date < ?', date)`, string `update_all`, and `Arel.sql(...)`.

Use instead:

- Hash conditions and open-ended ranges: `where(start_date: ...date)`, `where(archived_at: nil)`.
- Association joins and nested hashes: `joins(:team).order(teams: { name: :asc })`.
- `in_order_of(:status, %w[active pending archived])` for a custom sort order.

If a query seems to need raw SQL (a JSONB `->>` lookup, Postgres `DISTINCT ON`, `NULLS LAST`), redesign it: store the value in a real column, or narrow the rows with a scope and pick in Ruby. An Arel node is the last resort, and worth a note in the PR.
