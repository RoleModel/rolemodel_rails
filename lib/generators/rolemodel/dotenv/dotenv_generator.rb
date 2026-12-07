# frozen_string_literal: true

module Rolemodel
  class DotenvGenerator < GeneratorBase
    source_root File.expand_path('templates', __dir__)

    # Present in config/database.yml once this generator has added the settings below.
    DATABASE_MARKER = "EnvValue.string('DB_HOST')"

    CONNECTION_SETTINGS = <<~'YML'
      host: <%= EnvValue.string('DB_HOST') { 'localhost' if EnvValue.string('POSTGRES_USER') } %>
      port: <%= EnvValue.string('DB_PORT') %>
      username: <%= EnvValue.string('POSTGRES_USER')&.to_json %>
      password: <%= EnvValue.string('POSTGRES_PASSWORD')&.to_json %>
      connect_timeout: <%= EnvValue.string('DB_CONNECT_TIMEOUT', default: '15') %>
    YML

    TIMEOUTS = <<~'YML'
      statement_timeout: <%= EnvValue.string('DB_STATEMENT_TIMEOUT', default: '15s') %>
      lock_timeout: <%= EnvValue.string('DB_LOCK_TIMEOUT', default: '10s') %>
    YML

    # The `default: &default` line and every indented or blank line after it.
    DEFAULT_BLOCK = /^default: &default\b.*\n(?:(?:[ \t]+.*)?\n)*/

    POOL = "<%= EnvValue.string('DB_POOL') { EnvValue.string('RAILS_MAX_THREADS', default: '5').to_i + 2 } %>"

    # The pool line in a new Rails app. Files made before Rails 8.1 call it `pool`.
    STOCK_POOL = /^(  (?:max_connections|pool): )<%= ENV\.fetch\("RAILS_MAX_THREADS"\) \{ 5 \} %>$/

    # What rolemodel:github adds to the test block when this generator has not run.
    # It always connects to localhost, so this generator removes it.
    CI_DATABASE_OVERRIDE = <<~'YML'.indent(2)
      <% if ENV.has_key?("POSTGRES_USER") %>
      username: <%= ENV.fetch("POSTGRES_USER") %>
      password: <%= ENV.fetch("POSTGRES_PASSWORD") { nil } %>
      host: localhost
      <% end %>
    YML

    def install_dotenv
      say 'Installing dotenv', :green

      bundle_command('add dotenv --group "development, test"')
    end

    # New Rails apps already ignore /.env*. Older apps may not.
    def ignore_env_files
      gitignore = File.join(destination_root, '.gitignore')
      content = File.exist?(gitignore) ? File.read(gitignore) : ''
      return if content.include?('/.env*')

      create_file '.gitignore', content + <<~IGNORE, force: true

        # Ignore all environment files.
        /.env*
      IGNORE
    end

    def add_env_value
      say 'Adding EnvValue to read settings from ENV', :green

      copy_file 'lib/env_value.rb'
      inject_into_file(
        'config/application.rb',
        "require_relative '../lib/env_value'\n",
        before: /^# Require the gems listed in Gemfile/
      )
    end

    def add_env_value_spec
      return unless Dir.exist?(File.join(destination_root, 'spec'))

      copy_file 'spec/lib/env_value_spec.rb'
    end

    # .env_overrides.rb is ignored by Git, so it stays on a developer's machine after the app
    # moves to .env.local. Nothing loads it any more, so warn until it is gone. An app that
    # still names the file in application.rb has not moved yet, so it gets no warning.
    def warn_about_env_overrides
      return if File.read(File.join(destination_root, 'config/application.rb')).include?('.env_overrides.rb')

      add_setting <<~'RUBY'
        if Rails.env.local? && File.exist?(File.expand_path('../.env_overrides.rb', __dir__))
          warn '.env_overrides.rb is no longer loaded. Move its values to .env.local as KEY=value lines, then delete it.'
        end
      RUBY
    end

    # A blank value renders as an empty YAML value, which is nil, so PostgreSQL uses its own
    # default: the local socket, port 5432 and the OS user. A password needs a TCP connection,
    # so the host falls back to localhost when POSTGRES_USER is set. DATABASE_URL still wins.
    # The credentials render as JSON strings, which YAML reads as quoted strings, so a value
    # such as `01234` or `abc #def` stays as typed.
    def read_database_settings_from_env
      edit_database_default_block do |block|
        next block if block.include?(DATABASE_MARKER)

        block = add_timeouts_to_variables(block)
        block.sub(/\A.*\n/) { "#{it}#{CONNECTION_SETTINGS.indent(2)}" }
      end
      gsub_file 'config/database.yml', CI_DATABASE_OVERRIDE, ''
    end

    # Two more connections than threads, for background threads such as GoodJob's.
    # Only the stock Rails line changes, so a pool size someone chose stays as it is.
    def read_database_pool_from_env
      edit_database_default_block do |block|
        block.sub(STOCK_POOL, "\\1#{POOL}")
      end
    end

    private

    def edit_database_default_block(&)
      database_yml = File.join(destination_root, 'config/database.yml')
      return unless File.exist?(database_yml)

      if File.read(database_yml).match?(DEFAULT_BLOCK)
        gsub_file('config/database.yml', DEFAULT_BLOCK, &)
      else
        say_status :skip, 'No `default: &default` block in config/database.yml. Add the database settings by hand.',
                   :yellow
      end
    end

    # YAML keeps only the last `variables:` key, so add the timeouts to a map that is already there.
    def add_timeouts_to_variables(block)
      block.dup.sub!(/^  variables:[ \t]*\{/) { "#{it} #{TIMEOUTS.lines.map(&:strip).join(', ')}," } ||
        block.dup.sub!(/^  variables:[ \t]*(#.*)?\n/) { "#{it}#{TIMEOUTS.indent(4)}" } ||
        block.sub(/\A.*\n/) { "#{it}  variables:\n#{TIMEOUTS.indent(4)}" }
    end
  end
end
