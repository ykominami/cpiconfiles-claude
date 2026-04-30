# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class ScanTargetDirectoryTable
      def initialize
        @entries = []
      end

      def add(directory_path:)
        raise ArgumentError, "duplicate path" if find_by_path(directory_path)

        id = @entries.size
        entry = ScanTargetDirectory.new(scan_target_directory_id: id, directory_path: directory_path)
        @entries << entry
        entry
      end

      def find_by_id(scan_target_directory_id)
        @entries[scan_target_directory_id]
      end

      def find_by_path(directory_path)
        @entries.find { |e| e.directory_path == directory_path }
      end

      def find_or_add(directory_path:)
        find_by_path(directory_path) || add(directory_path: directory_path)
      end

      def size
        @entries.size
      end

      def to_h
        { entries: @entries.map(&:to_h) }
      end

      def self.from_h(hash)
        table = new
        h = hash.transform_keys(&:to_sym)
        (h[:entries] || []).each do |entry_h|
          table.instance_variable_get(:@entries) << ScanTargetDirectory.from_h(entry_h)
        end
        table
      end
    end
  end
end
