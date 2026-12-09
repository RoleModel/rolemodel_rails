# Logic lives in models

Put a business rule or state transition in a named model method, or in a PORO under `app/models/`. Put input spanning several records in a form object in `app/forms/` that includes `ActiveModel::Model` and `ActiveModel::Attributes`.

Logic about a record's children lives in the child class, called through the association: `order.line_items.backordered`, not `order.backordered_line_items`. When it only filters, make it a scope. When it must see unsaved children (nested-attribute forms, re-rendered invalid forms, dynamic form refreshes), define a `LineItem::Collection` module that works on the loaded records with `find { }`, `select { }` and `build`, and attach it with `has_many :line_items, extend: LineItem::Collection`. A class method that queries, such as `find_or_initialize_by`, re-reads the database and drops unsaved changes.

`app/services/` is for boundaries with the outside world (third-party APIs, uploads, webhook consumers). Don't add a service for domain logic.

A controller holds control flow only (see the controller-patterns skill). A job loads its records and calls one model method.
