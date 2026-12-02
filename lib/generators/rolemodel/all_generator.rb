module Rolemodel
  class AllGenerator < GeneratorBase
    source_root File.expand_path('templates', __dir__)

    def run_all_the_generators
      generate 'rolemodel:dotenv'
      generate 'rolemodel:github'
      generate 'rolemodel:heroku'
      generate 'rolemodel:readme'
      generate 'rolemodel:webpack'
      generate 'rolemodel:sentry'
      generate 'rolemodel:react'
      generate 'rolemodel:slim'
      generate 'rolemodel:optics:all'
      generate 'rolemodel:testing:all'
      generate 'rolemodel:turbo:all'
      generate 'rolemodel:simple_form'
      generate 'rolemodel:tom_select'
      generate 'rolemodel:soft_destroyable'
      generate 'rolemodel:saas:all'
      generate 'rolemodel:mailers'
      generate 'rolemodel:linters:all'
      generate 'rolemodel:agent_docs'
      generate 'rolemodel:ui_components:all'
      generate 'rolemodel:source_map'
      generate 'rolemodel:good_job'
      generate 'rolemodel:kaminari'
      generate 'rolemodel:editors'
      # generate 'rolemodel:tailored_select' # Not production ready
      generate 'rolemodel:lograge'
    end
  end
end
