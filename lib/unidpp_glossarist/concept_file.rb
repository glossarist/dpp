# frozen_string_literal: true

require "fileutils"

module UnidppGlossarist
  # File handle for one concept YAML file (single flat document), with
  # snapshot-based dirty tracking: dirty? compares the current serialization
  # against the serialization captured at load time — both produced by
  # lutaml-model, so any mutation path on the model is detected without
  # mutation-intercepting helpers.
  class ConceptFile
    class << self
      # Reads +path+ and returns a new ConceptFile with dirty? == false.
      def read(path)
        new(path: path, concept: Concept.from_yaml(File.read(path)))
      end
      alias load read

      # Yields the concept file; auto-saves on block exit iff dirty.
      def open(path)
        cf = read(path)
        yield cf
        cf.save
        cf
      end
    end

    attr_reader :path, :concept

    def initialize(path:, concept:)
      @path = path
      @concept = concept
      @initial_serialization = current_serialization
    end

    def dirty?
      current_serialization != @initial_serialization
    end

    # Writes to disk iff dirty. Returns true on write, false on skip.
    def save
      return false unless dirty?

      save!
    end

    # Writes to disk unconditionally. Returns true.
    def save!
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, current_serialization)
      @initial_serialization = current_serialization
      true
    end

    private

    def current_serialization
      concept.to_yaml
    end
  end
end
