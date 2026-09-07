# frozen_string_literal: true

lib = File.expand_path("lib", __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require_relative "lib/unidpp_glossarist/version"

Gem::Specification.new do |spec|
  spec.name          = "unidpp_glossarist"
  spec.version       = UnidppGlossarist::VERSION
  spec.summary       = "UniDPP glossarist dataset pipeline — build, audit, register"
  spec.description   = "Pipeline for the UniDPP Digital Product Passport terminology dataset (harvested from EN 18216–18246, CWA 18291 and IDTA 01001-3.2, plus proposed UniDPP framework terms) for the Glossarist Concept Browser."
  spec.authors       = ["UniDPP"]
  spec.license       = "CC-BY-4.0"
  spec.homepage      = "https://github.com/glossarist/dpp"

  spec.files         = Dir["lib/**/*.rb"]
  spec.bindir        = "exe"
  spec.executables   = Dir["exe/*"].map { |f| File.basename(f) }

  spec.required_ruby_version = ">= 3.0"

  spec.add_dependency "lutaml-model", "~> 0.8"

  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.13"
end
