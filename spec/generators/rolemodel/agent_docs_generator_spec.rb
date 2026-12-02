RSpec.describe Rolemodel::AgentDocsGenerator, type: :generator do
  before do
    hook = StringIO.new("#!/usr/bin/env ruby\n")
    allow(URI).to receive(:open).with(described_class::HOOK_URL, {}).and_yield(hook)
  end

  it 'adds AGENTS.md, the conventions index, and Copilot instructions' do
    run_generators

    assert_file 'AGENTS.md', /\A# Example Rails Current$/
    assert_file 'CLAUDE.md', "@AGENTS.md\n"
    assert_file 'docs/CONVENTIONS.md', %r{\(conventions/controllers\.md\)}
    assert_file 'docs/conventions/controllers.md'
    assert_file '.github/instructions/conventions.instructions.md'
  end

  it 'installs the surface_conventions hook from RoleModel/skills and registers it' do
    run_generators

    assert_file '.claude/hooks/surface_conventions.rb', "#!/usr/bin/env ruby\n"
    expect(File.executable?(File.join(destination_root, '.claude/hooks/surface_conventions.rb'))).to be true
    assert_file '.claude/settings.json', %r{\.claude/hooks/surface_conventions\.rb}
  end

  it 'indexes every convention file it installs' do
    run_generators

    index = File.read(File.join(destination_root, 'docs/CONVENTIONS.md'))
    installed = Dir.children(File.join(destination_root, 'docs/conventions')).sort
    expect(index.scan(%r{\(conventions/([\w-]+\.md)\)}).flatten.sort).to eq installed
  end
end
