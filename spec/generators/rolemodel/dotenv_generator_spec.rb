RSpec.describe Rolemodel::DotenvGenerator, type: :generator, env_value: false do
  # Answer yes when Thor asks whether to overwrite config/database.yml.
  before { allow_any_instance_of(Thor::Shell::Basic).to receive(:file_collision).and_return(true) }

  # `bundle add dotenv` takes about a second. Only the Gemfile example needs it.
  def skip_bundle_add
    allow(Bundler).to receive(:with_original_env)
  end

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
    skip_bundle_add
    run_generators
    run_generators

    assert_file 'config/application.rb' do |content|
      expect(content.scan("File.expand_path('../.env_overrides.rb', __dir__)").size).to eq 1
      expect(content).to include("warn '.env_overrides.rb is no longer loaded.")
    end
  end

  describe 'env.rb' do
    before { skip_bundle_add }

    let(:application_rb) { File.join(destination_root, 'config/application.rb') }

    def require_env_rb(line)
      content = File.read(application_rb)
      File.write(application_rb, content.sub("\n# Require the gems", "\n#{line}\n\n# Require the gems"))
      expect(File.read(application_rb)).to include(line)
    end

    it 'stops loading env.rb, and says to move its values' do
      require_env_rb("require './env'")
      File.write(File.join(destination_root, 'env.rb'), "ENV['DEFAULT_URL'] ||= 'http://localhost:3000'\n")

      output = run_generators[described_class]

      assert_file 'config/application.rb' do |content|
        expect(content).not_to include("require './env'")
        expect(content).not_to include("\n\n\n")
        expect(content).to include("warn '.env_overrides.rb is no longer loaded.")
      end
      expect(output).to include('config/application.rb no longer loads env.rb, so the app can fail to start')
    end

    it 'also removes require_relative, and says nothing when env.rb is gone' do
      require_env_rb("require_relative '../env'")

      output = run_generators[described_class]

      assert_file 'config/application.rb' do |content|
        expect(content).not_to include("require_relative '../env'")
        expect(content).to include("require_relative '../lib/env_value'")
      end
      expect(output).not_to include('no longer loads env.rb')
    end
  end

  describe 'config/database.yml' do
    before { skip_bundle_add }

    let(:database_yml) { File.join(destination_root, 'config/database.yml') }

    # Renders the generated file with only the given database keys set.
    def render_database_yml(env = {}, environment = 'development')
      load File.join(destination_root, 'lib/env_value.rb') unless defined?(EnvValue)
      keys = File.read(database_yml).scan(/EnvValue\.\w+\('(\w+)'/).flatten.uniq
      saved = ENV.to_h.slice(*keys)
      keys.each { ENV.delete(it) }
      ENV.update(env)
      YAML.safe_load(ERB.new(File.read(database_yml)).result, aliases: true)[environment]
    ensure
      keys.each { ENV.delete(it) }
      ENV.update(saved)
    end

    it 'replaces the stock file with one that reads database settings from ENV' do
      run_generators

      assert_file 'config/database.yml' do |content|
        expect(content).to include(<<~YML)
          default: &default
            adapter: postgresql
            encoding: unicode
        YML
        expect(content).to include("  port: <%= EnvValue.integer('DB_PORT') %>\n")
        expect(content).to include("  database: example_rails_current_test\n")
      end
      expect(render_database_yml({}, 'production')['database']).to eq 'example_rails_current_production'
    end

    it 'renders database settings from ENV, with defaults when unset' do
      run_generators

      defaults = render_database_yml
      expect(defaults.values_at('host', 'port', 'username', 'password')).to all(be_nil)
      expect(defaults['max_connections']).to eq 7
      expect(defaults['connect_timeout']).to eq 15
      expect(defaults['variables']).to eq('statement_timeout' => '15s', 'lock_timeout' => '10s')

      # YAML reads an unquoted 05432 as octal 2842.
      expect(render_database_yml('DB_PORT' => '05432')['port']).to eq 5432
      expect(render_database_yml('POSTGRES_USER' => 'postgres')['host']).to eq 'localhost'
      expect(render_database_yml('DB_HOST' => 'db.example.com', 'POSTGRES_USER' => 'postgres')['host'])
        .to eq 'db.example.com'
      expect(render_database_yml('RAILS_MAX_THREADS' => '3')['max_connections']).to eq 5
      expect(render_database_yml('DB_POOL' => '20', 'RAILS_MAX_THREADS' => '3')['max_connections']).to eq 20
      expect(render_database_yml('DB_STATEMENT_TIMEOUT' => '0').dig('variables', 'statement_timeout')).to eq 0
    end

    it 'renders credentials as typed' do
      run_generators

      config = render_database_yml('POSTGRES_USER' => '01234', 'POSTGRES_PASSWORD' => 'abc #def')
      expect(config.values_at('username', 'password')).to eq ['01234', 'abc #def']
    end

    it 'adds a production database for each Solid gem in Gemfile.lock' do
      gems = %w[solid_cable solid_cache solid_queue].map { "    #{it} (1.0.0)\n" }.join
      File.write(File.join(destination_root, 'Gemfile.lock'), gems, mode: 'a')

      run_generators

      production = render_database_yml({}, 'production')
      expect(production.keys).to eq %w[primary cache queue cable]
      expect(production['queue']).to include(
        'database' => 'example_rails_current_production_queue',
        'migrations_paths' => 'db/queue_migrate',
        'adapter' => 'postgresql'
      )
    end

    it 'ignores a Solid config file when the app does not use the gem' do
      FileUtils.touch(File.join(destination_root, 'config/queue.yml'))

      run_generators

      expect(render_database_yml({}, 'production').keys).not_to include('queue')
    end

    it 'keeps the file, and says how to update it, when the user does not overwrite it' do
      allow_any_instance_of(Thor::Shell::Basic).to receive(:file_collision).and_return(false)
      before = File.read(database_yml)

      output = run_generators.values.first

      expect(File.read(database_yml)).to eq before
      skill = output[%r{Use the app-config skill at (\S+/SKILL\.md)"}, 1]
      expect(skill).to end_with('rolemodel/dotenv/templates/app-config/SKILL.md')
      expect(File).to exist(skill)
      assert_no_file '.claude/skills/app-config/SKILL.md'
    end
  end

  it 'adds the EnvValue spec only when the app has a spec folder' do
    run_generators
    assert_no_file 'spec/lib/env_value_spec.rb'

    FileUtils.mkdir_p(File.join(destination_root, 'spec'))
    run_generators
    assert_file 'spec/lib/env_value_spec.rb'
  end
end
