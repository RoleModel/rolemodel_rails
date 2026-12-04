RSpec.describe Rolemodel::DotenvGenerator, type: :generator, env_value: false do
  it 'adds dotenv to the development and test groups' do
    run_generators

    assert_file 'Gemfile' do |content|
      expect(content).to match(/group :development, :test do\n(.*\n)*?\s+gem "dotenv"/)
    end
  end

  it 'ignores .env files' do
    run_generators

    assert_file '.gitignore' do |content|
      expect(content).to include('/.env*')
    end
  end

  it 'does not ignore .env files twice' do
    File.write(File.join(destination_root, '.gitignore'), "/.env*\n")

    run_generators

    assert_file '.gitignore' do |content|
      expect(content.scan('/.env*').size).to eq 1
    end
  end

  it 'adds EnvValue and requires it from config/application.rb' do
    run_generators

    assert_file 'lib/env_value.rb'
    assert_file 'config/application.rb' do |content|
      expect(content).to include("require_relative '../lib/env_value'\n# Require the gems listed in Gemfile")
    end
  end

  it 'warns about a leftover .env_overrides.rb once' do
    run_generators
    run_generators

    assert_file 'config/application.rb' do |content|
      expect(content.scan("File.expand_path('../.env_overrides.rb', __dir__)").size).to eq 1
      expect(content).to include("warn '.env_overrides.rb is no longer loaded.")
    end
  end

  it 'reads database settings from ENV in the default block once' do
    run_generators
    run_generators

    assert_file 'config/database.yml' do |content|
      expect(content).to include(<<~YML)
        default: &default
          adapter: postgresql
          host: <%= EnvValue.string('DB_HOST') { 'localhost' if EnvValue.string('POSTGRES_USER') } %>
          port: <%= EnvValue.string('DB_PORT') %>
          username: <%= EnvValue.string('POSTGRES_USER') %>
          password: <%= EnvValue.string('POSTGRES_PASSWORD') %>
          connect_timeout: <%= EnvValue.string('DB_CONNECT_TIMEOUT', default: '15') %>
          variables:
            statement_timeout: <%= EnvValue.string('DB_STATEMENT_TIMEOUT', default: '15s') %>
            lock_timeout: <%= EnvValue.string('DB_LOCK_TIMEOUT', default: '10s') %>
          encoding: unicode
      YML
      pool = "EnvValue.string('DB_POOL') { EnvValue.string('RAILS_MAX_THREADS', default: '5').to_i + 2 }"
      expect(content).to include("  max_connections: <%= #{pool} %>\n")
      expect(content.scan('DB_HOST').size).to eq 1
      expect(content.scan('DB_POOL').size).to eq 1
    end
  end

  it 'renders database settings from ENV, with defaults when unset' do
    run_generators
    load File.join(destination_root, 'lib/env_value.rb')
    render = lambda do |env|
      keys = %w[DB_POOL RAILS_MAX_THREADS DB_STATEMENT_TIMEOUT]
      saved = ENV.to_h.slice(*keys)
      keys.each { ENV.delete(it) }
      ENV.update(env)
      yaml = ERB.new(File.read(File.join(destination_root, 'config/database.yml'))).result
      YAML.safe_load(yaml, aliases: true)['development']
    ensure
      keys.each { ENV.delete(it) }
      ENV.update(saved)
    end

    defaults = render.call({})
    expect(defaults['max_connections']).to eq 7
    expect(defaults['connect_timeout']).to eq 15
    expect(defaults['variables']).to eq('statement_timeout' => '15s', 'lock_timeout' => '10s')

    expect(render.call('RAILS_MAX_THREADS' => '3')['max_connections']).to eq 5
    expect(render.call('DB_POOL' => '20', 'RAILS_MAX_THREADS' => '3')['max_connections']).to eq 20
    expect(render.call('DB_STATEMENT_TIMEOUT' => '0').dig('variables', 'statement_timeout')).to eq 0
  end

  it 'adds the EnvValue spec only when the app has a spec folder' do
    run_generators
    assert_no_file 'spec/lib/env_value_spec.rb'

    FileUtils.mkdir_p(File.join(destination_root, 'spec'))
    run_generators
    assert_file 'spec/lib/env_value_spec.rb'
  end
end
