# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class IconFileGroupTable
      def initialize
        @entries = []
      end

      def add(directory_path:, prefix:)
        raise ArgumentError, "duplicate identity" if find_by_identity(directory_path: directory_path, prefix: prefix)

        id = @entries.size
        group = IconFileGroup.new(icon_file_group_id: id, directory_path: directory_path, prefix: prefix)
        @entries << group
        group
      end

      def find_by_id(icon_file_group_id)
        @entries[icon_file_group_id]
      end

      def find_by_identity(directory_path:, prefix:)
        @entries.find { |e| e.directory_path == directory_path && e.prefix == prefix }
      end

      def filter(sizes: nil, prefix: nil)
        result = @entries
        result = result.select { |g| g.include_sizes?(sizes) } if sizes
        result = result.select { |g| g.prefix.start_with?(prefix) } if prefix
        result
      end

      def size
        @entries.size
      end

      def to_h
        { entries: @entries.map(&:to_h) }
      end

      def self.from_h(hash, icon_file_table: nil)
        table = new
        h = hash.transform_keys(&:to_sym)
        (h[:entries] || []).each do |entry_h|
          e = entry_h.transform_keys(&:to_sym)
          group = IconFileGroup.from_h(e)
          table.instance_variable_get(:@entries) << group
        end
        table
      end
    end
  end
end
