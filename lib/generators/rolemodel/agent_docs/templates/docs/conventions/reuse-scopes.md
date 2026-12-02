# Queries live in model scopes

Chain the model's existing scopes before writing a query, and add a missing query as a named scope on the model, not inline in a controller, job, or template. Templates render what they're given: no `order`, `where`, or `group_by` in Slim.
