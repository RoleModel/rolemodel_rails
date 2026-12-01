require 'open3'
require 'tmpdir'

RSpec.describe 'bin/schema-merge' do
  let(:templates) { File.expand_path('../../../../lib/generators/rolemodel/github/templates', __dir__) }
  let(:repo) { Dir.mktmpdir }
  # Keep the developer's global git config (signing, hooks) out of the test repo.
  let(:git_env) { { 'GIT_CONFIG_GLOBAL' => File::NULL, 'GIT_CONFIG_NOSYSTEM' => '1' } }

  def git(*args)
    output, status = Open3.capture2e(git_env, 'git', *args, chdir: repo)
    [output, status.success?]
  end

  def git!(*args)
    output, success = git(*args)
    raise "git #{args.join(' ')} failed:\n#{output}" unless success

    output
  end

  def write_schema(version, *tables)
    File.write(File.join(repo, 'db/schema.rb'), <<~RUBY)
      ActiveRecord::Schema[8.1].define(version: #{version}) do
        enable_extension "pg_catalog.plpgsql"

      #{tables.map { "  create_table \"#{it}\"\n" }.join("\n")}end
    RUBY
  end

  def commit_schema(version, *tables)
    write_schema(version, *tables)
    git!('commit', '-qam', "schema #{version}")
  end

  def schema = File.read(File.join(repo, 'db/schema.rb'))

  before do
    FileUtils.mkdir_p(File.join(repo, 'db'))
    FileUtils.cp_r(File.join(templates, 'bin'), repo, preserve: true)
    File.write(File.join(repo, '.gitattributes'), "db/schema.rb merge=railsschema\n")
    write_schema('2026_01_01_000000', 'accounts', 'people', 'users')
    git!('init', '-q', '-b', 'main')
    git!('config', 'user.email', 'test@example.com')
    git!('config', 'user.name', 'Test')
    git!('add', '.')
    git!('commit', '-qm', 'base')
    system(git_env, 'bin/setup-schema-merge', chdir: repo, exception: true)
  end

  after { FileUtils.rm_rf(repo) }

  context 'when both branches add a migration' do
    before do
      git!('checkout', '-qb', 'first')
      commit_schema('2026_02_01_000000', 'accounts', 'comments', 'people', 'users')
      git!('checkout', '-q', 'main')
      git!('checkout', '-qb', 'second')
      commit_schema('2026_03_01_000000', 'accounts', 'people', 'users', 'widgets')
      git!('checkout', '-q', 'first')
    end

    it 'keeps the newest version and both changes' do
      _, merged = git('merge', '-q', '--no-edit', 'second')

      expect(merged).to be true
      expect(schema).to include('define(version: 2026_03_01_000000)')
      expect(schema).to include('create_table "comments"', 'create_table "widgets"')
    end

    it 'takes the newest version whichever side holds it' do
      git!('checkout', '-q', 'second')
      _, merged = git('merge', '-q', '--no-edit', 'first')

      expect(merged).to be true
      expect(schema).to include('define(version: 2026_03_01_000000)')
    end
  end

  context 'when the branches change the same table' do
    before do
      git!('checkout', '-qb', 'first')
      commit_schema('2026_02_01_000000', 'accounts', 'members', 'people', 'users')
      git!('checkout', '-q', 'main')
      git!('checkout', '-qb', 'second')
      commit_schema('2026_03_01_000000', 'accounts', 'notes', 'people', 'users')
      git!('checkout', '-q', 'first')
    end

    it 'stops the merge with conflict markers around the real conflict only' do
      _, merged = git('merge', '-q', '--no-edit', 'second')

      expect(merged).to be false
      expect(schema).to include('define(version: 2026_03_01_000000)')
      expect(schema).to include('<<<<<<< db/schema.rb (ours)', '>>>>>>> db/schema.rb (theirs)')
      expect(schema.scan('define(version:').size).to eq 1
    end
  end
end
