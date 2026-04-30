# frozen_string_literal: true

require "time"

module Cpiconfiles
  module Claude
    class IndividualSnapshot
      attr_reader :individual_snapshot_id, :scan_target_directory_id, :created_at,
                  :individual_snapshot_directory_path

      def initialize(individual_snapshot_id:, scan_target_directory_id:, created_at:,
                     individual_snapshot_directory_path:)
        raise ArgumentError, "individual_snapshot_id must be >= 1" unless individual_snapshot_id.is_a?(Integer) && individual_snapshot_id >= 1
        raise ArgumentError, "individual_snapshot_directory_path must not be empty" if individual_snapshot_directory_path.to_s.empty?

        @individual_snapshot_id = individual_snapshot_id
        @scan_target_directory_id = scan_target_directory_id
        @created_at = created_at
        @individual_snapshot_directory_path = individual_snapshot_directory_path
      end

      def to_h
        {
          individual_snapshot_id: @individual_snapshot_id,
          scan_target_directory_id: @scan_target_directory_id,
          created_at: @created_at.iso8601,
          individual_snapshot_directory_path: @individual_snapshot_directory_path
        }
      end

      def self.from_h(hash)
        h = hash.transform_keys(&:to_sym)
        new(
          individual_snapshot_id: h[:individual_snapshot_id],
          scan_target_directory_id: h[:scan_target_directory_id],
          created_at: Time.parse(h[:created_at].to_s),
          individual_snapshot_directory_path: h[:individual_snapshot_directory_path]
        )
      end
    end
  end
end
