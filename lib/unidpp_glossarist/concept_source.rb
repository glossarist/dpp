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

  # Citation of a concept to its sources, following the Glossarist
  # concept-model schema (glossarist-ruby config.yml — the authority):
  #   origin: { ref: <document>, clause: <clause> }
  #   type: authoritative | lineage
  #   status: identical | similar | modified | restyle | context_added |
  #           generalisation | specialisation | unspecified | related |
  #           not_equal
  #   modification: <text>   # required when the relation changed the
  #                          # definition (e.g. status not_equal, modified)
  #
  # `not_equal` is how a definitional conflict is recorded against an
  # authoritative definition. A concept with no sources at all is one we
  # author ourselves — that is valid and needs no citation.
  class ConceptSource < Lutaml::Model::Serializable
    SOURCE_TYPES = %w[authoritative lineage].freeze
    STATUSES = %w[
      identical
      similar
      modified
      restyle
      context_added
      generalisation
      specialisation
      unspecified
      related
      not_equal
    ].freeze

    attribute :origin, SourceOrigin
    attribute :type, :string, values: SOURCE_TYPES
    attribute :status, :string, values: STATUSES
    attribute :modification, :string

    yaml do
      map "origin", to: :origin
      map "type", to: :type
      map "status", to: :status
      map "modification", to: :modification
    end

    def ref
      origin&.ref
    end

    def clause
      origin&.clause
    end

    # Relations that alter the definition must record the variance.
    def modification_required?
      %w[modified restyle context_added not_equal].include?(status)
    end
  end
end
