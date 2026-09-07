# frozen_string_literal: true

require "yaml"

module UnidppGlossarist
  # Per-concept, per-dataset, and cross-reference invariant validation.
  # CI gate: scripts/build.rb exits non-zero on any error, so a broken
  # dataset blocks the concept-browser build.
  #
  # Read-only: never mutates the dataset. Fix the concept files and re-run.
  class Auditor
    class << self
      def run!(...)
        new(...).run!
      end
    end

    TERMID_RE  = Concept::TERMID_RE
    SOURCE_TYPES = ConceptSource::SOURCE_TYPES

    def initialize(concepts_dir: Paths::CONCEPTS_DIR,
                   register_path: Paths::REGISTER_PATH, io: $stderr)
      @concepts_dir = concepts_dir
      @register_path = register_path
      @io = io
    end

    # Validates the dataset. Returns 0 on success, 1 on any error.
    def run!
      errors = []
      termids_seen = {}
      concepts = []

      each_concept_file do |path|
        concept, errs = load_concept(path, termids_seen)
        errors.concat(errs)
        next if concept.nil?

        concepts << concept
        errors.concat(validate_concept(concept, path))
      end

      errors.concat(validate_dataset_invariants(concepts, termids_seen))

      if errors.empty?
        @io.puts "Audit: OK (#{concepts.length} concepts)"
        0
      else
        @io.puts "Audit: #{errors.length} error(s) across #{concepts.length} concepts"
        errors.each { |e| @io.puts "  - #{e}" }
        1
      end
    end

    private

    def each_concept_file
      Dir.glob("#{@concepts_dir}/*.yaml").sort.each { |p| yield p }
    end

    def load_concept(path, termids_seen)
      file_name = File.basename(path)
      concept = Concept.from_yaml(File.read(path))
      termid = concept.termid
      if termid.nil? || termid.to_s.empty?
        return [nil, ["#{file_name}: termid is empty"]]
      elsif termid.to_s !~ TERMID_RE
        return [nil, ["#{file_name}: malformed termid #{termid.inspect}"]]
      elsif termids_seen.key?(termid)
        return [nil, ["#{file_name}: duplicate termid #{termid} (also in #{termids_seen[termid]})"]]
      end

      termids_seen[termid] = file_name
      expected = "concept-#{termid.sub(/\Adpp-/, '')}.yaml"
      errs = []
      errs << "#{file_name}: file name does not match termid (expected #{expected})" unless file_name == expected
      [concept, errs]
    rescue StandardError => e
      [nil, ["#{file_name}: load failed: #{e.class}: #{e.message}"]]
    end

    def validate_concept(concept, path)
      file_name = File.basename(path)
      errs = []

      errs << "#{file_name}: terms[] is empty" if concept.terms.empty?
      errs << "#{file_name}: no preferred term" unless concept.terms.any?(&:preferred?)
      concept.terms.each_with_index do |t, i|
        errs << "#{file_name}: terms[#{i}].designation is empty" if t.designation.to_s.strip.empty?
        errs << "#{file_name}: terms[#{i}].type #{t.type.inspect} is invalid" unless Term::TYPES.include?(t.type)
      end

      errs << "#{file_name}: definition is empty" if concept.definition.to_s.strip.empty?

      unless Sections.all.include?(concept.section)
        errs << "#{file_name}: section #{concept.section.inspect} is not in the register tree"
      end

      errs << "#{file_name}: language_code must be eng" unless concept.language_code == "eng"

      if concept.sources.empty?
        errs << "#{file_name}: sources[] is empty"
      else
        concept.sources.each_with_index do |s, i|
          errs << "#{file_name}: sources[#{i}].origin.ref is empty" if s.ref.to_s.strip.empty?
          unless SOURCE_TYPES.include?(s.type)
            errs << "#{file_name}: sources[#{i}].type #{s.type.inspect} is invalid"
          end
          if s.modification_required? && s.modification.to_s.strip.empty?
            errs << "#{file_name}: sources[#{i}] is conflicting but has no modification"
          end
        end
      end

      errs
    end

    def validate_dataset_invariants(concepts, termids_seen)
      errs = []
      known = termids_seen.keys

      # Harmonization notes cross-reference concepts by termid — every
      # referenced concept must exist on disk.
      concepts.each do |c|
        Array(c.notes).join(" ").scan(/dpp-\d{4}/).each do |ref|
          errs << "#{c.termid}: harmonization note references missing concept #{ref}" unless known.include?(ref)
        end
      end

      # The register must cover every section used by concepts, and every
      # registered section must be non-empty.
      if File.exist?(@register_path)
        register = YAML.safe_load(File.read(@register_path))
        registered = register.is_a?(Hash) ? register["sections"] : nil
        if registered.nil?
          errs << "#{File.basename(@register_path)}: no sections list"
        else
          used = concepts.map(&:section).uniq
          (used - registered).each { |s| errs << "register.yaml: section #{s.inspect} used by concepts but not registered" }
          (registered - Sections.all).each { |s| errs << "register.yaml: unknown section #{s.inspect}" }
        end
      else
        errs << "register.yaml not found at #{@register_path}"
      end

      errs
    end
  end
end
