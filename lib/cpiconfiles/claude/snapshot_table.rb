# frozen_string_literal: true

module Cpiconfiles
  module Claude
    class SnapshotTable
      def initialize
        @entries = []
      end

      def add(individual_snapshot)
        raise ArgumentError, "duplicate id" if find_by_id(individual_snapshot.individual_snapshot_id)
        if @entries.any? && individual_snapshot.created_at <= @entries.last.created_at
          raise ArgumentError, "created_at must be newer than existing entries"
        end

        @entries << individual_snapshot
        individual_snapshot
      end

      def find_by_id(individual_snapshot_id)
        @entries.find { |e| e.individual_snapshot_id == individual_snapshot_id }
      end

      def latest
        @entries.max_by(&:individual_snapshot_id)
      end

      def next_id
        latest ? latest.individual_snapshot_id + 1 : 1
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
          snapshot = IndividualSnapshot.from_h(entry_h)
          table.instance_variable_get(:@entries) << snapshot
        end
        table
      end
    end
  end
end
