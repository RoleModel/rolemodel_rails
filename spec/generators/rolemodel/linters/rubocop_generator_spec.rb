require 'open3'

RSpec.describe Rolemodel::Linters::RubocopGenerator, type: :generator do
  before { run_generators }

  it 'adds the correct helpers' do
    assert_file '.rubocop.yml'
    assert_file '.rubocop/cops/form_error_response.rb'
    assert_file '.rubocop/cops/no_chrome_tag.rb'
  end

  it 'flags direct ENV access in application code and initializers while allowing EnvValue' do
    Dir.chdir(destination_root) do
      File.write('app/models/agent.rb', "EnvValue.string('MODEL')\nENV['MODEL']\n")
      File.write('config/initializers/provider.rb', "ENV.fetch('PROVIDER')\n")
      FileUtils.mkdir_p('spec/lib')
      File.write('spec/lib/provider_spec.rb', "ENV['PROVIDER'] = 'test'\n")
      output, errors, status = Open3.capture3(
        'bundle', 'exec', 'rubocop', '--format', 'json',
        'app/models', 'config/initializers', 'spec/lib', 'lib/env_value.rb', 'config/application.rb', '--force-exclusion'
      )
      expect(status.exitstatus).to eq(1), errors
      offenses = JSON.parse(output).fetch('files').flat_map do |file|
        file.fetch('offenses').filter_map do |offense|
          [file.fetch('path'), offense.dig('location', 'start_line')] if offense['cop_name'] == 'Rails/EnvironmentVariableAccess'
        end
      end
      expect(offenses).to contain_exactly(['app/models/agent.rb', 2], ['config/initializers/provider.rb', 1])
    end
  end
end
