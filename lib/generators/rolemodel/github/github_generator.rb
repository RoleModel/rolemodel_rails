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

    # CI sets POSTGRES_USER and POSTGRES_PASSWORD. The settings rolemodel:dotenv adds to
    # config/database.yml read them, so run it unless it has already added them.
    def update_database_yml_for_ci
      database_yml = File.join(destination_root, 'config/database.yml')
      return if File.exist?(database_yml) && File.read(database_yml).include?(DotenvGenerator::DATABASE_MARKER)

      invoke 'rolemodel:dotenv', [], options.slice(:pretend)
    end
  end
end
