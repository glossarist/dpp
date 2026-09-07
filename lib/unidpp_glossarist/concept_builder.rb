# frozen_string_literal: true

require "fileutils"

module UnidppGlossarist
  # Pure mapper from harvested TermEntry records into UnidppGlossarist::Concept
  # model instances, applying the dataset's deduplication policy:
  #
  # - same term + same definition across documents  → one concept, one source
  #   per document (+ its upstream citation where the document cites one);
  # - same term + different definition              → separate concepts,
  #   each carrying a harmonization note cross-referencing the other(s).
  #
  # MECE boundary:
  # - the harvester knows the source-document contract;
  # - ConceptBuilder knows the concept YAML schema and merge policy.
  class ConceptBuilder
    class DefinitionMismatchError < StandardError; end

    # Builds a concept from one or more TermEntry records that share a
    # definition key. Raises DefinitionMismatchError when entries disagree —
    # differing definitions must become separate concepts (variant entries),
    # never a silent merge. +harmonization_note+ is appended verbatim to the
    # merged notes.
    def build(termid:, section:, entries:, harmonization_note: nil)
      entries = Array(entries)
      keys = entries.map(&:definition_key).uniq
      if keys.size > 1
        raise DefinitionMismatchError,
              "#{termid}: entries disagree on definition " \
              "(#{keys.map { |k| k[1][0, 60] }.join(' | ')}) — " \
              "model them as separate variant concepts"
      end

      notes = entries.flat_map(&:notes)
      notes += [harmonization_note] if harmonization_note

      Concept.new(
        termid: termid,
        term: entries.first.preferred_designation,
        section: section,
        terms: entries.first.designations,
        definition: entries.first.definition,
        notes: notes.uniq,
        examples: entries.flat_map(&:examples).uniq,
        sources: entries.flat_map { |e| sources_for(e) },
        language_code: "eng",
      )
    end

    # Builds and writes the concept file at +path+. Returns the path.
    def write_concept(concept, path:)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, concept.to_yaml)
      path
    end

    private

    # A harvesting document contributes one source; an upstream standard
    # cited inside it contributes a further adopted/adapted source.
    def sources_for(entry)
      sources = [
        ConceptSource.new(
          origin: SourceOrigin.new(ref: entry.ref, clause: entry.clause),
          type: entry.source_type,
          modification: entry.modification,
        ),
      ]
      sources << upstream_source(entry) if entry.upstream?
      sources
    end

    def upstream_source(entry)
      u = entry.upstream
      ConceptSource.new(
        origin: SourceOrigin.new(ref: u.ref, clause: u.clause),
        type: u.type || "adopted",
        modification: u.modification,
      )
    end
  end
end
