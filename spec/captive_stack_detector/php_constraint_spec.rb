# frozen_string_literal: true

require "spec_helper"
require "captive_stack_detector/php_constraint"

RSpec.describe CaptiveStackDetector::PhpConstraint do
  {
    "^8.2"          => %w[8.3 8.4 8.5],
    "^8.4.1"        => %w[8.4 8.5],
    "^7.4"          => [],
    "^7.4 || ^8.4"  => %w[8.4 8.5],
    "^7.4|8.3.*"    => %w[8.3],
    "~8.3"          => %w[8.3 8.4 8.5],
    "~8.3.0"        => %w[8.3],
    "~8"            => %w[8.3 8.4 8.5],
    ">=8.4"         => %w[8.4 8.5],
    ">8.4"          => %w[8.4 8.5],
    ">=8.1 <8.4"    => %w[8.3],
    ">= 8.1, < 8.5" => %w[8.3 8.4],
    "<=8.3"         => %w[8.3],
    "8.1 - 8.4"     => %w[8.3 8.4],
    ">=8.3 !=8.4.2" => %w[8.3 8.4 8.5],
    ">=8.3 !=8.5.*" => %w[8.3 8.4],
    "8.4"           => %w[8.4],
    "8.4.12\n"      => %w[8.4],
    "8.*"           => %w[8.3 8.4 8.5],
    "*"             => %w[8.3 8.4 8.5],
    "latest"        => [],
  }.each do |text, branches|
    it "lit #{text.inspect}" do
      constraint = described_class.new(text)

      expect(%w[8.3 8.4 8.5].select { |branch| constraint.allow?(branch) }).to eq(branches)
    end
  end
end
