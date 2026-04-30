# frozen_string_literal: true

require "time"

module Cpiconfiles
  module Claude
    class CopyMapping
      attr_reader :copy_mapping_id, :source_icon_file_group_id,
                  :destination_icon_file_group_id, :copied_at

      def initialize(copy_mapping_id:, source_icon_file_group_id:,
                     destination_icon_file_group_id:, copied_at:)
        raise ArgumentError, "copy_mapping_id must be >= 0" unless copy_mapping_id.is_a?(Integer) && copy_mapping_id >= 0
        raise ArgumentError, "source_icon_file_group_id must be >= 0" unless source_icon_file_group_id.is_a?(Integer) && source_icon_file_group_id >= 0
        raise ArgumentError, "destination_icon_file_group_id must be >= 0" unless destination_icon_file_group_id.is_a?(Integer) && destination_icon_file_group_id >= 0

        @copy_mapping_id = copy_mapping_id
        @source_icon_file_group_id = source_icon_file_group_id
        @destination_icon_file_group_id = destination_icon_file_group_id
        @copied_at = copied_at
      end

      def to_h
        {
          copy_mapping_id: @copy_mapping_id,
          source_icon_file_group_id: @source_icon_file_group_id,
          destination_icon_file_group_id: @destination_icon_file_group_id,
          copied_at: @copied_at.iso8601
        }
      end

      def self.from_h(hash)
        h = hash.transform_keys(&:to_sym)
        new(
          copy_mapping_id: h[:copy_mapping_id],
          source_icon_file_group_id: h[:source_icon_file_group_id],
          destination_icon_file_group_id: h[:destination_icon_file_group_id],
          copied_at: Time.parse(h[:copied_at].to_s)
        )
      end
    end
  end
end
