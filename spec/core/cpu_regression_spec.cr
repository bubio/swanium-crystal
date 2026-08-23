require "../spec_helper"

private def regression_cpu(code : Bytes) : Tuple(Swanium::Core::Cpu, Swanium::Core::FlatMemory)
  memory = Swanium::Core::FlatMemory.new
  memory.load(0_u32, code)
  cpu = Swanium::Core::Cpu.new
  cpu.reset(0_u16, 0_u16)
  cpu.registers.ss = 0_u16
  cpu.registers.sp = 0x4000_u16
  {cpu, memory}
end

describe "V30 CPU regressions" do
  it "truncates signed byte division toward zero" do
    cpu, memory = regression_cpu(Bytes[0xF6, 0xF9]) # IDIV CL
    cpu.registers.ax = 0xFFF9_u16                   # -7
    cpu.registers.cx = 3_u16

    cpu.step(memory)

    cpu.registers.reg8(0_u8).should eq(0xFE_u8) # -2
    cpu.registers.reg8(4_u8).should eq(0xFF_u8) # -1
  end

  it "truncates signed word division toward zero" do
    cpu, memory = regression_cpu(Bytes[0xF7, 0xF9]) # IDIV CX
    cpu.registers.dx = 0xFFFF_u16
    cpu.registers.ax = 0xFFF9_u16 # -7
    cpu.registers.cx = 3_u16

    cpu.step(memory)

    cpu.registers.ax.should eq(0xFFFE_u16) # -2
    cpu.registers.dx.should eq(0xFFFF_u16) # -1
  end

  it "executes the V30 FE near-call extension" do
    cpu, memory = regression_cpu(Bytes[0xFE, 0xD0]) # CALL AX
    cpu.registers.ax = 0x1234_u16

    cpu.step(memory)

    cpu.registers.ip.should eq(0x1234_u16)
    cpu.registers.sp.should eq(0x3FFE_u16)
    memory.read_u16(0x3FFE_u32).should eq(2_u16)
  end

  it "honours a segment override on XLAT" do
    cpu, memory = regression_cpu(Bytes[0x26, 0xD7]) # ES: XLAT
    cpu.registers.ds = 0x0010_u16
    cpu.registers.es = 0x0020_u16
    cpu.registers.bx = 4_u16
    cpu.registers.ax = 1_u16
    memory.write_u8(0x0105_u32, 0xAA_u8)
    memory.write_u8(0x0205_u32, 0xBB_u8)

    cpu.step(memory)

    cpu.registers.reg8(0_u8).should eq(0xBB_u8)
  end

  it "updates overflow for one-bit rotates" do
    cpu, memory = regression_cpu(Bytes[0xD0, 0xC0, 0xD1, 0xC8]) # ROL AL,1 ; ROR AX,1
    cpu.registers.ax = 0x0040_u16

    cpu.step(memory)
    cpu.registers.reg8(0_u8).should eq(0x80_u8)
    cpu.flags.overflow.should be_true

    cpu.registers.ax = 0x0001_u16
    cpu.step(memory)
    cpu.registers.ax.should eq(0x8000_u16)
    cpu.flags.overflow.should be_true
  end

  it "exposes each REP iteration as a scheduler boundary" do
    cpu, memory = regression_cpu(Bytes[0xF3, 0xA4])
    cpu.registers.si = 0x0100_u16
    cpu.registers.di = 0x0200_u16
    cpu.registers.cx = 2_u16
    memory.write_u8(0x0100_u32, 0x11_u8)
    memory.write_u8(0x0101_u32, 0x22_u8)

    cpu.step(memory)
    cpu.registers.ip.should eq(0_u16)
    cpu.registers.cx.should eq(1_u16)
    memory.read_u8(0x0200_u32).should eq(0x11_u8)
    memory.read_u8(0x0201_u32).should eq(0_u8)

    cpu.step(memory)
    cpu.registers.ip.should eq(2_u16)
    cpu.registers.cx.should eq(0_u16)
    memory.read_u8(0x0201_u32).should eq(0x22_u8)
  end
end
