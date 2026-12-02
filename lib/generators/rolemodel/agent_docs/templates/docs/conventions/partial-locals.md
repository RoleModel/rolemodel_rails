# Partials declare their locals

A partial declares its locals on the first line with `-# locals: (widget:)`. It never reads an instance variable. When a partial isn't a record's, render it with the shorthand `render 'widgets/fields', f:`, not `render partial:`.
