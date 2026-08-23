require "../spec_helper"
require "../../src/swanium/core/sprite_latch"

describe Swanium::Core::WonderSwanSpriteLatch do
  it "rejects serialized sprites outside the hardware bit ranges" do
    source = Swanium::Core::WonderSwanSpriteLatch.new
    io = IO::Memory.new
    source.save_metadata(io)
    source.save_buffers(io)
    bytes = io.to_slice.dup
    first_sprite_offset = 5
    bytes[first_sprite_offset] = 0xFF_u8
    bytes[first_sprite_offset + 1] = 0xFF_u8
    target = Swanium::Core::WonderSwanSpriteLatch.new
    input = IO::Memory.new(bytes)
    target.load_metadata(input)

    expect_raises(ArgumentError, "invalid serialized sprite") do
      target.load_buffers(input)
    end
  end
end
