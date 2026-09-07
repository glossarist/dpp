#!/usr/bin/env ruby
# frozen_string_literal: true

# Build entry point for the UniDPP glossarist dataset:
#   1. audit every concept file (exits non-zero on any invariant violation);
#   2. regenerate datasets/dpp/register.yaml from the section table.
#
# Usage: bundle exec ruby scripts/build.rb

require "unidpp_glossarist"

exit 1 unless UnidppGlossarist::Auditor.run! == 0

register = UnidppGlossarist::RegisterBuilder.new.run!
puts "Wrote #{UnidppGlossarist::Paths::REGISTER_PATH}"
puts "Sections: #{register['sections'].length}"

# Emit the concept-browser ingestion dataset (Glossarist v3 multi-doc)
# that site-config.yml's local_path points at.
emitted = UnidppGlossarist::BrowserBuilder.new.run!
puts "Emitted browser dataset: #{emitted} concepts"

counts = Hash.new(0)
Dir.glob("#{UnidppGlossarist::Paths::CONCEPTS_DIR}/*.yaml").sort.each do |path|
  concept = UnidppGlossarist::Concept.from_yaml(File.read(path))
  counts[concept.section] += 1
end
counts.each { |section, n| puts format('  %-26s %d', section, n) }
