RSpec.describe Rolemodel::Testing::ParallelTestsGenerator, type: :generator do
  before { run_generators }

  it 'adds the gems, adds .rspec_parallel, and edits the database.yml' do
    assert_file 'Gemfile' do |content|
      expect(content).to include('gem "parallel_tests"')
      expect(content).to include('gem "rspec_junit_formatter", require: false')
      expect(content).not_to include('turbo_tests')
    end

    assert_file '.rspec_parallel' do |content|
      expect(content).to include("tmp/rspec-<%= ENV['TEST_ENV_NUMBER'] %>.xml")
      expect(content).to include('--out tmp/parallel_runtime_rspec.log')
    end

    assert_file 'config/database.yml' do |content|
      expect(content.scan(/database:.*_test/).size).to eq(1) # Ensure old test database name is removed
      expect(content).to match(/database:.*_test<%= ENV\['TEST_ENV_NUMBER'\] %>/)
    end
  end
end
