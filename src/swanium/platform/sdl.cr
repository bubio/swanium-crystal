require "./audio_resampler"
require "../frontend/video_test_pattern"
require "../frontend/native_controls"

module Swanium
  module Platform
    class SdlError < Exception
    end

    # SDL stays behind this small, checked interface. The emulator core never
    # depends on the C API directly.
    module Sdl
      WINDOWPOS_CENTERED           = 0x2FFF0000_i32
      INIT_VIDEO                   = 0x00000020_u32
      INIT_AUDIO                   = 0x00000010_u32
      INIT_GAMECONTROLLER          = 0x00002000_u32
      WINDOW_SHOWN                 = 0x00000004_u32
      WINDOW_HIDDEN                = 0x00000008_u32
      WINDOW_FULLSCREEN_DESKTOP    = 0x00001001_u32
      RENDERER_ACCELERATED         = 0x00000002_u32
      TEXTUREACCESS_STREAMING      =              1
      PIXELFORMAT_RGBA32           =  376840196_u32 # ABGR8888 on little-endian hosts
      AUDIO_FRAMES_PER_BUFFER      =        256_u16
      AUDIO_PREROLL_FRAMES         =              3
      AUDIO_MAX_QUEUE_BYTES        =      9_600_u32 # 100 ms at 24 kHz stereo S16
      AUDIO_ALLOW_RATE_CHANGE      =           0x01
      AUDIO_ALLOW_SAMPLES_CHANGE   =           0x08
      CARTRIDGE_SAVE_FLUSH_SECONDS =          2_u64
      FRAME_RATE                   = Core::Apu::MASTER_CLOCK.to_f64 / Core::Machine::CYCLES_PER_FRAME.to_f64
      EVENT_QUIT                   =  0x100_u32
      EVENT_KEYDOWN                =  0x300_u32
      EVENT_JOYSTICK_ADDED         =  0x605_u32
      EVENT_JOYSTICK_REMOVED       =  0x606_u32
      EVENT_CONTROLLER_ADDED       =  0x653_u32
      EVENT_CONTROLLER_REMOVED     =  0x654_u32
      PAD_DEAD_ZONE                = 16_000_i16
      PAD_LEFT_X                   =          0
      PAD_LEFT_Y                   =          1
      PAD_RIGHT_X                  =          2
      PAD_RIGHT_Y                  =          3
      PAD_A                        =          0
      PAD_B                        =          1
      PAD_START                    =          6
      PAD_DPAD_UP                  =         11
      PAD_DPAD_DOWN                =         12
      PAD_DPAD_LEFT                =         13
      PAD_DPAD_RIGHT               =         14
      HAT_UP                       =    0x01_u8
      HAT_RIGHT                    =    0x02_u8
      HAT_DOWN                     =    0x04_u8
      HAT_LEFT                     =    0x08_u8
      {% if flag?(:linux) %}
        GAME_WINDOW_FLAGS = WINDOW_HIDDEN
      {% else %}
        GAME_WINDOW_FLAGS = WINDOW_SHOWN
      {% end %}

      # SDL scancodes are layout-independent and therefore stable for games.
      SC_A        =  4
      SC_D        =  7
      SC_S        = 22
      SC_W        = 26
      SC_X        = 27
      SC_Z        = 29
      SC_RETURN   = 40
      SC_ESCAPE   = 41
      SC_SPACE    = 44
      SC_F1       = 58
      SC_F5       = 62
      SC_F9       = 66
      SC_N        = 17
      SC_1        = 30
      SC_2        = 31
      SC_3        = 32
      SC_PAGEUP   = 75
      SC_PAGEDOWN = 78
      SC_RIGHT    = 79
      SC_LEFT     = 80
      SC_DOWN     = 81
      SC_UP       = 82

      @[Link("SDL2")]
      lib LibSDL
        struct Rect
          x : Int32
          y : Int32
          w : Int32
          h : Int32
        end

        struct Event
          type : UInt32
          padding : StaticArray(UInt8, 52)
        end

        struct KeyboardEvent
          type : UInt32
          timestamp : UInt32
          window_id : UInt32
          state : UInt8
          repeat : UInt8
          padding : UInt16
          scancode : Int32
          keycode : Int32
          modifiers : UInt16
          unused : UInt32
        end

        struct JoystickDeviceEvent
          type : UInt32
          timestamp : UInt32
          which : Int32
        end

        struct AudioSpec
          freq : Int32
          format : UInt16
          channels : UInt8
          silence : UInt8
          samples : UInt16
          padding : UInt16
          size : UInt32
          callback : Void*
          userdata : Void*
        end

        fun init = SDL_Init(flags : UInt32) : Int32
        fun set_hint = SDL_SetHint(name : LibC::Char*, value : LibC::Char*) : Int32
        fun quit = SDL_Quit : Nil
        fun get_error = SDL_GetError : LibC::Char*
        fun create_window = SDL_CreateWindow(title : LibC::Char*, x : Int32, y : Int32, width : Int32, height : Int32, flags : UInt32) : Void*
        fun create_window_from = SDL_CreateWindowFrom(native_data : Void*) : Void*
        fun destroy_window = SDL_DestroyWindow(window : Void*) : Nil
        fun get_window_position = SDL_GetWindowPosition(window : Void*, x : Int32*, y : Int32*) : Nil
        fun set_window_size = SDL_SetWindowSize(window : Void*, width : Int32, height : Int32) : Nil
        fun set_window_fullscreen = SDL_SetWindowFullscreen(window : Void*, flags : UInt32) : Int32
        fun create_renderer = SDL_CreateRenderer(window : Void*, index : Int32, flags : UInt32) : Void*
        fun destroy_renderer = SDL_DestroyRenderer(renderer : Void*) : Nil
        fun create_texture = SDL_CreateTexture(renderer : Void*, format : UInt32, access : Int32, width : Int32, height : Int32) : Void*
        fun destroy_texture = SDL_DestroyTexture(texture : Void*) : Nil
        fun set_texture_scale_mode = SDL_SetTextureScaleMode(texture : Void*, scale_mode : Int32) : Int32
        fun update_texture = SDL_UpdateTexture(texture : Void*, rect : Void*, pixels : Void*, pitch : Int32) : Int32
        fun render_clear = SDL_RenderClear(renderer : Void*) : Int32
        fun render_copy = SDL_RenderCopy(renderer : Void*, texture : Void*, source : Void*, destination : Void*) : Int32
        fun get_renderer_output_size = SDL_GetRendererOutputSize(renderer : Void*, width : Int32*, height : Int32*) : Int32
        fun render_present = SDL_RenderPresent(renderer : Void*) : Nil
        fun poll_event = SDL_PollEvent(event : Event*) : Int32
        fun get_keyboard_state = SDL_GetKeyboardState(count : Int32*) : UInt8*
        fun num_joysticks = SDL_NumJoysticks : Int32
        fun is_game_controller = SDL_IsGameController(index : Int32) : Int32
        fun game_controller_open = SDL_GameControllerOpen(index : Int32) : Void*
        fun game_controller_close = SDL_GameControllerClose(controller : Void*) : Nil
        fun game_controller_get_joystick = SDL_GameControllerGetJoystick(controller : Void*) : Void*
        fun game_controller_get_attached = SDL_GameControllerGetAttached(controller : Void*) : Int32
        fun game_controller_get_button = SDL_GameControllerGetButton(controller : Void*, button : Int32) : UInt8
        fun game_controller_get_axis = SDL_GameControllerGetAxis(controller : Void*, axis : Int32) : Int16
        fun joystick_open = SDL_JoystickOpen(index : Int32) : Void*
        fun joystick_close = SDL_JoystickClose(joystick : Void*) : Nil
        fun joystick_get_attached = SDL_JoystickGetAttached(joystick : Void*) : Int32
        fun joystick_get_button = SDL_JoystickGetButton(joystick : Void*, button : Int32) : UInt8
        fun joystick_get_axis = SDL_JoystickGetAxis(joystick : Void*, axis : Int32) : Int16
        fun joystick_get_hat = SDL_JoystickGetHat(joystick : Void*, hat : Int32) : UInt8
        fun joystick_attach_virtual = SDL_JoystickAttachVirtual(type : Int32, axes : Int32, buttons : Int32, hats : Int32) : Int32
        fun joystick_detach_virtual = SDL_JoystickDetachVirtual(device_index : Int32) : Int32
        fun joystick_set_virtual_button = SDL_JoystickSetVirtualButton(joystick : Void*, button : Int32, value : UInt8) : Int32
        fun joystick_update = SDL_JoystickUpdate : Nil
        fun get_performance_counter = SDL_GetPerformanceCounter : UInt64
        fun get_performance_frequency = SDL_GetPerformanceFrequency : UInt64
        fun delay = SDL_Delay(milliseconds : UInt32) : Nil
        fun open_audio_device = SDL_OpenAudioDevice(device : LibC::Char*, capture : Int32, desired : AudioSpec*, obtained : AudioSpec*, allowed_changes : Int32) : UInt32
        fun close_audio_device = SDL_CloseAudioDevice(device : UInt32) : Nil
        fun pause_audio_device = SDL_PauseAudioDevice(device : UInt32, pause : Int32) : Nil
        fun queue_audio = SDL_QueueAudio(device : UInt32, data : Void*, length : UInt32) : Int32
        fun get_queued_audio_size = SDL_GetQueuedAudioSize(device : UInt32) : UInt32
        fun clear_queued_audio = SDL_ClearQueuedAudio(device : UInt32) : Nil
      end

      # Prefer SDL's standardized GameController mapping, but do not discard a
      # connected HID controller merely because SDL has no mapping for it.
      # The generic fallback follows the common SDL joystick convention:
      # buttons use their raw indices, hats provide the D-pad, and axes 0–3
      # provide the two sticks.
      private class Controller
        def self.open_at(index : Int32) : Controller?
          if LibSDL.is_game_controller(index) != 0
            gamepad = LibSDL.game_controller_open(index)
            return new(gamepad, Pointer(Void).null) unless gamepad.null?
          else
            joystick = LibSDL.joystick_open(index)
            return new(Pointer(Void).null, joystick) unless joystick.null?
          end
          nil
        end

        def self.open_first : Controller?
          index = 0
          while index < LibSDL.num_joysticks
            if LibSDL.is_game_controller(index) != 0
              controller = open_at(index)
              return controller if controller
            end
            index += 1
          end

          # If a recognized controller is present, it always wins over the
          # raw fallback so its standardized button names remain meaningful.
          index = 0
          while index < LibSDL.num_joysticks
            if LibSDL.is_game_controller(index) == 0
              controller = open_at(index)
              return controller if controller
            end
            index += 1
          end
          nil
        end

        def initialize(@gamepad : Void*, @joystick : Void*)
        end

        def attached? : Bool
          @gamepad.null? ? LibSDL.joystick_get_attached(@joystick) != 0 : LibSDL.game_controller_get_attached(@gamepad) != 0
        end

        def button(index : Int32) : UInt8
          @gamepad.null? ? LibSDL.joystick_get_button(@joystick, index) : LibSDL.game_controller_get_button(@gamepad, index)
        end

        def axis(index : Int32) : Int16
          @gamepad.null? ? LibSDL.joystick_get_axis(@joystick, index) : LibSDL.game_controller_get_axis(@gamepad, index)
        end

        def generic? : Bool
          @gamepad.null?
        end

        def hat : UInt8
          generic? ? LibSDL.joystick_get_hat(@joystick, 0) : 0_u8
        end

        def close : Nil
          @gamepad.null? ? LibSDL.joystick_close(@joystick) : LibSDL.game_controller_close(@gamepad)
        end

        def set_virtual_button(index : Int32, value : UInt8) : Int32
          joystick = @gamepad.null? ? @joystick : LibSDL.game_controller_get_joystick(@gamepad)
          LibSDL.joystick_set_virtual_button(joystick, index, value)
        end
      end

      private def self.create_game_window(controls : Frontend::NativeControls, title : String, x : Int32, y : Int32,
                                          game_width : Int32, game_height : Int32, scale : Int32, flags : UInt32) : Void*
        window = Pointer(Void).null
        {% if flag?(:linux) %}
          native_window = controls.install_menus(game_width, game_height, x, y)
          window = LibSDL.create_window_from(native_window)
        {% else %}
          {% if flag?(:windows) %}
            window = LibSDL.create_window(title, x, y, game_width * scale, game_height * scale + 28, flags)
          {% else %}
            window = LibSDL.create_window(title, x, y, game_width * scale, game_height * scale + 22, flags)
          {% end %}
          controls.install_menus
        {% end %}
        raise SdlError.new(error_message) if window.null?
        window
      end

      private def self.resize_game_window(controls : Frontend::NativeControls, window : Void*, width : Int32, height : Int32, scale : Int32) : Nil
        {% if flag?(:linux) %}
          controls.resize_game(width, height, scale)
          # SDL_CreateWindowFrom does not reliably observe GTK's child-window
          # allocation changes. Resize the foreign SDL wrapper explicitly so
          # its renderer output follows the selected integer scale.
          LibSDL.set_window_size(window, width * scale, height * scale)
        {% else %}
          LibSDL.set_window_size(window, width * scale, height * scale + controls.reserved_status_height(window))
        {% end %}
      end

      private def self.sync_game_window_size(window : Void*) : Nil
        {% if flag?(:linux) %}
          width, height = Frontend::LinuxMenu.game_size
          LibSDL.set_window_size(window, width, height) if width > 0 && height > 0
        {% end %}
      end

      # Resources which belong to the application rather than to a loaded
      # cartridge. Keeping these alive avoids replacing the native top-level
      # window whenever Open ROM is used.
      class WindowSession
        getter controls : Frontend::NativeControls
        getter window : Void*
        getter renderer : Void*
        property scale : Int32
        property fullscreen : Bool

        def initialize(@controls, @window, @renderer, @scale, @fullscreen = false)
        end
      end

      def self.open_window_session(title : String = "Swanium Crystal") : WindowSession
        controls = Frontend::NativeControls.start(title)
        if initialize_sdl(INIT_VIDEO | INIT_AUDIO | INIT_GAMECONTROLLER) != 0
          controls.close
          raise SdlError.new(error_message)
        end
        window = Pointer(Void).null
        renderer = Pointer(Void).null
        begin
          window_x, window_y = restored_window_position
          scale = controls.initial_scale
          window = create_game_window(controls, title, window_x, window_y,
            Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT, scale, GAME_WINDOW_FLAGS)
          renderer = LibSDL.create_renderer(window, -1, RENDERER_ACCELERATED)
          renderer = LibSDL.create_renderer(window, -1, 0_u32) if renderer.null?
          raise SdlError.new(error_message) if renderer.null?
          {% if flag?(:linux) %}
            Frontend::LinuxMenu.present
          {% end %}
          controls.attach_status(window)
          resize_game_window(controls, window, Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT, scale)
          WindowSession.new(controls, window, renderer, scale)
        rescue ex
          LibSDL.destroy_renderer(renderer) unless renderer.null?
          LibSDL.destroy_window(window) unless window.null?
          LibSDL.quit
          controls.close
          raise ex
        end
      end

      def self.close_window_session(session : WindowSession) : Nil
        save_window_position(session.window) unless session.fullscreen
        session.controls.detach_status
        LibSDL.destroy_renderer(session.renderer)
        LibSDL.destroy_window(session.window)
        LibSDL.quit
        session.controls.close
      end

      # Interactive, copyright-free display/input verification program. It
      # stays open until the window close button is pressed. Escape leaves
      # fullscreen mode when it is active.
      def self.video_demo(frame_limit : Int32? = nil) : Nil
        controls = Frontend::NativeControls.start("Video demo")
        if initialize_sdl(INIT_VIDEO | INIT_AUDIO | INIT_GAMECONTROLLER) != 0
          controls.close
          raise SdlError.new(error_message)
        end

        window = Pointer(Void).null
        renderer = Pointer(Void).null
        texture = Pointer(Void).null
        controller = nil.as(Controller?)
        audio_device = 0_u32
        scale = controls.initial_scale
        begin
          window_x, window_y = restored_window_position
          window = create_game_window(controls,
            "Swanium Crystal - video and input test",
            window_x, window_y,
            Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT,
            scale, GAME_WINDOW_FLAGS
          )
          renderer = LibSDL.create_renderer(window, -1, RENDERER_ACCELERATED)
          renderer = LibSDL.create_renderer(window, -1, 0_u32) if renderer.null?
          raise SdlError.new(error_message) if renderer.null?
          {% if flag?(:linux) %}
            Frontend::LinuxMenu.present
          {% end %}
          texture = LibSDL.create_texture(renderer, PIXELFORMAT_RGBA32, TEXTUREACCESS_STREAMING,
            Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT)
          raise SdlError.new(error_message) if texture.null?
          renderer_mode = controls.initial_renderer
          check(LibSDL.set_texture_scale_mode(texture, renderer_mode))
          controls.attach_status(window)
          resize_game_window(controls, window, Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT, scale)
          controller = Controller.open_first
          controls.update_state_slots("video-demo")

          desired = LibSDL::AudioSpec.new
          desired.freq = Core::Apu::OUTPUT_SAMPLE_RATE.to_i32
          desired.format = 0x8010_u16 # AUDIO_S16SYS
          desired.channels = 2_u8
          desired.samples = AUDIO_FRAMES_PER_BUFFER
          desired.callback = Pointer(Void).null
          desired.userdata = Pointer(Void).null
          audio_device = LibSDL.open_audio_device(Pointer(LibC::Char).null, 0, pointerof(desired), Pointer(LibSDL::AudioSpec).null, 0)
          raise SdlError.new(error_message) if audio_device == 0_u32
          LibSDL.pause_audio_device(audio_device, 0)

          bus = Core::WonderSwanBus.new(model: Core::WonderSwanModel::Crystal)
          machine = Core::Machine.new
          debugger = Frontend::Debugger.new
          machine.reset(bus, 0_u16, 0_u16)
          Frontend::VideoTestPattern.configure(bus)
          configure_audio_test(bus)
          0x10000.times { |address| bus.write_u8(address.to_u32, 0x90_u8) }
          event = uninitialized LibSDL::Event
          running = true
          frequency = LibSDL.get_performance_frequency
          frame_ticks = wonder_swan_frame_ticks(frequency)
          next_frame = LibSDL.get_performance_counter
          next_emulation_frame = next_frame
          presented_frames = 0_u32
          audio_underruns = 0_u32
          fps = FRAME_RATE
          fps_anchor = LibSDL.get_performance_counter
          emulated_frames = 0_u32
          fullscreen = false
          while running && !controls.quit_requested && frame_limit.try { |limit| presented_frames < limit } != false
            while LibSDL.poll_event(pointerof(event)) != 0
              running = false if event.type == EVENT_QUIT
              if controller.nil? && (event.type == EVENT_CONTROLLER_ADDED || event.type == EVENT_JOYSTICK_ADDED)
                controller = Controller.open_first
              end
              if (event.type == EVENT_CONTROLLER_REMOVED || event.type == EVENT_JOYSTICK_REMOVED) && controller.try(&.attached?) == false
                controller.not_nil!.close
                controller = Controller.open_first
              end
              if event.type == EVENT_KEYDOWN
                keyboard = pointerof(event).as(LibSDL::KeyboardEvent*).value
                unless controls.capture_keyboard(keyboard.scancode)
                  handle_debug_key(keyboard.scancode, keyboard.repeat, controls, debugger, machine, bus, audio_device, "video-demo")
                end
              end
            end
            controls.pump
            controller = capture_controller_binding(controls, controller)
            if controls.take_pause_request?
              debugger.toggle_pause
              LibSDL.pause_audio_device(audio_device, debugger.paused ? 1 : 0)
            end
            if controls.take_reset_request?
              machine.reset(bus, 0_u16, 0_u16)
              Frontend::VideoTestPattern.configure(bus)
              configure_audio_test(bus)
              LibSDL.clear_queued_audio(audio_device)
            end
            if requested_scale = controls.take_scale_request
              scale = requested_scale
              resize_game_window(controls, window, Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT, scale)
              controls.save_scale(scale)
            end
            if controls.take_fullscreen_request?
              fullscreen = !fullscreen
              {% if flag?(:linux) %}
                Frontend::LinuxMenu.fullscreen = fullscreen
              {% else %}
                check(LibSDL.set_window_fullscreen(window, fullscreen ? WINDOW_FULLSCREEN_DESKTOP : 0_u32))
              {% end %}
            end
            if requested_renderer = controls.take_renderer_request
              renderer_mode = requested_renderer
              check(LibSDL.set_texture_scale_mode(texture, renderer_mode))
              controls.save_renderer(renderer_mode)
            end
            if slot = controls.take_save_state_request
              save_state_with_feedback(controls, machine, bus, "video-demo", slot)
            end
            if slot = controls.take_load_state_request
              load_state_with_feedback(controls, machine, bus, "video-demo", slot, audio_device)
            end
            keys, escape = input_state(controller)
            if escape && fullscreen
              fullscreen = false
              {% if flag?(:linux) %}
                Frontend::LinuxMenu.fullscreen = false
              {% else %}
                check(LibSDL.set_window_fullscreen(window, 0_u32))
              {% end %}
            end
            if debugger.paused
              debugger.run_instruction?(machine, bus)
              next_emulation_frame = LibSDL.get_performance_counter
            else
              Frontend::VideoTestPattern.apply_input(bus, keys)
              now = LibSDL.get_performance_counter
              while next_emulation_frame <= now
                machine.run_wonder_swan_frame(bus, keys)
                emulated_frames &+= 1_u32
                next_emulation_frame &+= frame_ticks
              end
            end
            rgba = machine.framebuffer_rgba
            queued_audio = LibSDL.get_queued_audio_size(audio_device)
            audio_underruns &+= 1_u32 if presented_frames > 2_u32 && queued_audio < 256_u32 && !debugger.paused
            unless debugger.paused
              queue_audio(audio_device, machine.apu.drain_samples, nil, controls.volume)
            end
            latency_ms = queued_audio * 1000_u32 // (Core::Apu::OUTPUT_SAMPLE_RATE * 4_u32)
            debugger.render(rgba, machine, bus, latency_ms, audio_underruns)
            elapsed = LibSDL.get_performance_counter - fps_anchor
            if elapsed >= frequency // 2_u64
              fps = emulated_frames.to_f64 * frequency.to_f64 / elapsed.to_f64
              emulated_frames = 0_u32
              fps_anchor = LibSDL.get_performance_counter
            end
            controls.update_status("Video demo", fps, debugger.paused)
            controls.update_menu_state(debugger.paused, scale, fullscreen, renderer_mode)
            sync_game_window_size(window)
            check(LibSDL.update_texture(texture, Pointer(Void).null, rgba.to_unsafe.as(Void*), Core::Ppu::SCREEN_WIDTH * 4))
            check(LibSDL.render_clear(renderer))
            render_game(renderer, texture, Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT, controls.reserved_status_height(window))
            LibSDL.render_present(renderer)
            presented_frames &+= 1_u32
            # Pace to the WonderSwan's 159-line frame period, independently of
            # the host display's refresh rate.
            next_frame = wait_for_next_frame(next_frame, frame_ticks, frequency)
          end
        ensure
          save_window_position(window) unless window.null? || fullscreen
          LibSDL.close_audio_device(audio_device) unless audio_device == 0_u32
          controller.try(&.close)
          LibSDL.destroy_texture(texture) unless texture.null?
          LibSDL.destroy_renderer(renderer) unless renderer.null?
          controls.detach_status
          LibSDL.destroy_window(window) unless window.null?
          LibSDL.quit
          controls.close
        end
      end

      # Run one explicitly selected local cartridge. File loading and filename
      # handling stay in the application layer; this method receives only
      # validated bytes and a display/save label.
      # Returns a newly selected ROM path when the native File > Open ROM…
      # action asks the application layer to replace the current cartridge.
      def self.play(cartridge : Core::CartridgeImage, title : String, frame_limit : UInt32? = nil,
                    verify_state_roundtrip : Bool = false, session : WindowSession? = nil) : String?
        owned_session = session.nil?
        active_session = session || open_window_session("Swanium Crystal - #{title}")
        controls = active_session.controls
        window = active_session.window
        renderer = active_session.renderer
        texture = Pointer(Void).null
        controller = nil.as(Controller?)
        audio_device = 0_u32
        opened_rom_path = nil.as(String?)
        bus = Core::WonderSwanBus.from_cartridge(cartridge)
        machine = Core::Machine.new
        machine.reset(bus)
        debugger = Frontend::Debugger.new
        vertical = cartridge.header.vertical
        state_id = cartridge.identity
        display_width = vertical ? Core::Ppu::SCREEN_HEIGHT : Core::Ppu::SCREEN_WIDTH
        display_height = vertical ? Core::Ppu::SCREEN_WIDTH : Core::Ppu::SCREEN_HEIGHT
        rotated_rgba = vertical ? Bytes.new(Core::Ppu::SCREEN_WIDTH * Core::Ppu::SCREEN_HEIGHT * 4, 0_u8) : nil
        scale = active_session.scale
        cartridge_save_ready = false
        begin
          controls.refresh_recent_roms
          StateStore.default.load_cartridge_save(bus, state_id, title)
          cartridge_save_ready = true
          texture = LibSDL.create_texture(renderer, PIXELFORMAT_RGBA32, TEXTUREACCESS_STREAMING,
            display_width, display_height)
          raise SdlError.new(error_message) if texture.null?
          renderer_mode = controls.initial_renderer
          check(LibSDL.set_texture_scale_mode(texture, renderer_mode))
          resize_game_window(controls, window, display_width, display_height, scale)
          controller = Controller.open_first
          controls.update_state_slots(state_id)

          desired = LibSDL::AudioSpec.new
          desired.freq = Core::Apu::OUTPUT_SAMPLE_RATE.to_i32
          desired.format = 0x8010_u16
          desired.channels = 2_u8
          desired.samples = AUDIO_FRAMES_PER_BUFFER
          desired.callback = Pointer(Void).null
          desired.userdata = Pointer(Void).null
          obtained = LibSDL::AudioSpec.new
          audio_device = LibSDL.open_audio_device(Pointer(LibC::Char).null, 0, pointerof(desired), pointerof(obtained),
            AUDIO_ALLOW_RATE_CHANGE | AUDIO_ALLOW_SAMPLES_CHANGE)
          raise SdlError.new(error_message) if audio_device == 0_u32
          raise SdlError.new("SDL2 selected an unsupported audio format") unless obtained.format == desired.format && obtained.channels == 2_u8
          resampler = AudioResampler.new(Core::Apu::OUTPUT_SAMPLE_RATE.to_i32, obtained.freq)
          AUDIO_PREROLL_FRAMES.times do
            machine.run_wonder_swan_frame(bus)
            queue_audio(audio_device, machine.apu.drain_samples, resampler)
          end
          LibSDL.pause_audio_device(audio_device, 0)

          event = uninitialized LibSDL::Event
          running = true
          frequency = LibSDL.get_performance_frequency
          last_cartridge_save = LibSDL.get_performance_counter
          frame_ticks = wonder_swan_frame_ticks(frequency)
          next_frame = LibSDL.get_performance_counter
          presented_frames = 0_u32
          audio_underruns = 0_u32
          fps = FRAME_RATE
          fps_anchor = LibSDL.get_performance_counter
          emulated_frames = 0_u32
          fullscreen = active_session.fullscreen
          while running && !controls.quit_requested && frame_limit.try { |limit| presented_frames < limit } != false
            while LibSDL.poll_event(pointerof(event)) != 0
              running = false if event.type == EVENT_QUIT
              if controller.nil? && (event.type == EVENT_CONTROLLER_ADDED || event.type == EVENT_JOYSTICK_ADDED)
                controller = Controller.open_first
              end
              if (event.type == EVENT_CONTROLLER_REMOVED || event.type == EVENT_JOYSTICK_REMOVED) && controller.try(&.attached?) == false
                controller.not_nil!.close
                controller = Controller.open_first
              end
              if event.type == EVENT_KEYDOWN
                keyboard = pointerof(event).as(LibSDL::KeyboardEvent*).value
                unless controls.capture_keyboard(keyboard.scancode)
                  handle_debug_key(keyboard.scancode, keyboard.repeat, controls, debugger, machine, bus, audio_device, state_id)
                end
              end
            end
            controls.pump
            controller = capture_controller_binding(controls, controller)
            if path = controls.take_open_rom_path
              opened_rom_path = path
              running = false
              next
            end
            if controls.take_pause_request?
              debugger.toggle_pause
              LibSDL.pause_audio_device(audio_device, debugger.paused ? 1 : 0)
            end
            if controls.take_reset_request?
              machine.reset(bus)
              LibSDL.clear_queued_audio(audio_device)
            end
            if requested_scale = controls.take_scale_request
              scale = requested_scale
              active_session.scale = scale
              resize_game_window(controls, window, display_width, display_height, scale)
              controls.save_scale(scale)
            end
            if controls.take_fullscreen_request?
              fullscreen = !fullscreen
              active_session.fullscreen = fullscreen
              {% if flag?(:linux) %}
                Frontend::LinuxMenu.fullscreen = fullscreen
              {% else %}
                check(LibSDL.set_window_fullscreen(window, fullscreen ? WINDOW_FULLSCREEN_DESKTOP : 0_u32))
              {% end %}
            end
            if requested_renderer = controls.take_renderer_request
              renderer_mode = requested_renderer
              check(LibSDL.set_texture_scale_mode(texture, renderer_mode))
              controls.save_renderer(renderer_mode)
            end
            if slot = controls.take_save_state_request
              save_state_with_feedback(controls, machine, bus, state_id, slot)
            end
            if slot = controls.take_load_state_request
              load_state_with_feedback(controls, machine, bus, state_id, slot, audio_device)
            end
            if verify_state_roundtrip && presented_frames == 5_u32
              bus.write_u8(0x10000_u32, 0x5A_u8) if bus.has_save_ram?
              StateStore.default.save(machine, bus, state_id, 0)
              bus.write_u8(0x10000_u32, 0xA5_u8) if bus.has_save_ram?
              StateStore.default.load(machine, bus, state_id, 0)
              if bus.has_save_ram? && bus.read_u8(0x10000_u32) != 0x5A_u8
                raise SdlError.new("save-state round-trip did not restore cartridge RAM")
              end
              controls.update_state_slots(state_id)
              LibSDL.clear_queued_audio(audio_device)
            end
            keys, escape = input_state(controller)
            # The display rotates left, so host directions need the opposite
            # (right) compensation to keep on-screen movement intuitive.
            keys = rotate_input_right(keys) if vertical
            if escape && fullscreen
              fullscreen = false
              active_session.fullscreen = false
              {% if flag?(:linux) %}
                Frontend::LinuxMenu.fullscreen = false
              {% else %}
                check(LibSDL.set_window_fullscreen(window, 0_u32))
              {% end %}
            end
            queued_audio = LibSDL.get_queued_audio_size(audio_device)
            if debugger.paused
              debugger.run_instruction?(machine, bus)
            else
              # Match the original frontend's audio-led worker: catch up when
              # the host callback has drained below 50 ms, but never run an
              # unbounded burst on the UI thread.
              frames_run = 0
              while queued_audio < audio_target_bytes(obtained.freq) && frames_run < 4
                machine.run_wonder_swan_frame(bus, keys)
                emulated_frames &+= 1_u32
                queue_audio(audio_device, machine.apu.drain_samples, resampler, controls.volume)
                queued_audio = LibSDL.get_queued_audio_size(audio_device)
                frames_run += 1
              end
            end
            audio_underruns &+= 1_u32 if presented_frames > 2_u32 && queued_audio < 1_024_u32 && !debugger.paused
            latency_ms = queued_audio * 1000_u32 // (obtained.freq.to_u32 * 4_u32)
            rgba = machine.framebuffer_rgba
            debugger.render(rgba, machine, bus, latency_ms, audio_underruns)
            displayed_rgba = if destination = rotated_rgba
                               rotate_left(rgba, destination)
                               destination
                             else
                               rgba
                             end
            elapsed = LibSDL.get_performance_counter - fps_anchor
            if elapsed >= frequency // 2_u64
              fps = emulated_frames.to_f64 * frequency.to_f64 / elapsed.to_f64
              emulated_frames = 0_u32
              fps_anchor = LibSDL.get_performance_counter
            end
            controls.update_status(title, fps, debugger.paused)
            controls.update_menu_state(debugger.paused, scale, fullscreen, renderer_mode)
            save_now = LibSDL.get_performance_counter
            if bus.cartridge_save_dirty? && save_now - last_cartridge_save >= frequency * CARTRIDGE_SAVE_FLUSH_SECONDS
              flush_cartridge_save(controls, bus, state_id)
              # Throttle both successful writes and error reporting. A failed
              # write remains dirty and is retried at the next interval.
              last_cartridge_save = save_now
            end
            sync_game_window_size(window)
            check(LibSDL.update_texture(texture, Pointer(Void).null, displayed_rgba.to_unsafe.as(Void*), display_width * 4))
            check(LibSDL.render_clear(renderer))
            render_game(renderer, texture, display_width, display_height, controls.reserved_status_height(window))
            LibSDL.render_present(renderer)
            presented_frames &+= 1_u32
            next_frame = wait_for_next_frame(next_frame, frame_ticks, frequency)
          end
        ensure
          begin
            flush_cartridge_save(controls, bus, state_id) if cartridge_save_ready
          ensure
            LibSDL.close_audio_device(audio_device) unless audio_device == 0_u32
            controller.try(&.close)
            LibSDL.destroy_texture(texture) unless texture.null?
            close_window_session(active_session) if owned_session
          end
        end
        opened_rom_path
      end

      def self.smoke_test : Nil
        {% if flag?(:linux) %}
          controls = Frontend::NativeControls.start("Swanium Crystal SDL2 smoke test")
          if initialize_sdl(INIT_VIDEO | INIT_GAMECONTROLLER) != 0
            controls.close
            raise SdlError.new(error_message)
          end
          window = Pointer(Void).null
          renderer = Pointer(Void).null
          texture = Pointer(Void).null
          smoke_controller = nil.as(Controller?)
          smoke_scale = controls.initial_scale
          begin
            window = create_game_window(controls, "Swanium Crystal SDL2 smoke test",
              WINDOWPOS_CENTERED, WINDOWPOS_CENTERED, 224, 144, smoke_scale, WINDOW_SHOWN)
            renderer = LibSDL.create_renderer(window, -1, RENDERER_ACCELERATED)
            renderer = LibSDL.create_renderer(window, -1, 0_u32) if renderer.null?
            raise SdlError.new(error_message) if renderer.null?
            Frontend::LinuxMenu.present
            raise SdlError.new("GTK game window must not be user-resizable") if Frontend::LinuxMenu.window_resizable?
            texture = LibSDL.create_texture(renderer, PIXELFORMAT_RGBA32, TEXTUREACCESS_STREAMING, 224, 144)
            raise SdlError.new(error_message) if texture.null?
            pixels = Bytes.new(224 * 144 * 4, 0x40_u8)
            check(LibSDL.update_texture(texture, Pointer(Void).null, pixels.to_unsafe.as(Void*), 224 * 4))
            check(LibSDL.render_clear(renderer))
            render_game(renderer, texture, 224, 144, 0)
            LibSDL.render_present(renderer)
            expect_keyboard = ENV["SWANIUM_EXPECT_KEYBOARD_SMOKE"]? == "1"
            keyboard_smoke_frames = ENV["SWANIUM_KEYBOARD_SMOKE_FRAMES"]?.try(&.to_i?) || 600
            keyboard_seen = false
            joystick_added = false
            joystick_removed = false
            product_controller_opened = false
            virtual_joystick = -1
            smoke_width = 224
            smoke_height = 144
            event = uninitialized LibSDL::Event
            (expect_keyboard ? {keyboard_smoke_frames, 110}.max : 110).times do |frame|
              if frame == 0
                Frontend::LinuxMenu.smoke_open_settings
              elsif frame == 1
                raise SdlError.new("GTK settings window did not open") unless Frontend::LinuxMenu.smoke_settings_visible?
                raise SdlError.new("GTK settings did not show the default controller mapping") unless Frontend::LinuxMenu.smoke_direction(0) == 1
                Frontend::LinuxMenu.smoke_set_direction(0, 2)
              elsif frame == 2
                Frontend::LinuxMenu.smoke_finish_settings(false)
              elsif frame == 3
                raise SdlError.new("GTK settings window did not close after Cancel") if Frontend::LinuxMenu.smoke_settings_visible?
                Frontend::LinuxMenu.smoke_open_settings
              elsif frame == 4
                raise SdlError.new("GTK settings window did not reopen") unless Frontend::LinuxMenu.smoke_settings_visible?
                raise SdlError.new("GTK settings Cancel did not restore the controller mapping") unless Frontend::LinuxMenu.smoke_direction(0) == 1
                Frontend::LinuxMenu.smoke_set_direction(0, 2)
              elsif frame == 5
                Frontend::LinuxMenu.smoke_finish_settings(true)
              elsif frame == 6
                raise SdlError.new("GTK settings window did not close after Apply") if Frontend::LinuxMenu.smoke_settings_visible?
                Frontend::LinuxMenu.smoke_open_settings
              elsif frame == 7
                raise SdlError.new("GTK settings window did not reopen after Apply") unless Frontend::LinuxMenu.smoke_settings_visible?
                raise SdlError.new("GTK settings Apply did not preserve the controller mapping") unless Frontend::LinuxMenu.smoke_direction(0) == 2
                Frontend::LinuxMenu.smoke_finish_settings(false)
              elsif frame == 8
                raise SdlError.new("GTK settings window did not close after verification") if Frontend::LinuxMenu.smoke_settings_visible?
              elsif frame == 65
                Frontend::LinuxMenu.fullscreen = true
              elsif frame == 80
                raise SdlError.new("GTK window manager did not enter fullscreen") unless Frontend::LinuxMenu.fullscreen?
              elsif frame == 90
                Frontend::LinuxMenu.fullscreen = false
              elsif frame == 100
                raise SdlError.new("GTK window manager did not leave fullscreen") if Frontend::LinuxMenu.fullscreen?
              end
              check(LibSDL.set_texture_scale_mode(texture, 1)) if frame == 12
              check(LibSDL.set_texture_scale_mode(texture, 0)) if frame == 14
              if frame == 11
                # An unmapped virtual joystick exercises the same generic HID
                # fallback used for controllers SDL does not recognize.
                virtual_joystick = LibSDL.joystick_attach_virtual(0, 2, 3, 1)
                raise SdlError.new(error_message) if virtual_joystick < 0
                smoke_controller = Controller.open_at(virtual_joystick)
                raise SdlError.new(error_message) unless smoke_controller
                controller = smoke_controller.not_nil!
                check(controller.set_virtual_button(0, 1_u8))
                LibSDL.joystick_update
                raise SdlError.new("SDL virtual gamepad button press was not readable") unless controller.button(0) == 1_u8
                check(controller.set_virtual_button(0, 0_u8))
                LibSDL.joystick_update
                raise SdlError.new("SDL virtual gamepad button release was not readable") unless controller.button(0) == 0_u8
              elsif frame == 12
                raise SdlError.new("SDL hot-plug did not open a controller through the product path") unless product_controller_opened
              elsif frame == 13 && virtual_joystick >= 0
                smoke_controller.try(&.close)
                smoke_controller = nil
                check(LibSDL.joystick_detach_virtual(virtual_joystick))
                virtual_joystick = -1
              end
              if frame == 11
                smoke_width = 144
                smoke_height = 224
                smoke_scale = 2
                resize_game_window(controls, window, smoke_width, smoke_height, smoke_scale)
              elsif frame == 15
                smoke_scale = 1
                resize_game_window(controls, window, smoke_width, smoke_height, smoke_scale)
              elsif frame == 18
                smoke_width = 224
                smoke_height = 144
                smoke_scale = 2
                resize_game_window(controls, window, smoke_width, smoke_height, smoke_scale)
              elsif frame == 25
                smoke_scale = 1
                resize_game_window(controls, window, smoke_width, smoke_height, smoke_scale)
              elsif frame == 37
                smoke_scale = 2
                resize_game_window(controls, window, smoke_width, smoke_height, smoke_scale)
              elsif frame == 44
                smoke_scale = 3
                resize_game_window(controls, window, smoke_width, smoke_height, smoke_scale)
              elsif frame == 51
                smoke_scale = 4
                resize_game_window(controls, window, smoke_width, smoke_height, smoke_scale)
              elsif frame == 58
                smoke_scale = 2
                resize_game_window(controls, window, smoke_width, smoke_height, smoke_scale)
              end
              controls.pump
              sync_game_window_size(window)
              verify_size = frame.in?(0..8) || frame.in?({16, 23, 35, 42, 49, 56, 63, 105})
              if verify_size
                expected_width = smoke_width * smoke_scale
                expected_height = smoke_height * smoke_scale
                gtk_width, gtk_height = Frontend::LinuxMenu.game_size
                unless gtk_width == expected_width && gtk_height == expected_height
                  menu_min, status_min = Frontend::LinuxMenu.chrome_min_widths
                  raise SdlError.new("GTK game area size mismatch: expected #{expected_width}x#{expected_height}, " \
                                     "got #{gtk_width}x#{gtk_height} (menu min=#{menu_min}, status min=#{status_min})")
                end
                output_width = 0
                output_height = 0
                check(LibSDL.get_renderer_output_size(renderer, pointerof(output_width), pointerof(output_height)))
                pixel_scale = Frontend::LinuxMenu.game_scale_factor
                unless output_width == expected_width * pixel_scale && output_height == expected_height * pixel_scale
                  raise SdlError.new("SDL renderer output size mismatch: expected #{expected_width * pixel_scale}x#{expected_height * pixel_scale}, got #{output_width}x#{output_height}")
                end
              end
              check(LibSDL.render_clear(renderer))
              render_game(renderer, texture, smoke_width, smoke_height, 0)
              LibSDL.render_present(renderer)
              while LibSDL.poll_event(pointerof(event)) != 0
                keyboard_seen = true if event.type == EVENT_KEYDOWN
                if event.type == EVENT_JOYSTICK_ADDED
                  joystick_added = true
                  device_index = pointerof(event).as(LibSDL::JoystickDeviceEvent*).value.which
                  opened = Controller.open_at(device_index)
                  if opened
                    product_controller_opened = true
                    opened.close
                  end
                end
                joystick_removed = true if event.type == EVENT_JOYSTICK_REMOVED
              end
              LibSDL.delay(16_u32)
            end
            raise SdlError.new("SDL virtual gamepad add event was not received") unless joystick_added
            raise SdlError.new("SDL virtual gamepad remove event was not received") unless joystick_removed
            raise SdlError.new("SDL keyboard event was not received") if expect_keyboard && !keyboard_seen
          ensure
            smoke_controller.try(&.close)
            LibSDL.destroy_texture(texture) unless texture.null?
            LibSDL.destroy_renderer(renderer) unless renderer.null?
            LibSDL.destroy_window(window) unless window.null?
            LibSDL.quit
            controls.close
          end
        {% elsif flag?(:windows) %}
          controls = Frontend::NativeControls.start("Swanium Crystal SDL2 smoke test")
          if initialize_sdl(INIT_VIDEO) != 0
            controls.close
            raise SdlError.new(error_message)
          end
          window = Pointer(Void).null
          renderer = Pointer(Void).null
          begin
            window = create_game_window(controls, "Swanium Crystal SDL2 smoke test",
              WINDOWPOS_CENTERED, WINDOWPOS_CENTERED, 224, 144, controls.initial_scale, WINDOW_SHOWN)
            renderer = LibSDL.create_renderer(window, -1, RENDERER_ACCELERATED)
            renderer = LibSDL.create_renderer(window, -1, 0_u32) if renderer.null?
            raise SdlError.new(error_message) if renderer.null?
            controls.attach_status(window)
            raise SdlError.new("Windows status bar was not attached") unless controls.reserved_status_height(window) > 0
            raise SdlError.new("Windows volume slider extends outside the status bar") unless Frontend::WindowsMenu.smoke_status_layout_valid
            controls.update_status("SDL2 smoke test", 60.0, false)
            controls.update_menu_state(false, controls.initial_scale, false, 0)
            Frontend::WindowsMenu.smoke_open_settings
            raise SdlError.new("Windows settings must have Keyboard and Controller tabs") unless Frontend::WindowsMenu.smoke_settings_tab_count == 2
            raise SdlError.new("Windows settings tab labels are incorrect") unless Frontend::WindowsMenu.smoke_settings_tabs_named
            raise SdlError.new("Windows Controller settings tab could not be selected") unless Frontend::WindowsMenu.smoke_select_settings_tab(1)
            original_x1 = Frontend::InputBindings.default.scancode(:x1)
            Frontend::WindowsMenu.smoke_begin_keyboard_capture(0)
            controls.pump
            begin_taken_action = Frontend::WindowsMenu.smoke_last_taken_action
            native_capture = Frontend::WindowsMenu.smoke_keyboard_capture
            Frontend::WindowsMenu.smoke_send_key('W'.ord)
            pending_action = Frontend::WindowsMenu.smoke_pending_action
            controls.pump
            unless Frontend::InputBindings.default.scancode(:x1) == SC_W
              actual_binding = Frontend::InputBindings.default.scancode(:x1)
              raise SdlError.new("Windows settings did not capture a keyboard binding " \
                                 "(begin action=#{begin_taken_action}, native capture=#{native_capture}, " \
                                 "pending action=#{pending_action}, binding=#{actual_binding})")
            end
            Frontend::InputBindings.default.set(:x1, original_x1)
            Frontend::WindowsMenu.smoke_close_settings
            controls.pump
            raise SdlError.new("Windows settings did not return keyboard focus to the game") unless Frontend::WindowsMenu.smoke_game_has_focus
            Frontend::WindowsMenu.smoke_focus_volume
            controls.volume
            raise SdlError.new("Windows volume control did not return keyboard focus to the game") unless Frontend::WindowsMenu.smoke_game_has_focus
            Frontend::WindowsMenu.smoke_post_game_key('W'.ord)
            event = uninitialized LibSDL::Event
            keyboard_seen = false
            20.times do |frame|
              while LibSDL.poll_event(pointerof(event)) != 0
                keyboard_seen = true if event.type == EVENT_KEYDOWN
              end
              controls.pump
              if frame == 0
                resize_game_window(controls, window, 224, 144, 1)
              elsif frame == 1
                raise SdlError.new("Windows status layout broke at 1x scale") unless Frontend::WindowsMenu.smoke_status_layout_valid
              elsif frame == 2
                resize_game_window(controls, window, 224, 144, 4)
              elsif frame == 3
                raise SdlError.new("Windows status layout broke at 4x scale") unless Frontend::WindowsMenu.smoke_status_layout_valid
              end
              LibSDL.delay(16_u32)
            end
            raise SdlError.new("SDL did not receive keyboard input after a Windows control released focus") unless keyboard_seen
          ensure
            LibSDL.destroy_renderer(renderer) unless renderer.null?
            controls.detach_status
            LibSDL.destroy_window(window) unless window.null?
            LibSDL.quit
            controls.close
          end
        {% else %}
          if initialize_sdl(INIT_VIDEO) != 0
            raise SdlError.new(error_message)
          end

          begin
            window = LibSDL.create_window(
              "Swanium Crystal SDL2 smoke test",
              WINDOWPOS_CENTERED,
              WINDOWPOS_CENTERED,
              320,
              240,
              GAME_WINDOW_FLAGS
            )
            raise SdlError.new(error_message) if window.null?

            begin
              LibSDL.delay(250_u32)
            ensure
              LibSDL.destroy_window(window)
            end
          ensure
            LibSDL.quit
          end
        {% end %}
      end

      # The initial state matches the main Swanium frontend: a normal emulator
      # window remains open with no ROM loaded. Open ROM… returns a selected
      # path to the application layer, which then starts the game.
      def self.launcher(session : WindowSession? = nil) : String?
        owned_session = session.nil?
        active_session = session || open_window_session
        controls = active_session.controls
        window = active_session.window
        renderer = active_session.renderer
        opened_rom_path = nil.as(String?)
        scale = active_session.scale
        fullscreen = active_session.fullscreen
        renderer_mode = controls.initial_renderer
        begin
          resize_game_window(controls, window, Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT, scale)
          controls.update_status("No ROM loaded", 0.0, false)

          event = uninitialized LibSDL::Event
          running = true
          while running && !controls.quit_requested
            while LibSDL.poll_event(pointerof(event)) != 0
              running = false if event.type == EVENT_QUIT
            end
            controls.pump
            # ROM-dependent actions are invalid in the launcher. Consume them
            # so a menu click cannot affect the next cartridge that is opened.
            controls.take_pause_request?
            controls.take_reset_request?
            controls.take_save_state_request
            controls.take_load_state_request
            if path = controls.take_open_rom_path
              opened_rom_path = path
              running = false
            end
            if requested_scale = controls.take_scale_request
              scale = requested_scale
              active_session.scale = scale
              resize_game_window(controls, window, Core::Ppu::SCREEN_WIDTH, Core::Ppu::SCREEN_HEIGHT, scale)
              controls.save_scale(scale)
            end
            if controls.take_fullscreen_request?
              fullscreen = !fullscreen
              active_session.fullscreen = fullscreen
              {% if flag?(:linux) %}
                Frontend::LinuxMenu.fullscreen = fullscreen
              {% else %}
                check(LibSDL.set_window_fullscreen(window, fullscreen ? WINDOW_FULLSCREEN_DESKTOP : 0_u32))
              {% end %}
            end
            if requested_renderer = controls.take_renderer_request
              renderer_mode = requested_renderer
              controls.save_renderer(renderer_mode)
            end
            controls.update_menu_state(false, scale, fullscreen, renderer_mode)
            sync_game_window_size(window)
            check(LibSDL.render_clear(renderer))
            LibSDL.render_present(renderer)
            LibSDL.delay(16_u32)
          end
          opened_rom_path
        ensure
          close_window_session(active_session) if owned_session
        end
      end

      private def self.error_message : String
        error = LibSDL.get_error
        error.null? ? "SDL2 initialization failed" : String.new(error)
      end

      private def self.initialize_sdl(flags : UInt32) : Int32
        # Native settings windows take focus away from SDL's game window while
        # controller bindings are being captured. Keep controller state polling
        # active so a button pressed in Settings is still visible to SDL.
        LibSDL.set_hint("SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS", "1")
        LibSDL.init(flags)
      end

      private def self.restored_window_position : Tuple(Int32, Int32)
        StateStore.default.window_position || {WINDOWPOS_CENTERED, WINDOWPOS_CENTERED}
      end

      private def self.save_window_position(window : Void*) : Nil
        x = 0
        y = 0
        {% if flag?(:linux) %}
          x, y = Frontend::LinuxMenu.window_position
        {% else %}
          LibSDL.get_window_position(window, pointerof(x), pointerof(y))
        {% end %}
        StateStore.default.save_window_position(x, y)
      end

      private def self.check(result : Int32) : Nil
        raise SdlError.new(error_message) if result != 0
      end

      private def self.wonder_swan_frame_ticks(frequency : UInt64) : UInt64
        frequency * Core::Machine::CYCLES_PER_FRAME // Core::Apu::MASTER_CLOCK.to_u64
      end

      private def self.wait_for_next_frame(previous_frame : UInt64, frame_ticks : UInt64, frequency : UInt64) : UInt64
        target = previous_frame + frame_ticks
        now = LibSDL.get_performance_counter
        return now if target <= now

        milliseconds = ((target - now) * 1000_u64 // frequency).to_u32
        # SDL_Delay can round a 13 ms sleep to the host's 60 Hz scheduling
        # quantum. Leave two milliseconds for a precise final wait instead.
        LibSDL.delay(milliseconds - 2) if milliseconds > 2
        while LibSDL.get_performance_counter < target
        end
        target
      end

      private def self.render_game(renderer : Void*, texture : Void*, game_width : Int32, game_height : Int32, reserved_status_height : Int32) : Nil
        output_width = 0
        output_height = 0
        check(LibSDL.get_renderer_output_size(renderer, pointerof(output_width), pointerof(output_height)))
        available_height = {output_height - reserved_status_height, 1}.max
        scale = {output_width.to_f64 / game_width, available_height.to_f64 / game_height}.min
        width = (game_width * scale).round.to_i
        height = (game_height * scale).round.to_i
        destination = LibSDL::Rect.new(
          x: (output_width - width) // 2,
          y: (available_height - height) // 2,
          w: width,
          h: height
        )
        check(LibSDL.render_copy(renderer, texture, Pointer(Void).null, pointerof(destination).as(Void*)))
      end

      private def self.input_state(controller : Controller?) : Tuple(UInt16, Bool)
        scancode_count = 0
        state = LibSDL.get_keyboard_state(pointerof(scancode_count))
        keys = 0_u16
        # Match Swanium's established horizontal default bindings exactly.
        bindings = Frontend::InputBindings.default
        keys |= Core::WonderSwanKey::X1 if keyboard_down?(state, scancode_count, bindings.scancode(:x1))
        keys |= Core::WonderSwanKey::X2 if keyboard_down?(state, scancode_count, bindings.scancode(:x2))
        keys |= Core::WonderSwanKey::X3 if keyboard_down?(state, scancode_count, bindings.scancode(:x3))
        keys |= Core::WonderSwanKey::X4 if keyboard_down?(state, scancode_count, bindings.scancode(:x4))
        keys |= Core::WonderSwanKey::Y1 if keyboard_down?(state, scancode_count, bindings.scancode(:y1))
        keys |= Core::WonderSwanKey::Y2 if keyboard_down?(state, scancode_count, bindings.scancode(:y2))
        keys |= Core::WonderSwanKey::Y3 if keyboard_down?(state, scancode_count, bindings.scancode(:y3))
        keys |= Core::WonderSwanKey::Y4 if keyboard_down?(state, scancode_count, bindings.scancode(:y4))
        keys |= Core::WonderSwanKey::A if keyboard_down?(state, scancode_count, bindings.scancode(:a))
        keys |= Core::WonderSwanKey::B if keyboard_down?(state, scancode_count, bindings.scancode(:b))
        keys |= Core::WonderSwanKey::Start if keyboard_down?(state, scancode_count, bindings.scancode(:start))
        if controller
          keys |= Core::WonderSwanKey::A if controller.button(bindings.controller_button(:a)) != 0
          keys |= Core::WonderSwanKey::B if controller.button(bindings.controller_button(:b)) != 0
          keys |= Core::WonderSwanKey::Start if controller.button(bindings.controller_button(:start)) != 0
          keys = apply_dpad(keys, controller, bindings.controller_destination("dpad", 1))
          keys = apply_stick_destination(keys, controller.axis(PAD_LEFT_X),
            controller.axis(PAD_LEFT_Y), bindings.controller_destination("left_stick", 1))
          keys = apply_stick_destination(keys, controller.axis(PAD_RIGHT_X),
            controller.axis(PAD_RIGHT_Y), bindings.controller_destination("right_stick", 2))
        end
        {keys, keyboard_down?(state, scancode_count, SC_ESCAPE)}
      end

      private def self.keyboard_down?(state : UInt8*, count : Int32, scancode : Int32) : Bool
        return false unless scancode.in?(0...count)
        return true if state[scancode] != 0
        {% if flag?(:linux) %}
          Frontend::LinuxMenu.key_down?(scancode)
        {% else %}
          false
        {% end %}
      end

      private def self.apply_dpad(keys : UInt16, controller : Controller, destination : Int32) : UInt16
        case destination
        when 1
          keys = apply_dpad_destination(keys, controller, HAT_UP, HAT_RIGHT, HAT_DOWN, HAT_LEFT,
            Core::WonderSwanKey::X1, Core::WonderSwanKey::X2, Core::WonderSwanKey::X3, Core::WonderSwanKey::X4)
        when 2
          keys = apply_dpad_destination(keys, controller, HAT_UP, HAT_RIGHT, HAT_DOWN, HAT_LEFT,
            Core::WonderSwanKey::Y1, Core::WonderSwanKey::Y2, Core::WonderSwanKey::Y3, Core::WonderSwanKey::Y4)
        end
        keys
      end

      private def self.apply_dpad_destination(keys : UInt16, controller : Controller,
                                              hat_up : UInt8, hat_right : UInt8, hat_down : UInt8, hat_left : UInt8,
                                              up : UInt16, right : UInt16, down : UInt16, left : UInt16) : UInt16
        if controller.generic?
          hat = controller.hat
          keys |= up if (hat & hat_up) != 0
          keys |= right if (hat & hat_right) != 0
          keys |= down if (hat & hat_down) != 0
          keys |= left if (hat & hat_left) != 0
        else
          keys |= up if controller.button(PAD_DPAD_UP) != 0
          keys |= right if controller.button(PAD_DPAD_RIGHT) != 0
          keys |= down if controller.button(PAD_DPAD_DOWN) != 0
          keys |= left if controller.button(PAD_DPAD_LEFT) != 0
        end
        keys
      end

      private def self.apply_stick_destination(keys : UInt16, horizontal : Int16, vertical : Int16, destination : Int32) : UInt16
        case destination
        when 1 then apply_stick(keys, horizontal, vertical, Core::WonderSwanKey::X1, Core::WonderSwanKey::X2, Core::WonderSwanKey::X3, Core::WonderSwanKey::X4)
        when 2 then apply_stick(keys, horizontal, vertical, Core::WonderSwanKey::Y1, Core::WonderSwanKey::Y2, Core::WonderSwanKey::Y3, Core::WonderSwanKey::Y4)
        else        keys
        end
      end

      private def self.apply_stick(keys : UInt16, horizontal : Int16, vertical : Int16,
                                   up : UInt16, right : UInt16, down : UInt16, left : UInt16) : UInt16
        result = keys
        result |= left if horizontal < -PAD_DEAD_ZONE
        result |= right if horizontal > PAD_DEAD_ZONE
        result |= up if vertical < -PAD_DEAD_ZONE
        result |= down if vertical > PAD_DEAD_ZONE
        result
      end

      private def self.capture_controller_binding(controls : Frontend::NativeControls, controller : Controller?) : Controller?
        return controller unless controls.controller_capture?

        # Refresh explicitly while a native settings window owns focus. Then
        # try the active controller first and every other attached device so a
        # stale virtual/first controller cannot prevent rebinding a real pad.
        LibSDL.joystick_update
        if controller
          21.times do |button|
            return controller if controller.button(button) != 0 && controls.capture_controller_button(button)
          end
        end

        index = 0
        while index < LibSDL.num_joysticks
          candidate = Controller.open_at(index)
          if candidate
            21.times do |button|
              if candidate.button(button) != 0 && controls.capture_controller_button(button)
                controller.try(&.close)
                return candidate
              end
            end
            candidate.close
          end
          index += 1
        end
        controller
      end

      private def self.rotate_input_right(keys : UInt16) : UInt16
        rotated = keys & ~(0x00FF_u16)
        rotated |= Core::WonderSwanKey::X2 if (keys & Core::WonderSwanKey::X1) != 0_u16
        rotated |= Core::WonderSwanKey::X3 if (keys & Core::WonderSwanKey::X2) != 0_u16
        rotated |= Core::WonderSwanKey::X4 if (keys & Core::WonderSwanKey::X3) != 0_u16
        rotated |= Core::WonderSwanKey::X1 if (keys & Core::WonderSwanKey::X4) != 0_u16
        rotated |= Core::WonderSwanKey::Y2 if (keys & Core::WonderSwanKey::Y1) != 0_u16
        rotated |= Core::WonderSwanKey::Y3 if (keys & Core::WonderSwanKey::Y2) != 0_u16
        rotated |= Core::WonderSwanKey::Y4 if (keys & Core::WonderSwanKey::Y3) != 0_u16
        rotated |= Core::WonderSwanKey::Y1 if (keys & Core::WonderSwanKey::Y4) != 0_u16
        rotated
      end

      # Source is 224x144 landscape RGBA. The cartridge footer's vertical flag
      # requests the same left rotation used by the original Swanium frontend.
      private def self.rotate_left(source : Bytes, destination : Bytes) : Nil
        source_y = 0
        while source_y < Core::Ppu::SCREEN_HEIGHT
          source_x = 0
          while source_x < Core::Ppu::SCREEN_WIDTH
            source_offset = (source_y * Core::Ppu::SCREEN_WIDTH + source_x) * 4
            destination_offset = ((Core::Ppu::SCREEN_WIDTH - 1 - source_x) * Core::Ppu::SCREEN_HEIGHT + source_y) * 4
            destination[destination_offset] = source[source_offset]
            destination[destination_offset + 1] = source[source_offset + 1]
            destination[destination_offset + 2] = source[source_offset + 2]
            destination[destination_offset + 3] = source[source_offset + 3]
            source_x += 1
          end
          source_y += 1
        end
      end

      private def self.configure_audio_test(bus : Core::WonderSwanBus) : Nil
        bus.write_io(0x8F_u8, 8_u8)
        16.times { |index| bus.write_u8((0x200 + index).to_u32, index < 8 ? 0x00_u8 : 0xFF_u8) }
        pitch = 1830_u16
        bus.write_io(0x80_u8, (pitch & 0xFF_u16).to_u8)
        bus.write_io(0x81_u8, (pitch >> 8).to_u8)
        bus.write_io(0x88_u8, 0x22_u8)
        bus.write_io(0x90_u8, 0x01_u8)
        bus.write_io(0x91_u8, 0x80_u8)
      end

      private def self.queue_audio(device : UInt32, samples : Array(Int16), resampler : AudioResampler? = nil, volume : Int32 = 100) : Nil
        return if samples.empty?
        output = resampler ? resampler.process(samples) : samples
        return if output.empty?
        output = output.map { |sample| (sample.to_i32 * volume.clamp(0, 100) // 100).to_i16 } unless volume == 100
        bytes = (output.size * sizeof(Int16)).to_u32
        maximum = resampler ? audio_max_queue_bytes(resampler.output_rate) : AUDIO_MAX_QUEUE_BYTES
        # Do not clear a live queue: it is audible as a dropout. A temporary
        # producer lead is bounded by dropping only the newest unplayed block.
        return if LibSDL.get_queued_audio_size(device) > maximum
        check(LibSDL.queue_audio(device, output.to_unsafe.as(Void*), bytes))
      end

      private def self.audio_target_bytes(sample_rate : Int32) : UInt32
        (sample_rate.to_u32 * 4_u32 // 20_u32) # 50 ms of stereo S16
      end

      private def self.audio_max_queue_bytes(sample_rate : Int32) : UInt32
        sample_rate.to_u32 * 4_u32 // 6_u32 # about 167 ms of stereo S16
      end

      private def self.save_state_with_feedback(controls : Frontend::NativeControls, machine : Core::Machine,
                                                bus : Core::WonderSwanBus, game_id : String, slot : Int32 = 0) : Bool
        StateStore.default.save(machine, bus, game_id, slot)
        controls.update_state_slots(game_id)
        true
      rescue ex : Core::SaveStateError | File::Error
        controls.show_error(ex.message || "Unknown save-state error")
        false
      end

      private def self.load_state_with_feedback(controls : Frontend::NativeControls, machine : Core::Machine,
                                                bus : Core::WonderSwanBus, game_id : String, slot : Int32,
                                                audio_device : UInt32) : Bool
        StateStore.default.load(machine, bus, game_id, slot)
        LibSDL.clear_queued_audio(audio_device)
        true
      rescue ex : Core::SaveStateError | File::Error
        controls.show_error(ex.message || "Unknown save-state error")
        false
      end

      private def self.flush_cartridge_save(controls : Frontend::NativeControls, bus : Core::WonderSwanBus,
                                            game_id : String) : Bool
        StateStore.default.save_cartridge_save(bus, game_id)
        true
      rescue ex : File::Error
        controls.show_error(ex.message || "Unable to save cartridge data")
        false
      end

      private def self.handle_debug_key(scancode : Int32, repeat : UInt8, controls : Frontend::NativeControls,
                                        debugger : Frontend::Debugger,
                                        machine : Core::Machine, bus : Core::WonderSwanBus, audio_device : UInt32,
                                        game_id : String = "demo") : Nil
        return unless repeat == 0_u8
        case scancode
        when SC_F1
          debugger.toggle_visible
        when SC_SPACE
          debugger.toggle_pause
          LibSDL.pause_audio_device(audio_device, debugger.paused ? 1 : 0)
        when SC_N
          debugger.request_step
        when SC_1, SC_2, SC_3
          debugger.toggle_layer(bus, scancode - SC_1)
        when SC_PAGEUP
          debugger.move_memory(-8)
        when SC_PAGEDOWN
          debugger.move_memory(8)
        when SC_F5
          save_state_with_feedback(controls, machine, bus, game_id)
        when SC_F9
          load_state_with_feedback(controls, machine, bus, game_id, 0, audio_device)
        end
      end
    end
  end
end
