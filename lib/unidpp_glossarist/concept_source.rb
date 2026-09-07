# frozen_string_literal: true

module UnidppGlossarist
  # The +origin+ sub-object of a concept source: the cited document (+ref+)
  # and, where known, its clause (+clause+).
  class SourceOrigin < Lutaml::Model::Serializable
    attribute :ref, :string
    attribute :clause, :string

    yaml do
      map "ref", to: :ref
      map "clause", to: :clause
    end
  end

  # Citation of a concept to its sources, in the exemplar shape:
  #   origin: { ref: <document>, clause: <clause> }
  #   type: <source type>
  #   modification: <text>          # required when type is conflicting
  #
  # Dataset-local source-type vocabulary:
  #   authoritative           — verbatim definition in the harvesting document
  #   authoritatives-equivalent — equivalent modulo annotated editorial variance
  #   conflicting             — the document disagrees (definitional conflict;
  #                             requires a modification recording the variance)
  #   lineage                 — document-lineage pointer (no clause asserted)
  #   adopted / adapted       — upstream standard cited inside a harvesting
  #                             document (adapted carries the modification)
  #   proposed                — UniDPP-proposed framework term (not yet in any
  #                             published standard)
  class ConceptSource < Lutaml::Model::Serializable
    SOURCE_TYPES = %w[
      authoritative
      authoritatives-equivalent
      conflicting
      lineage
      adopted
      adapted
      proposed
    ].freeze

    attribute :origin, SourceOrigin
    attribute :type, :string, values: SOURCE_TYPES
    attribute :modification, :string

    yaml do
      map "origin", to: :origin
      map "type", to: :type
      map "modification", to: :modification
    end

    def ref
      origin&.ref
    end

    def clause
      origin&.clause
    end

    # Conflicting citations must record what the conflict is.
    def modification_required?
      type == "conflicting"
    end
  end
end
