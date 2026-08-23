require "../spec_helper"
require "../../src/swanium/core/sha256"

describe Swanium::Core::Sha256 do
  it "matches the standard empty and abc vectors" do
    Swanium::Core::Sha256.hexdigest(Bytes.empty).should eq(
      "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
    )
    Swanium::Core::Sha256.hexdigest("abc".to_slice).should eq(
      "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    )
  end

  it "handles inputs whose bit length exceeds one byte" do
    Swanium::Core::Sha256.hexdigest(Bytes.new(1_000, 0xA5_u8)).should eq(
      "30c623ea6bec69e841aee3fc41dcb6cabbe74c11b1404bcfbb026706ce608906"
    )
  end
end
