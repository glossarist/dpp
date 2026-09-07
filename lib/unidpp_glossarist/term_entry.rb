# frozen_string_literal: true

module UnidppGlossarist
  # Immutable value object representing one term entry harvested from one
  # source document (a terms-and-definitions clause of an EN, CWA or IDTA
  # specification). ConceptBuilder consumes lists of these — entries sharing
  # a definition key merge into a single concept with multiple sources.
  #
  # Pure data class: no behavior beyond key computation. The builder layer
  # is responsible for mapping to UnidppGlossarist::Concept.
  class TermEntry
    Upstream = Struct.new(:ref, :clause, :type, :modification, keyword_init: true)

    attr_reader :ref, :clause, :designations, :definition, :notes,
                :examples, :upstream, :source_type, :modification

    # +designations+ is an array of {type:, normative_status:, designation:}
    # hashes (as emitted by the harvester); the first must be the preferred
    # designation. +upstream+ is an optional Upstream struct recording the
    # standard cited inside the harvesting document.
    def initialize(ref:, designations:, definition:, clause: nil, notes: [],
                   examples: [], upstream: nil, source_type: "authoritative",
                   modification: nil)
      @ref = ref
      @clause = clause
      @designations = designations.map { |d| Term.new(**d) }.freeze
      @definition = definition
      @notes = notes.freeze
      @examples = examples.freeze
      @upstream = upstream
      @source_type = source_type
      @modification = modification
      freeze
    end

    def preferred_designation
      designations.find(&:preferred?)&.designation ||
        designations.first&.designation
    end

    def upstream?
      !upstream.nil?
    end

    def definition_key
      Concept.definition_key(preferred_designation, definition)
    end
  end
end
