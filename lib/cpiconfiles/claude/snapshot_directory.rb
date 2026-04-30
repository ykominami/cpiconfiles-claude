# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class SnapshotDirectory
      attr_reader :snapshot_directory_id, :directory_path, :snapshot_table

      def initialize(snapshot_directory_id:, directory_path:, snapshot_table:)
        raise ArgumentError, "directory_path must not be empty" if directory_path.to_s.empty?

        @snapshot_directory_id = snapshot_directory_id
        @directory_path = directory_path
        @snapshot_table = snapshot_table
        @individual_snapshot_dirs = {}
      end

      def add_individual_snapshot_directory(isd)
        @individual_snapshot_dirs[isd.individual_snapshot_id] = isd
      end

      def find_individual_snapshot_directory(individual_snapshot_id)
        @individual_snapshot_dirs[individual_snapshot_id]
      end

      def next_snapshot_id
        @snapshot_table.next_id
      end

      def latest_individual_snapshot_directory
        latest = @snapshot_table.latest
        return nil unless latest

        @individual_snapshot_dirs[latest.individual_snapshot_id]
      end

      def to_h
        {
          snapshot_directory_id: @snapshot_directory_id,
          directory_path: @directory_path,
          snapshot_table: @snapshot_table.to_h,
          individual_snapshot_directories: @individual_snapshot_dirs.transform_values(&:to_h)
        }
      end

      def self.from_h(hash)
        h = hash.transform_keys(&:to_sym)
        st = SnapshotTable.from_h(h[:snapshot_table] || {})
        dir = new(
          snapshot_directory_id: h[:snapshot_directory_id],
          directory_path: h[:directory_path].to_s,
          snapshot_table: st
        )
        (h[:individual_snapshot_directories] || {}).each do |_key, isd_h|
          isd = IndividualSnapshotDirectory.from_h(isd_h)
          dir.add_individual_snapshot_directory(isd)
        end
        dir
      end
    end
  end
end
