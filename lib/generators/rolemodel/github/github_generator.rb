# frozen_string_literal: true

require_relative '../dotenv/dotenv_generator'

module Rolemodel
  class GithubGenerator < GeneratorBase
    GITHUB_ACTIONS_REPO = 'https://github.com/RoleModel/actions.git'
    source_root File.expand_path('templates', __dir__)

    class_option :playwright, type: :boolean, default: true,
                 desc: 'Install Playwright in CI for system tests? (otherwise Chrome)'

    def set_rm_actions_version
      tags = `git ls-remote --tags #{GITHUB_ACTIONS_REPO}` rescue 'refs/tags/v3'
      @rm_actions_version = tags.scan(%r{refs/tags/v(\d+)\s*$}).flatten.max_by(&:to_i)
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

    def update_database_yml_for_ci
      return if database_settings_from_env?

      insert_into_file 'config/database.yml', DotenvGenerator::CI_DATABASE_OVERRIDE, after: /database: .*_test.*\n/
    end

    private

    # rolemodel:dotenv reads the same keys in the default block, and also honors DB_HOST.
    def database_settings_from_env?
      File.read(File.join(destination_root, 'config/database.yml')).include?(DotenvGenerator::DATABASE_MARKER)
    end
  end
end
