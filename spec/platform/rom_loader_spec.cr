require "../spec_helper"
require "../../src/swanium/platform/rom_loader"
require "file_utils"

describe Swanium::Platform::RomLoader do
  it "loads a bounded WonderSwan ROM" do
    root = Path[Dir.tempdir] / "swanium-rom-loader-spec"
    begin
      Dir.mkdir_p(root)
      path = root / "game.ws"
      rom = Bytes.new(16, 0_u8)
      rom[0] = 0xEA_u8
      File.write(path, rom)

      Swanium::Platform::RomLoader.load(path.to_s).rom_snapshot.should eq(rom)
    ensure
      FileUtils.rm_rf(root)
    end
  end

  it "rejects an unsupported extension before reading the file" do
    expect_raises(ArgumentError, /extension/) do
      Swanium::Platform::RomLoader.load("missing.bin")
    end
  end

  it "rejects an oversized ROM from metadata before allocating its contents" do
    root = Path[Dir.tempdir] / "swanium-large-rom-loader-spec"
    begin
      Dir.mkdir_p(root)
      path = root / "large.wsc"
      File.open(path, "wb") { |file| file.truncate(Swanium::Platform::RomLoader::MAX_SIZE + 1) }

      expect_raises(ArgumentError, /larger than 16 MiB/) do
        Swanium::Platform::RomLoader.load(path.to_s)
      end
    ensure
      FileUtils.rm_rf(root)
    end
  end
end
