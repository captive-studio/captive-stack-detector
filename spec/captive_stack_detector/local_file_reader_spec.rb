# frozen_string_literal: true

require "spec_helper"
require "fileutils"
require "tmpdir"
require "captive_stack_detector/file_reader"

RSpec.describe CaptiveStackDetector::LocalFileReader do
  it "liste les fichiers comme GitHub : triés, fichiers cachés compris, sans ./" do
    Dir.mktmpdir do |path|
      FileUtils.mkdir_p(File.join(path, "app/jobs"))
      %w[app/jobs/b_job.rb app/jobs/a_job.rb .nvmrc].each { |file| File.write(File.join(path, file), "") }
      reader = described_class.new(path)

      expect(reader.list(".")).to eq(%w[.nvmrc app/jobs/a_job.rb app/jobs/b_job.rb])
      expect(reader.list("app/jobs")).to eq(%w[app/jobs/a_job.rb app/jobs/b_job.rb])
    end
  end
end
