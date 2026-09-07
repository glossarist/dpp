# frozen_string_literal: true

module UnidppGlossarist
  # Single source of truth for the register section tree. Slugs appear in
  # register.yaml and in the per-concept +section+ key; titles are the
  # human-readable form consumed by the concept browser.
  module Sections
    TABLE = {
      "digital-product-passport" => "Digital product passport",
      "identity-and-carriers"    => "Identity and data carriers",
      "actors-and-issuance"      => "Actors and issuance",
      "lifecycle-and-events"     => "Life cycle and events",
      "trust-and-verification"   => "Trust and verification",
      "semantics-and-profiles"   => "Semantics and profiles",
      "measurement"              => "Measurement",
      "framework-terms"          => "Framework terms (proposed, UniDPP)",
    }.freeze

    # All section slugs in canonical (register) order.
    def self.all
      TABLE.keys
    end

    # Returns the title for a section slug, or "Section <slug>" fallback.
    def self.title_for(slug)
      TABLE[slug] || "Section #{slug}"
    end
  end
end
