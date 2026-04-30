# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class CopyMappingTable
      def initialize
        @entries = []
      end

      def add(source_icon_file_group_id:, destination_icon_file_group_id:, copied_at:)
        duplicate = @entries.any? do |e|
          e.source_icon_file_group_id == source_icon_file_group_id &&
            e.destination_icon_file_group_id == destination_icon_file_group_id
        end
        raise ArgumentError, "duplicate mapping" if duplicate

        id = @entries.size
        mapping = CopyMapping.new(
          copy_mapping_id: id,
          source_icon_file_group_id: source_icon_file_group_id,
          destination_icon_file_group_id: destination_icon_file_group_id,
          copied_at: copied_at
        )
        @entries << mapping
        mapping
      end

      def find_by_id(copy_mapping_id)
        @entries[copy_mapping_id]
      end

      def find_by_source(source_icon_file_group_id)
        @entries.select { |e| e.source_icon_file_group_id == source_icon_file_group_id }
      end

      def copied?(icon_file_group_id)
        @entries.any? { |e| e.source_icon_file_group_id == icon_file_group_id }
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
          table.instance_variable_get(:@entries) << CopyMapping.from_h(entry_h)
        end
        table
      end
    end
  end
end
