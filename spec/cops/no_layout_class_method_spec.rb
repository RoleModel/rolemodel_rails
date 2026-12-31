require 'spec_helper'
require 'generators/rolemodel/linters/rubocop/templates/.rubocop/cops/no_layout_class_method'
require 'rubocop'
require 'rubocop/rspec/support'

RSpec.describe Cops::NoLayoutClassMethod, :config do
  include RuboCop::RSpec::ExpectOffense

  it 'registers an offense when a controller calls layout' do
    expect_offense(<<~RUBY)
      class WidgetsController < ApplicationController
        layout 'wizard', only: :edit
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^ #{described_class::MSG}
      end
    RUBY
  end

  it 'registers an offense when a concern calls layout' do
    expect_offense(<<~RUBY)
      included do
        layout :client_layout
        ^^^^^^^^^^^^^^^^^^^^^ #{described_class::MSG}
      end
    RUBY
  end

  it 'does not register an offense when layout is passed to render, or is something else' do
    expect_no_offenses(<<~RUBY)
      class WidgetsController < WizardController
        def new
          render layout: 'modal'
        end

        def show
          layout = params[:layout]
          @page = page.layout(layout)
        end
      end
    RUBY
  end
end
