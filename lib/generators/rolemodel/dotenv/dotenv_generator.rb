# frozen_string_literal: true

module Rolemodel
  class DotenvGenerator < GeneratorBase
    source_root File.expand_path('templates', __dir__)

    # `require './env'` or `require_relative '../env'`, and one blank line after it.
    ENV_RB_REQUIRE = %r{^[ \t]*require(?:_relative)?[ \t(]+['"](?:\.{1,2}/)?env(?:\.rb)?['"]\)?[ \t]*\n(?:[ \t]*\n)?}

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

    # Older RoleModel apps load env.rb from config/application.rb, and env.rb loads
    # .env_overrides.rb. dotenv and .env.local replace both, so stop loading env.rb.
    def stop_loading_env_rb
      return unless File.read(File.join(destination_root, 'config/application.rb')).match?(ENV_RB_REQUIRE)

      gsub_file 'config/application.rb', ENV_RB_REQUIRE, ''
      return unless File.exist?(File.join(destination_root, 'env.rb'))

      say_status :todo, 'config/application.rb no longer loads env.rb, so the app can fail to start until ' \
                        'you move its values. See "Move from env.rb" in the rolemodel:dotenv README, ' \
                        "or #{app_config_request}", :yellow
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

    # Writes the RoleModel config/database.yml. When the file is already there, Thor asks
    # before it overwrites it. A file that was kept needs the app-config skill.
    def add_database_yml
      template 'config/database.yml'
      return if File.read(File.join(destination_root, 'config/database.yml')).include?("EnvValue.string('DB_HOST')")

      say_status :skip,
                 "config/database.yml was kept. To bring it and the other app settings in line, #{app_config_request}",
                 :yellow
    end

    private

    # The app-config skill ships in this gem, so the request names its full path.
    def app_config_request
      %(ask your agent: "Use the app-config skill at #{File.expand_path('templates/app-config/SKILL.md', __dir__)}")
    end

    def app_name
      Rails.application.class.module_parent_name.underscore
    end

    # Solid Cache, Solid Queue and Solid Cable each need their own production database.
    def solid_databases
      cable_yml = File.join(destination_root, 'config/cable.yml')
      {
        'cache' => File.exist?(File.join(destination_root, 'config/cache.yml')),
        'queue' => File.exist?(File.join(destination_root, 'config/queue.yml')),
        'cable' => File.exist?(cable_yml) && File.read(cable_yml).include?('solid_cable')
      }.select { |_name, used| used }.keys
    end
  end
end
