require "../spec_helper"
require "../../src/swanium/frontend/input_bindings"
require "file_utils"

describe Swanium::Frontend::InputBindings do
  describe ".option_name" do
    it "labels SDL letter scancodes outside the default bindings" do
      Swanium::Frontend::InputBindings.option_name(18).should eq("O")
      Swanium::Frontend::InputBindings.option_name(15).should eq("L")
    end

    it "labels SDL number scancodes" do
      Swanium::Frontend::InputBindings.option_name(30).should eq("1")
      Swanium::Frontend::InputBindings.option_name(39).should eq("0")
    end
  end

  it "uses an injected state store and restores a settings snapshot without writing it" do
    root = Path[Dir.tempdir] / "swanium-input-bindings-spec"
    begin
      store = Swanium::Platform::StateStore.new(root)
      store.save_settings({"binding.a" => "18", "controller.a" => "3"})
      bindings = Swanium::Frontend::InputBindings.new(store)

      bindings.scancode(:a).should eq(18)
      bindings.controller_button(:a).should eq(3)
      bindings.set(:a, 29)
      bindings.restore({"binding.a" => "18", "binding.b" => "-1"})

      bindings.scancode(:a).should eq(18)
      bindings.scancode(:b).should eq(Swanium::Frontend::InputBindings::DEFAULTS[:b])
      store.settings["binding.a"].should eq("29")
    ensure
      FileUtils.rm_rf(root)
    end
  end

  it "rejects and ignores scancodes outside SDL's keyboard-state array" do
    root = Path[Dir.tempdir] / "swanium-input-range-spec"
    begin
      store = Swanium::Platform::StateStore.new(root)
      store.save_settings({"binding.a" => "512"})
      bindings = Swanium::Frontend::InputBindings.new(store)

      bindings.scancode(:a).should eq(Swanium::Frontend::InputBindings::DEFAULTS[:a])
      expect_raises(ArgumentError, /scancode/) { bindings.set(:a, -1) }
      expect_raises(ArgumentError, /scancode/) { bindings.set(:a, 512) }
      bindings.restore({"binding.a" => "9999"})
      bindings.scancode(:a).should eq(Swanium::Frontend::InputBindings::DEFAULTS[:a])
    ensure
      FileUtils.rm_rf(root)
    end
  end
end
