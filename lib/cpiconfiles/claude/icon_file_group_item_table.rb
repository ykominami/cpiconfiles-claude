# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class IconFileGroupItemTable
      def initialize
        @entries = []
      end

      def add(icon_file_group_id:, icon_file_id:)
        duplicate = @entries.any? { |e| e[:icon_file_group_id] == icon_file_group_id && e[:icon_file_id] == icon_file_id }
        raise ArgumentError, "duplicate entry" if duplicate

        entry = { icon_file_group_id: icon_file_group_id, icon_file_id: icon_file_id }
        @entries << entry
        entry
      end

      def icon_file_ids_for(icon_file_group_id)
        @entries
          .select { |e| e[:icon_file_group_id] == icon_file_group_id }
          .map { |e| e[:icon_file_id] }
          .sort
      end

      def icon_file_group_ids_for(icon_file_id)
        @entries
          .select { |e| e[:icon_file_id] == icon_file_id }
          .map { |e| e[:icon_file_group_id] }
          .sort
      end

      def size
        @entries.size
      end

      def to_a
        @entries.map(&:dup)
      end

      def to_h
        { entries: @entries.map { |e| { icon_file_group_id: e[:icon_file_group_id], icon_file_id: e[:icon_file_id] } } }
      end

      def self.from_h(hash)
        table = new
        h = hash.transform_keys(&:to_sym)
        (h[:entries] || []).each do |entry_h|
          e = entry_h.transform_keys(&:to_sym)
          table.instance_variable_get(:@entries) << { icon_file_group_id: e[:icon_file_group_id], icon_file_id: e[:icon_file_id] }
        end
        table
      end
    end
  end
end
