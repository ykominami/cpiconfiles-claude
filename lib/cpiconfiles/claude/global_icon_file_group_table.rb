# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class GlobalIconFileGroupTable
      def initialize
        @entries = {}
      end

      def update(scan_target_directory_id:, individual_snapshot_directory_path:)
        @entries[scan_target_directory_id] = individual_snapshot_directory_path
        self
      end

      def latest_snapshot_path(scan_target_directory_id:)
        @entries[scan_target_directory_id]
      end

      def registered_ids
        @entries.keys
      end

      def to_h
        { entries: @entries }
      end

      def self.from_h(hash)
        table = new
        h = hash.transform_keys(&:to_sym)
        (h[:entries] || {}).each do |k, v|
          table.instance_variable_get(:@entries)[k.to_s.to_i] = v
        end
        table
      end
    end
  end
end
