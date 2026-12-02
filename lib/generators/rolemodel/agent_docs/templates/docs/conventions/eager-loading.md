# Eager load in the query that feeds the view

Load the associations a view or job walks with `includes` in the query that fetches the records, not with per-row lookups.

`includes` silently turns into one large joined `eager_load` when the same association is also joined or filtered on.
