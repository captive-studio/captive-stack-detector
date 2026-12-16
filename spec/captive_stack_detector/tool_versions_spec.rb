# frozen_string_literal: true

require "spec_helper"
require "captive_stack_detector/tool_versions"

RSpec.describe CaptiveStackDetector::ToolVersions do
  it "rend la version de l'outil demandé, nil s'il est absent" do
    content = "ruby 3.3.0\nnodejs   20.11.0\n"

    expect(described_class.version(content, "nodejs")).to eq("20.11.0")
    expect(described_class.version(content, "php")).to be_nil
  end
end
