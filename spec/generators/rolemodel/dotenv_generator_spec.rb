RSpec.describe Rolemodel::DotenvGenerator, type: :generator, env_value: false do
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

  describe 'config/database.yml' do
    before { skip_bundle_add }

    let(:database_yml) { File.join(destination_root, 'config/database.yml') }
    let(:pool) { "EnvValue.string('DB_POOL') { EnvValue.string('RAILS_MAX_THREADS', default: '5').to_i + 2 }" }

    def edit_database_yml
      File.write(database_yml, yield(File.read(database_yml)))
    end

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

    it 'reads database settings from ENV in the default block once' do
      run_generators
      run_generators

      assert_file 'config/database.yml' do |content|
        expect(content).to include(<<~YML)
          default: &default
            host: <%= EnvValue.string('DB_HOST') { 'localhost' if EnvValue.string('POSTGRES_USER') } %>
            port: <%= EnvValue.string('DB_PORT') %>
            username: <%= EnvValue.quoted_string('POSTGRES_USER') %>
            password: <%= EnvValue.quoted_string('POSTGRES_PASSWORD') %>
            connect_timeout: <%= EnvValue.string('DB_CONNECT_TIMEOUT', default: '15') %>
            variables:
              statement_timeout: <%= EnvValue.string('DB_STATEMENT_TIMEOUT', default: '15s') %>
              lock_timeout: <%= EnvValue.string('DB_LOCK_TIMEOUT', default: '10s') %>
            adapter: postgresql
        YML
        expect(content).to include("  max_connections: <%= #{pool} %>\n")
        expect(content.scan('DB_HOST').size).to eq 1
        expect(content.scan('DB_POOL').size).to eq 1
      end
    end

    it 'renders database settings from ENV, with defaults when unset' do
      run_generators

      defaults = render_database_yml
      expect(defaults.values_at('host', 'port', 'username', 'password')).to all(be_nil)
      expect(defaults['max_connections']).to eq 7
      expect(defaults['connect_timeout']).to eq 15
      expect(defaults['variables']).to eq('statement_timeout' => '15s', 'lock_timeout' => '10s')

      expect(render_database_yml('POSTGRES_USER' => 'postgres')['host']).to eq 'localhost'
      expect(render_database_yml('RAILS_MAX_THREADS' => '3')['max_connections']).to eq 5
      expect(render_database_yml('DB_POOL' => '20', 'RAILS_MAX_THREADS' => '3')['max_connections']).to eq 20
      expect(render_database_yml('DB_STATEMENT_TIMEOUT' => '0').dig('variables', 'statement_timeout')).to eq 0
    end

    it 'renders credentials as typed' do
      run_generators

      config = render_database_yml('POSTGRES_USER' => '01234', 'POSTGRES_PASSWORD' => 'abc #def')
      expect(config.values_at('username', 'password')).to eq ['01234', 'abc #def']
    end

    it 'finds the default block when a comment follows its first line' do
      edit_database_yml { it.sub("default: &default\n", "default: &default\n  # Shared settings\n") }

      run_generators

      config = render_database_yml('DB_HOST' => 'db.example.com')
      expect(config['host']).to eq 'db.example.com'
      expect(config['adapter']).to eq 'postgresql'
      expect(config['variables']).to eq('statement_timeout' => '15s', 'lock_timeout' => '10s')
    end

    ["  variables: { timezone: UTC }\n", "  variables:\n    timezone: UTC\n"].each do |variables|
      it "adds the timeouts to a variables map that is already there: #{variables.inspect}" do
        edit_database_yml { it.sub("  encoding: unicode\n", "  encoding: unicode\n#{variables}") }

        run_generators

        expect(render_database_yml['variables']).to eq(
          'statement_timeout' => '15s', 'lock_timeout' => '10s', 'timezone' => 'UTC'
        )
      end
    end

    it 'keeps a pool size someone chose' do
      edit_database_yml do
        it.sub('max_connections: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>', 'max_connections: 10')
          .sub(/(production:\n  <<: \*default\n)/, "\\1  max_connections: 25\n")
      end

      run_generators

      expect(render_database_yml['max_connections']).to eq 10
      expect(render_database_yml({}, 'production')['max_connections']).to eq 25
    end

    it 'leaves config/database.yml alone when it has no default block' do
      edit_database_yml { it.gsub('&default', '&shared').gsub('*default', '*shared') }
      before = File.read(database_yml)

      run_generators

      expect(File.read(database_yml)).to eq before
    end

    describe 'with rolemodel:github' do
      before do
        allow_any_instance_of(Rolemodel::GithubGenerator).to receive(:`).and_return('refs/tags/v5')
      end

      [
        [described_class, Rolemodel::GithubGenerator],
        [Rolemodel::GithubGenerator, described_class]
      ].each do |generators|
        it "honors DB_HOST in the test database when the order is #{generators.map(&:namespace).join(', ')}" do
          run_generators(generators:)

          assert_file('config/database.yml') { expect(it).not_to match(/^ +host: localhost$/) }
          config = render_database_yml({ 'DB_HOST' => 'db.example.com', 'POSTGRES_USER' => 'postgres' }, 'test')
          expect(config['host']).to eq 'db.example.com'
        end
      end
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
