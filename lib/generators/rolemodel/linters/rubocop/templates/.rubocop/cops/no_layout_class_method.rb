# frozen_string_literal: true

require 'rubocop'

module Cops
  # The `layout` class method replaces the one turbo-rails uses to give Turbo Frame requests
  # a minimal page, so modals and other frames get the whole page instead.
  class NoLayoutClassMethod < RuboCop::Cop::Base
    MSG = 'The `layout` class method breaks Turbo Frame requests. ' \
          'Pass `layout:` to `render`, or inherit from an empty controller named after the layout.'
    RESTRICT_ON_SEND = %i[layout].freeze

    def on_send(node)
      return if node.receiver || node.arguments.empty? || node.each_ancestor(:def).any?

      add_offense(node)
    end
  end
end
