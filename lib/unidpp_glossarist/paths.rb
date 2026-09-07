# frozen_string_literal: true

module UnidppGlossarist
  # Filesystem layout of the unidpp repository. All pipeline classes
  # resolve their default targets through this module.
  module Paths
    DATASET_ID    = "dpp".freeze
    DATASET_DIR   = "datasets/dpp".freeze
    CONCEPTS_DIR  = "#{DATASET_DIR}/concepts".freeze
    REGISTER_PATH = "#{DATASET_DIR}/register.yaml".freeze

    # Concept files follow the exemplar naming convention:
    # concept-NNNN.yaml holds termid dpp-NNNN.
    def self.concept_path(termid)
      "#{CONCEPTS_DIR}/#{termid.sub(/\Adpp-/, 'concept-')}.yaml"
    end
  end
end
