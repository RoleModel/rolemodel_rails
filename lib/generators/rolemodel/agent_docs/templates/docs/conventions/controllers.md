# Controllers follow the controller-patterns skill

Load the `controller-patterns` skill before writing or reshaping a controller or route, and match one of its shapes. There are no custom actions: an action that doesn't fit is a resource of its own.

Never call the `layout` class method, in a controller or its ancestors. It replaces Turbo's own layout method, so Turbo Frame requests get the whole page, which breaks modals. Pass `layout:` to `render` for a modal. For pages with a layout of their own, inherit from an empty controller named after it:

```ruby
# Subclasses render in layouts/fullscreen.
class FullscreenController < ApplicationController
end
```
