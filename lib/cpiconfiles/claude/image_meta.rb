# frozen_string_literal: true

require "rexml/document"

module Cpiconfiles
  module Claude
    class ImageMeta
      SUPPORTED_EXTENSIONS = [".png", ".svg"].freeze

      def self.supported_extensions
        SUPPORTED_EXTENSIONS
      end

      def read(file_path)
        raise ImageMetaReadError, "file not found: #{file_path}" unless File.exist?(file_path)

        ext = File.extname(file_path).downcase
        raise ImageMetaReadError, "unsupported format: #{ext}" unless SUPPORTED_EXTENSIONS.include?(ext)

        case ext
        when ".png" then read_png(file_path)
        when ".svg" then read_svg(file_path)
        end
      rescue ImageMetaReadError
        raise
      rescue StandardError => e
        raise ImageMetaReadError, "failed to read #{file_path}: #{e.message}"
      end

      private

      def read_png(file_path)
        File.open(file_path, "rb") do |f|
          f.seek(16)
          data = f.read(8)
          raise ImageMetaReadError, "invalid PNG: #{file_path}" if data.nil? || data.bytesize < 8

          width, height = data.unpack("N2")
          raise ImageMetaReadError, "invalid PNG dimensions" if width.nil? || height.nil? || width < 1 || height < 1

          { width: width, height: height }
        end
      end

      def read_svg(file_path)
        content = File.read(file_path, encoding: "UTF-8")
        doc = REXML::Document.new(content)
        root = doc.root
        raise ImageMetaReadError, "no root element in SVG" unless root

        width = parse_dimension(root.attributes["width"])
        height = parse_dimension(root.attributes["height"])

        unless width && height
          vb = root.attributes["viewBox"]
          if vb
            parts = vb.strip.split(/[\s,]+/)
            width ||= parts[2]&.to_f&.to_i
            height ||= parts[3]&.to_f&.to_i
          end
        end

        raise ImageMetaReadError, "cannot determine SVG dimensions: #{file_path}" unless width && height && width >= 1 && height >= 1

        { width: width, height: height }
      end

      def parse_dimension(value)
        return nil if value.nil? || value.empty?

        parsed = value.to_f.to_i
        parsed >= 1 ? parsed : nil
      end
    end
  end
end
