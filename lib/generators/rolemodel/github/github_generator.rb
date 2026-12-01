# frozen_string_literal: true

module Rolemodel
  class GithubGenerator < GeneratorBase
    GITHUB_ACTIONS_REPO = 'https://github.com/RoleModel/actions.git'
    source_root File.expand_path('templates', __dir__)

    class_option :playwright, type: :boolean, default: true,
                 desc: 'Install Playwright in CI for system tests? (otherwise Chrome)'
    class_option :primary_branch, type: :string, default: 'main',
                 desc: 'Branch the staging branch is rebuilt from'

    def set_rm_actions_version
      tags = `git ls-remote --tags #{GITHUB_ACTIONS_REPO}` rescue 'refs/tags/v3'
      @rm_actions_version = tags.scan(%r{refs/tags/v(\d+)\s*$}).flatten.max_by(&:to_i)
    end

    def set_primary_branch
      @primary_branch = options.primary_branch
    end

    def install_github_config
      directory 'workflows', '.github/workflows', force: true
      template 'pull_request_template.md', '.github/pull_request_template.md'
    end

    def install_dependabot_and_codeowners
      copy_file 'dependabot.yml', '.github/dependabot.yml', force: true
      copy_file 'CODEOWNERS', '.github/CODEOWNERS'

      say '👉 See CODEOWNERS file for important instructions.', %i[bold red on_blue]
    end

    def install_schema_merge_driver
      copy_file 'bin/schema-merge', mode: :preserve
      copy_file 'bin/setup-schema-merge', mode: :preserve

      gitattribute = <<~TEXT
        # Resolve schema version conflicts with bin/schema-merge (see bin/setup-schema-merge).
        db/schema.rb merge=railsschema
      TEXT
      if File.exist?(File.join(destination_root, '.gitattributes'))
        append_to_file '.gitattributes', "\n#{gitattribute}"
      else
        create_file '.gitattributes', gitattribute
      end
    end

    def update_database_yml_for_ci
      insert_into_file 'config/database.yml', after: /database: .*_test.*\n/ do
        optimize_indentation <<~YML, 2
          <% if ENV.has_key?("POSTGRES_USER") %>
          username: <%= ENV.fetch("POSTGRES_USER") %>
          password: <%= ENV.fetch("POSTGRES_PASSWORD") { nil } %>
          host: localhost
          <% end %>
        YML
      end
    end
  end
end
