module Rolemodel
  class AgentDocsGenerator < GeneratorBase
    HOOK_URL = 'https://raw.githubusercontent.com/RoleModel/skills/main/skills/scaffold-docs/assets/surface_conventions.rb'.freeze

    source_root File.expand_path('templates', __dir__)

    def install_docs
      directory '.', '.'
    end

    def install_hook
      get HOOK_URL, '.claude/hooks/surface_conventions.rb'
      chmod '.claude/hooks/surface_conventions.rb', 0o755
    end

    private

    def project_name
      Rails.application.class.module_parent_name.titleize
    end
  end
end
