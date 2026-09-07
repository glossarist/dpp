# frozen_string_literal: true

require "yaml"
require "fileutils"

module UnidppGlossarist
  # Builds datasets/dpp/register.yaml: dataset metadata + the section tree.
  #
  # The section list comes from Sections (single source of truth); term
  # counts are NOT embedded — the concept-browser derives them from the
  # concept files on disk.
  class RegisterBuilder
    DATASET = {
      "name"         => Paths::DATASET_ID,
      "title"        => "Digital Product Passport — Terminology",
      "organization" => "UniDPP (CalConnect-originated, multi-body stewardship)",
      "status"       => "working dataset",
    }.freeze

    attr_reader :out_path

    def initialize(out_path: Paths::REGISTER_PATH)
      @out_path = out_path
    end

    # Builds and writes the register. Returns the register Hash.
    def run!
      register = build_register
      FileUtils.mkdir_p(File.dirname(out_path))
      File.write(out_path, YAML.dump(register))
      register
    end

    private

    def build_register
      {
        "dataset"  => DATASET,
        "sections" => Sections.all,
      }
    end
  end
end
