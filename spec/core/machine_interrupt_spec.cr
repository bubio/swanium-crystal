require "../spec_helper"

describe Swanium::Core::Machine do
  it "resets all volatile devices while preserving RAM and cartridge saves" do
    bus = Swanium::Core::WonderSwanBus.new(save_ram_size: 8, model: Swanium::Core::WonderSwanModel::Crystal)
    machine = Swanium::Core::Machine.new
    bus.write_u8(0_u32, 0x90_u8)
    bus.write_u8(0x10000_u32, 0x5A_u8)
    bus.write_io(0x00_u8, 0x3F_u8)
    bus.set_keys(Swanium::Core::WonderSwanKey::A)
    machine.cpu.reset(0_u16, 0_u16)
    machine.run_wonder_swan_frame(bus)

    machine.reset(bus)

    machine.cpu.registers.cs.should eq(0xFFFF_u16)
    machine.cpu.registers.ip.should eq(0_u16)
    machine.cycles.should eq(0_u64)
    machine.scanline.should eq(0_u16)
    bus.read_u8(0_u32).should eq(0x90_u8)
    bus.read_u8(0x10000_u32).should eq(0x5A_u8)
    bus.read_io(0x00_u8).should eq(0_u8)
    bus.keys.should eq(0_u16)
    machine.ppu.pixel_rgb444(0, 0).should eq(0_u16)
  end

  it "uses the WonderSwan interrupt base and bus priority" do
    bus = Swanium::Core::WonderSwanBus.new
    512.times { |address| bus.write_u8(address.to_u32, 0x90_u8) }
    bus.write_io(0xB0_u8, 0x40_u8)
    bus.write_io(0xB2_u8, 0x80_u8)
    bus.request_interrupt(Swanium::Core::WonderSwanInterrupt::HBlankTimer)
    bus.write_u16(0x11C_u32, 0x2222_u16)
    bus.write_u16(0x11E_u32, 0x1111_u16)
    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)
    machine.cpu.registers.ss = 0_u16
    machine.cpu.registers.sp = 0x3FFE_u16
    machine.cpu.flags.interrupt = true

    machine.step(bus)
    machine.cpu.registers.ip.should eq(0x2222_u16)
    machine.cpu.registers.cs.should eq(0x1111_u16)
  end

  it "advances HBlank from deterministic 256-cycle scanlines" do
    bus = Swanium::Core::WonderSwanBus.new
    512.times { |address| bus.write_u8(address.to_u32, 0x90_u8) }
    bus.write_io(0xB0_u8, 0x40_u8)
    bus.write_io(0xB2_u8, 0x80_u8)
    bus.write_io(0xA4_u8, 1_u8)
    bus.write_io(0xA2_u8, 0x01_u8)
    bus.write_u16(0x11C_u32, 0x1234_u16)
    bus.write_u16(0x11E_u32, 0_u16)
    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)
    machine.cpu.registers.ss = 0_u16
    machine.cpu.registers.sp = 0x3FFE_u16
    machine.cpu.flags.interrupt = true

    256.times { machine.step(bus) }
    machine.scanline.should eq(1_u16)
    bus.pending_interrupt_vector?.should eq(0x47_u8)
    # The interrupt is accepted at the following instruction boundary; the
    # scanline timer itself is already covered above by its pending vector.
    machine.step(bus)
    machine.cpu.registers.ip.should eq(0x1236_u16)
  end

  it "runs a WonderSwan frame from deterministic emulated cycles" do
    bus = Swanium::Core::WonderSwanBus.new
    0x10000.times { |address| bus.write_u8(address.to_u32, 0x90_u8) }
    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)

    machine.run_wonder_swan_frame(bus, Swanium::Core::WonderSwanKey::A)

    machine.scanline.should eq(0_u16)
    machine.cycles.should eq(Swanium::Core::Machine::CYCLES_PER_FRAME)
    bus.keys.should eq(Swanium::Core::WonderSwanKey::A)
    bus.read_io(0x02_u8).should eq(158_u8)
    machine.ppu.current_line.should eq(143_u8)
    machine.framebuffer_rgba.size.should eq(Swanium::Core::Ppu::PIXEL_COUNT * 4)
  end

  it "anchors successive frame deadlines to the master clock after an instruction overrun" do
    # TEST AL, 0 sets ZF once; JZ -2 then loops in five-cycle instructions.
    # A frame contains 40,704 cycles, which does not divide by five.
    bus = Swanium::Core::WonderSwanBus.new
    bus.write_u8(0_u32, 0xA8_u8)
    bus.write_u8(1_u32, 0_u8)
    bus.write_u8(2_u32, 0x74_u8)
    bus.write_u8(3_u32, 0xFE_u8)
    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)

    machine.run_wonder_swan_frame(bus)
    machine.cycles.should eq(40_706_u64)
    machine.run_wonder_swan_frame(bus)
    machine.cycles.should eq(81_411_u64)
    machine.run_wonder_swan_frame(bus)
    machine.cycles.should eq(122_116_u64)
  end

  it "delays a pending maskable interrupt for one instruction after STI" do
    bus = Swanium::Core::WonderSwanBus.new
    bus.write_u8(0_u32, 0xFB_u8)
    bus.write_u8(1_u32, 0x90_u8)
    bus.write_io(0xB0_u8, 0x40_u8)
    bus.write_io(0xB2_u8, 0x80_u8)
    bus.request_interrupt(Swanium::Core::WonderSwanInterrupt::HBlankTimer)
    bus.write_u16(0x11C_u32, 0x7777_u16)
    bus.write_u16(0x11E_u32, 0_u16)
    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)
    machine.cpu.registers.ss = 0_u16
    machine.cpu.registers.sp = 0x3FFE_u16

    machine.step(bus)
    machine.cpu.registers.ip.should eq(1_u16)
    machine.step(bus)
    machine.cpu.registers.ip.should eq(0x7777_u16)
    machine.cpu.flags.interrupt.should be_false
  end

  it "delivers INT 1 after an instruction when the V30 trap flag is set" do
    bus = Swanium::Core::WonderSwanBus.new
    bus.write_u8(0_u32, 0x90_u8) # NOP
    bus.write_u16(4_u32, 0x3456_u16)
    bus.write_u16(6_u32, 0x789A_u16)
    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)
    machine.cpu.registers.ss = 0_u16
    machine.cpu.registers.sp = 0xFFFE_u16
    machine.cpu.flags.trap = true

    machine.step(bus).should eq(11_u32)

    machine.cpu.registers.ip.should eq(0x3456_u16)
    machine.cpu.registers.cs.should eq(0x789A_u16)
    machine.cpu.flags.trap.should be_false
    machine.cpu.flags.interrupt.should be_false
  end

  it "wakes HLT on a pending VBlank even while maskable interrupts are disabled" do
    bus = Swanium::Core::WonderSwanBus.new
    bus.write_u8(0_u32, 0xF4_u8)
    bus.write_io(0xB2_u8, 0x40_u8)
    bus.on_vblank
    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)

    machine.step(bus)

    machine.cpu.halted.should be_false
    bus.interrupt_pending?(Swanium::Core::WonderSwanInterrupt::VBlank).should be_true
  end

  it "runs a headless program through an HBlank interrupt and back to HLT" do
    # STI ; HLT ; HLT
    # Handler at 0000:0100: MOV byte [0200],5A ; ACK HBlank ; IRET
    bus = Swanium::Core::WonderSwanBus.new
    bus.write_u8(0_u32, 0xFB_u8)
    bus.write_u8(1_u32, 0xF4_u8)
    bus.write_u8(2_u32, 0xF4_u8)
    bus.write_u8(0x100_u32, 0xC6_u8)
    bus.write_u8(0x101_u32, 0x06_u8)
    bus.write_u8(0x102_u32, 0x00_u8)
    bus.write_u8(0x103_u32, 0x02_u8)
    bus.write_u8(0x104_u32, 0x5A_u8)
    bus.write_u8(0x105_u32, 0xB0_u8)
    bus.write_u8(0x106_u32, 0x80_u8)
    bus.write_u8(0x107_u32, 0xE6_u8)
    bus.write_u8(0x108_u32, 0xB6_u8)
    bus.write_u8(0x109_u32, 0xCF_u8)
    bus.write_io(0xB0_u8, 0x40_u8)
    bus.write_io(0xB2_u8, 0x80_u8)
    bus.write_io(0xA4_u8, 1_u8)
    bus.write_io(0xA2_u8, 0x01_u8)
    bus.write_u16(0x11C_u32, 0x0100_u16)
    bus.write_u16(0x11E_u32, 0_u16)

    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)
    machine.cpu.registers.ss = 0_u16
    machine.cpu.registers.sp = 0x3FFE_u16

    machine.run_wonder_swan_frame(bus)

    bus.read_u8(0x0200_u32).should eq(0x5A_u8)
    machine.cpu.halted.should be_true
    machine.cpu.registers.cs.should eq(0_u16)
    machine.cpu.registers.ip.should eq(3_u16)
  end

  it "interrupts REP at an iteration boundary without restarting a completed REPE" do
    bus = Swanium::Core::WonderSwanBus.new
    bus.write_u8(0_u32, 0xF3_u8) # REPE CMPSB
    bus.write_u8(1_u32, 0xA6_u8)
    43.times do |index|
      bus.write_u8(0x1000_u32 + index.to_u32, index.to_u8)
      bus.write_u8(0x2000_u32 + index.to_u32, index.to_u8)
    end
    bus.write_u8(0x2000_u32 + 42_u32, 0xFF_u8)
    bus.write_io(0xB0_u8, 0x40_u8)
    bus.write_io(0xB2_u8, 0x80_u8)
    bus.write_io(0xA4_u8, 1_u8)
    bus.write_io(0xA2_u8, 0x01_u8)
    bus.write_u16(0x11C_u32, 0x0300_u16)
    bus.write_u16(0x11E_u32, 0_u16)
    machine = Swanium::Core::Machine.new
    machine.cpu.reset(0_u16, 0_u16)
    machine.cpu.registers.ds = 0_u16
    machine.cpu.registers.es = 0_u16
    machine.cpu.registers.si = 0x1000_u16
    machine.cpu.registers.di = 0x2000_u16
    machine.cpu.registers.cx = 100_u16
    machine.cpu.registers.ss = 0_u16
    machine.cpu.registers.sp = 0x4000_u16
    machine.cpu.flags.interrupt = true

    43.times { machine.step(bus) }

    machine.cpu.registers.ip.should eq(0x0300_u16)
    machine.cpu.registers.cx.should eq(57_u16)
    machine.cpu.registers.si.should eq(0x102B_u16)
    bus.read_u16(0x3FFA_u32).should eq(2_u16)
  end
end
