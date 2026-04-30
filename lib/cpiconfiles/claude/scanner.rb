# frozen_string_literal: true

require "digest"
require "find"

module Cpiconfiles
  module Claude
    class Scanner
      def initialize(image_meta:)
        raise ArgumentError, "image_meta must not be nil" if image_meta.nil?

        @image_meta = image_meta
      end

      def scan(directory_path)
        raise ScanTargetNotFoundError, "not found: #{directory_path}" unless File.exist?(directory_path)
        raise ScanTargetNotDirectoryError, "not a directory: #{directory_path}" unless File.directory?(directory_path)

        results = []
        extensions = ImageMeta::SUPPORTED_EXTENSIONS.to_set

        Find.find(directory_path) do |path|
          next unless File.file?(path)
          next unless extensions.include?(File.extname(path).downcase)

          sha256 = Digest::SHA256.file(path).hexdigest
          meta = @image_meta.read(path)
          results << { file_path: path, sha256: sha256, width: meta[:width], height: meta[:height] }
        rescue ImageMetaReadError => e
          warn "SKIP: #{e.message}"
        end

        results
      end
    end
  end
end
