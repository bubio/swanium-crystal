require "../platform/state_store"

module Swanium
  module Frontend
    # Keyboard bindings are SDL scancodes, so they remain layout-independent.
    class InputBindings
      ACTIONS           = [:x1, :x2, :x3, :x4, :y1, :y2, :y3, :y4, :a, :b, :start]
      SDL_NUM_SCANCODES = 512
      DEFAULTS          = {
        x1: 82, x2: 79, x3: 81, x4: 80,
        y1: 26, y2: 7, y3: 22, y4: 4,
        a: 27, b: 29, start: 40,
      }
      OPTIONS = [
        {"Arrow Up", 82}, {"Arrow Right", 79}, {"Arrow Down", 81}, {"Arrow Left", 80},
        {"W", 26}, {"A", 4}, {"S", 22}, {"D", 7},
        {"X", 27}, {"Z", 29}, {"Return", 40}, {"Space", 44},
      ]
      CONTROLLER_BUTTON_OPTIONS = [
        {"A", 0}, {"B", 1}, {"X", 2}, {"Y", 3}, {"Back", 4}, {"Start", 6},
        {"Left Shoulder", 9}, {"Right Shoulder", 10},
      ]

      @@default : InputBindings? = nil

      def self.default : InputBindings
        @@default ||= new
      end

      # The store is injected so bindings remain a small domain object rather
      # than a service-locator wrapper. The application default preserves the
      # one-line construction used by platform adapters.
      def initialize(@store : Platform::StateStore = Platform::StateStore.default)
        @scancodes = Hash(Symbol, Int32).new
        ACTIONS.each { |action| @scancodes[action] = DEFAULTS[action] }
        @settings = @store.settings
        load
      end

      def scancode(action : Symbol) : Int32
        @scancodes[action]
      end

      def set(action : Symbol, scancode : Int32) : Nil
        raise ArgumentError.new("unknown input action: #{action}") unless ACTIONS.includes?(action)
        raise ArgumentError.new("scancode must be between 0 and #{SDL_NUM_SCANCODES - 1}") unless valid_scancode?(scancode)
        @scancodes[action] = scancode
        save
      end

      def reset_keyboard : Nil
        ACTIONS.each { |action| @scancodes[action] = DEFAULTS[action] }
        save
      end

      def self.action_label(action : Symbol) : String
        {
          x1: "X pad Up", x2: "X pad Right", x3: "X pad Down", x4: "X pad Left",
          y1: "Y pad Up", y2: "Y pad Right", y3: "Y pad Down", y4: "Y pad Left",
          a: "A button", b: "B button", start: "Start",
        }[action]
      end

      def self.option_names : Array(String)
        OPTIONS.map(&.[0])
      end

      def self.option_index(scancode : Int32) : Int32
        OPTIONS.index { |option| option[1] == scancode }.try(&.to_i) || 0
      end

      def self.option_scancode(index : Int32) : Int32
        OPTIONS[index.clamp(0, OPTIONS.size - 1)][1]
      end

      def controller_button(action : Symbol) : Int32
        defaults = {a: 0, b: 1, start: 6}
        @settings["controller.#{action}"]?.try(&.to_i?).try(&.clamp(0, 20)) || defaults[action]
      end

      def set_controller_button(action : Symbol, button : Int32) : Nil
        raise ArgumentError.new("unknown controller action: #{action}") unless [:a, :b, :start].includes?(action)
        @settings["controller.#{action}"] = button.clamp(0, 20).to_s
        @store.save_settings(@settings)
      end

      def reset_controller : Nil
        ["controller.a", "controller.b", "controller.start", "controller.dpad", "controller.left_stick", "controller.right_stick"].each do |key|
          @settings.delete(key)
        end
        @store.save_settings(@settings)
      end

      def controller_enabled?(name : String, default : Bool = true) : Bool
        @settings["controller.#{name}"]?.try { |value| value == "true" } || default
      end

      # 0 = disabled, 1 = X pad, 2 = Y pad.
      def controller_destination(name : String, default : Int32) : Int32
        if destination = @settings["controller.#{name}"]?.try(&.to_i?)
          return destination.clamp(0, 2)
        end

        # Settings written before the controller panel grouped each input by
        # destination (for example, controller.x_dpad=true). Keep those
        # installations working until the user changes the mapping in the
        # current UI. X wins when an old configuration enabled both pads,
        # matching the old input application's evaluation order.
        return 1 if @settings["controller.x_#{name}"]? == "true"
        return 2 if @settings["controller.y_#{name}"]? == "true"
        default
      end

      def set_controller_destination(name : String, destination : Int32) : Nil
        @settings["controller.#{name}"] = destination.clamp(0, 2).to_s
        @store.save_settings(@settings)
      end

      def set_controller_enabled(name : String, enabled : Bool) : Nil
        @settings["controller.#{name}"] = enabled.to_s
        @store.save_settings(@settings)
      end

      def self.controller_button_names : Array(String)
        CONTROLLER_BUTTON_OPTIONS.map(&.[0])
      end

      def self.controller_button_index(button : Int32) : Int32
        CONTROLLER_BUTTON_OPTIONS.index { |option| option[1] == button }.try(&.to_i) || 0
      end

      def self.controller_button_value(index : Int32) : Int32
        CONTROLLER_BUTTON_OPTIONS[index.clamp(0, CONTROLLER_BUTTON_OPTIONS.size - 1)][1]
      end

      def self.option_name(scancode : Int32) : String
        return ('A'.ord + scancode - 4).chr.to_s if scancode.in?(4..29)
        return (scancode - 29).to_s if scancode.in?(30..38)
        return "0" if scancode == 39
        OPTIONS.find { |option| option[1] == scancode }.try(&.[0]) || "Scancode #{scancode}"
      end

      def self.controller_button_name(button : Int32) : String
        CONTROLLER_BUTTON_OPTIONS.find { |option| option[1] == button }.try(&.[0]) || "Button #{button}"
      end

      # Restores the in-memory keyboard view from a complete settings snapshot.
      # The caller owns writing that snapshot, which makes dialog cancellation
      # one transaction rather than one disk write per action.
      def restore(snapshot : Hash(String, String)) : Nil
        @settings = snapshot.dup
        ACTIONS.each do |action|
          value = snapshot["binding.#{action}"]?.try(&.to_i?)
          @scancodes[action] = value && valid_scancode?(value) ? value : DEFAULTS[action]
        end
      end

      private def load : Nil
        @settings.each do |key, value|
          next unless key.starts_with?("binding.")
          action = ACTIONS.find { |candidate| candidate.to_s == key[8..] }
          scancode = value.to_i?
          @scancodes[action] = scancode if action && scancode && valid_scancode?(scancode)
        end
      end

      private def save : Nil
        ACTIONS.each { |action| @settings["binding.#{action}"] = @scancodes[action].to_s }
        @store.save_settings(@settings)
      end

      private def valid_scancode?(scancode : Int32) : Bool
        scancode.in?(0...SDL_NUM_SCANCODES)
      end
    end
  end
end
