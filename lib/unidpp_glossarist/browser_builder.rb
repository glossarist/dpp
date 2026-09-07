# frozen_string_literal: true

require "fileutils"
require "yaml"

module UnidppGlossarist
  # Emits the concept-browser ingestion dataset from the curated concept
  # files.
  #
  # The curated flat files under datasets/dpp/ (termid, terms, definition,
  # notes, sources, …) are the single source of truth — they also feed the
  # Metanorma ISO 25534-1 draft. This builder is the one-way projection
  # into the Glossarist v3 multi-doc format that
  # @glossarist/concept-browser reads — the same shape glossarist/cie-eilv
  # stores natively:
  #
  #   doc 1 (managed):    data: {identifier, domains: [section refs]},
  #                       sources, status, id (UUID v5)
  #   doc 2 (localized):  data: {language_code, terms, definition, notes,
  #                       examples, sources}, termid, id
  #
  # Output: datasets/dpp-browser/{concepts/<termid>.yaml, register.yaml}
  # (gitignored, regenerated on every build).
  #
  # All (de)serialization goes through Glossarist::V3::* models — no
  # hand-rolled to_h / from_h.
  class BrowserBuilder
    DATASET_URN = "urn:unidpp:dpp".freeze
    SOURCE_REPO = "https://github.com/glossarist/dpp".freeze

    # The Glossarist v3 concept-source vocabulary is {authoritative,
    # lineage}; the curated seven-type dataset vocabulary projects onto
    # it. `modification` is carried through unchanged so the recorded
    # editorial variances and definitional conflicts still render on the
    # concept page.
    SOURCE_TYPE_MAP = {
      "authoritative" => "authoritative",
      "lineage"       => "lineage",
    }.freeze

    DESCRIPTION = <<~DESC.chomp.freeze
      Digital Product Passport terminology harvested from the
      EN 18216–18246:2026 terms-and-definitions clauses, CWA 18291:2025
      and IDTA 01001-3.2, plus framework terms proposed by UniDPP and
      marked as such. Working dataset; the single source of truth for
      the proposed ISO 25534-1 Part 1 (Vocabulary) draft.
    DESC

    attr_reader :concepts_dir, :out_dir

    def initialize(concepts_dir: Paths::CONCEPTS_DIR, out_dir: "datasets/dpp-browser")
      @concepts_dir = concepts_dir
      @out_dir = out_dir
    end

    # Builds the browser dataset. Returns the number of concepts emitted.
    def run!
      prepare_output_dir
      count = 0
      each_curated_concept do |path, concept|
        write_concept(concept, path: File.join(out_dir, "concepts", "#{concept.termid}.yaml"))
        count += 1
      end
      write_register
      count
    end

    private

    # Clears the generated directory so the build never depends on stale
    # output. Guarded: refuses to remove anything that is not the exact
    # generated path.
    def prepare_output_dir
      raise "refusing to clean unexpected out_dir #{out_dir.inspect}" unless out_dir == "datasets/dpp-browser"

      FileUtils.rm_rf(out_dir)
      FileUtils.mkdir_p(File.join(out_dir, "concepts"))
    end

    def each_curated_concept
      Dir.glob(File.join(concepts_dir, "*.yaml")).sort.each do |path|
        yield path, Concept.from_yaml(File.read(path))
      end
    end

    # Builds both docs and writes the multi-doc YAML stream at +path+.
    def write_concept(concept, path:)
      managed = build_managed(concept)
      localized = build_localized(concept)
      File.write(path, [managed.to_yaml, localized.to_yaml].join)
    end

    def build_managed(concept)
      Glossarist::V3::ManagedConcept.new(
        schema_version: "3",
        status: "valid",
        data: {
          id: concept.termid,
          domains: [
            {
              concept_id: "section-#{concept.section}",
              source: DATASET_URN,
              ref_type: "section",
            },
          ],
        },
      ).tap { |mc| mc.id = Uuid.v5(concept.termid) }
    end

    def build_localized(concept)
      # One preferred designation per concept (glossarist GLS-301/302):
      # where both an expression and an abbreviation exist, the expression
      # is preferred and the abbreviation is admitted; a lone abbreviation
      # stays preferred.
      has_expression = concept.terms.any? { |t| t.type != "abbreviation" }
      Glossarist::V3::LocalizedConcept.new(
        termid: concept.termid,
        data: {
          language_code: "eng",
          terms: concept.terms.map { |term|
            status = term.normative_status
            if term.type == "abbreviation" && status == "preferred" && has_expression
              status = "admitted"
            end
            build_designation(term, status)
          },
          definition: [Glossarist::V3::DetailedDefinition.new(content: concept.definition)],
          notes: Array(concept.notes).map { |n| Glossarist::V3::DetailedDefinition.new(content: n) },
          examples: Array(concept.examples).map { |e| Glossarist::V3::DetailedDefinition.new(content: e) },
          sources: Array(concept.sources).map { |s| build_source(s) },
        },
      ).tap { |lc| lc.id = "#{concept.termid}-eng" }
    end

    def build_designation(term, status)
      klass = term.type == "abbreviation" ? Glossarist::Designation::Abbreviation : Glossarist::Designation::Expression
      klass.new(
        designation: term.designation,
        normative_status: status,
      )
    end

    def build_source(source)
      Glossarist::V3::ConceptSource.new(
        type: SOURCE_TYPE_MAP.fetch(source.type, "authoritative"),
        status: source.status,
        origin: Glossarist::V3::Citation.new(
          ref: Glossarist::Citation::Ref.new(
            source: source.ref,
            id: source.clause,
          ),
        ),
        modification: source.modification,
      )
    end

    # Glossarist v3 register: metadata + the section tree, mirroring the
    # cie-eilv RegisterBuilder shape the concept-browser consumes.
    def write_register
      register = {
        "schema_type"    => "glossarist",
        "schema_version" => "3",
        "id"             => Paths::DATASET_ID,
        "ref"            => "UniDPP working dataset — Digital Product Passport Terminology",
        "year"           => 2026,
        "urn"            => DATASET_URN,
        "status"         => "working dataset",
        "owner"          => "UniDPP",
        "source_repo"    => SOURCE_REPO,
        "tags"           => %w[dpp digital-product-passport terminology unidpp],
        "languages"      => ["eng"],
        "language_order" => ["eng"],
        "ordering"       => "systematic",
        "description"    => { "eng" => DESCRIPTION },
        "sections"       => Sections.all.map do |slug|
          {
            "id"       => "section-#{slug}",
            "names"    => { "eng" => Sections.title_for(slug) },
            "children" => [],
          }
        end,
      }
      File.write(File.join(out_dir, "register.yaml"), YAML.dump(register))
    end
  end
end
