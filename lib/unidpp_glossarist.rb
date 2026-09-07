# frozen_string_literal: true

require "lutaml/model"
require "glossarist"

# UniDPP glossarist dataset pipeline — local-YAML edition of the
# glossarist/cie-eilv architecture (no HTTP client: the corpus is
# hand-curated from converted standards held in ~/src/isoiecjtc5).
module UnidppGlossarist
  autoload :Version,         "unidpp_glossarist/version"
  autoload :Paths,           "unidpp_glossarist/paths"
  autoload :Sections,        "unidpp_glossarist/sections"
  autoload :Term,            "unidpp_glossarist/term"
  autoload :ConceptSource,   "unidpp_glossarist/concept_source"
  autoload :SourceOrigin,    "unidpp_glossarist/concept_source"
  autoload :Concept,         "unidpp_glossarist/concept"
  autoload :TermEntry,       "unidpp_glossarist/term_entry"
  autoload :ConceptBuilder,  "unidpp_glossarist/concept_builder"
  autoload :ConceptFile,     "unidpp_glossarist/concept_file"
  autoload :RegisterBuilder, "unidpp_glossarist/register_builder"
  autoload :Auditor,         "unidpp_glossarist/auditor"
  autoload :Uuid,            "unidpp_glossarist/uuid"
  autoload :BrowserBuilder,  "unidpp_glossarist/browser_builder"
end
