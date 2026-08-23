require "../core/cartridge"

module Swanium
  module Platform
    module RomLoader
      MAX_SIZE = 16 * 1024 * 1024

      def self.load(path : String) : Core::CartridgeImage
        extension = File.extname(path).downcase
        raise ArgumentError.new("ROM must use the .ws or .wsc extension") unless extension.in?(".ws", ".wsc")

        File.open(path, "rb") do |file|
          size = file.size
          raise ArgumentError.new("ROM is empty") if size == 0
          raise ArgumentError.new("ROM is larger than 16 MiB") if size > MAX_SIZE
          bytes = Bytes.new(size.to_i)
          file.read_fully(bytes)
          Core::CartridgeImage.from_bytes(bytes)
        end
      end
    end
  end
end
