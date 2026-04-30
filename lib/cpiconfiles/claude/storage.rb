# frozen_string_literal: true

require "json"

module Cpiconfiles
  module Claude
    class Storage
      def initialize(path:)
        raise ArgumentError, "path must not be empty" if path.to_s.empty?

        @path = path
      end

      def save(data)
        File.write(@path, JSON.pretty_generate(data))
        true
      rescue StandardError => e
        raise StorageSaveError, "failed to save: #{e.message}"
      end

      def load
        raise StorageFileNotFoundError, "not found: #{@path}" unless File.exist?(@path)

        raw = File.read(@path)
        JSON.parse(raw)
      rescue StorageFileNotFoundError
        raise
      rescue JSON::ParserError => e
        raise StorageCorruptedError, "corrupted data: #{e.message}"
      rescue StandardError => e
        raise StorageCorruptedError, "failed to load: #{e.message}"
      end

      def exist?
        File.exist?(@path)
      end
    end
  end
end
