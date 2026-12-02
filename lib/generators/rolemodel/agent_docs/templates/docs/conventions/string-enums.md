# String-backed enums, referenced by key

Declare enums with explicit string values on a string column, like `enum :status, { active: 'active', archived: 'archived' }`. Reference values by key, predicate, scope, or factory trait, never as a raw string.
