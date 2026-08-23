module Swanium::Core::Sha256
  extend self

  K = StaticArray[
    0x428a2f98_u32, 0x71374491_u32, 0xb5c0fbcf_u32, 0xe9b5dba5_u32,
    0x3956c25b_u32, 0x59f111f1_u32, 0x923f82a4_u32, 0xab1c5ed5_u32,
    0xd807aa98_u32, 0x12835b01_u32, 0x243185be_u32, 0x550c7dc3_u32,
    0x72be5d74_u32, 0x80deb1fe_u32, 0x9bdc06a7_u32, 0xc19bf174_u32,
    0xe49b69c1_u32, 0xefbe4786_u32, 0x0fc19dc6_u32, 0x240ca1cc_u32,
    0x2de92c6f_u32, 0x4a7484aa_u32, 0x5cb0a9dc_u32, 0x76f988da_u32,
    0x983e5152_u32, 0xa831c66d_u32, 0xb00327c8_u32, 0xbf597fc7_u32,
    0xc6e00bf3_u32, 0xd5a79147_u32, 0x06ca6351_u32, 0x14292967_u32,
    0x27b70a85_u32, 0x2e1b2138_u32, 0x4d2c6dfc_u32, 0x53380d13_u32,
    0x650a7354_u32, 0x766a0abb_u32, 0x81c2c92e_u32, 0x92722c85_u32,
    0xa2bfe8a1_u32, 0xa81a664b_u32, 0xc24b8b70_u32, 0xc76c51a3_u32,
    0xd192e819_u32, 0xd6990624_u32, 0xf40e3585_u32, 0x106aa070_u32,
    0x19a4c116_u32, 0x1e376c08_u32, 0x2748774c_u32, 0x34b0bcb5_u32,
    0x391c0cb3_u32, 0x4ed8aa4a_u32, 0x5b9cca4f_u32, 0x682e6ff3_u32,
    0x748f82ee_u32, 0x78a5636f_u32, 0x84c87814_u32, 0x8cc70208_u32,
    0x90befffa_u32, 0xa4506ceb_u32, 0xbef9a3f7_u32, 0xc67178f2_u32,
  ]

  def hexdigest(data : Bytes) : String
    hash = digest(data)
    String.build(hash.size * 2) do |io|
      hash.each { |byte| io << byte.to_s(16).rjust(2, '0') }
    end
  end

  def digest(data : Bytes) : Bytes
    padded_size = ((data.size + 9 + 63) // 64) * 64
    message = Bytes.new(padded_size, 0_u8)
    message[0, data.size].copy_from(data)
    message[data.size] = 0x80_u8
    bit_length = data.size.to_u64 &* 8_u64
    8.times do |index|
      message[padded_size - 1 - index] = ((bit_length >> (index * 8)) & 0xff_u64).to_u8
    end

    state = StaticArray[
      0x6a09e667_u32, 0xbb67ae85_u32, 0x3c6ef372_u32, 0xa54ff53a_u32,
      0x510e527f_u32, 0x9b05688c_u32, 0x1f83d9ab_u32, 0x5be0cd19_u32,
    ]
    words = StaticArray(UInt32, 64).new(0_u32)

    message.each_slice(64) do |chunk|
      16.times do |index|
        offset = index * 4
        words[index] = (chunk[offset].to_u32 << 24) |
                       (chunk[offset + 1].to_u32 << 16) |
                       (chunk[offset + 2].to_u32 << 8) |
                       chunk[offset + 3].to_u32
      end
      16.upto(63) do |index|
        s0 = rotate_right(words[index - 15], 7) ^ rotate_right(words[index - 15], 18) ^ (words[index - 15] >> 3)
        s1 = rotate_right(words[index - 2], 17) ^ rotate_right(words[index - 2], 19) ^ (words[index - 2] >> 10)
        words[index] = words[index - 16] &+ s0 &+ words[index - 7] &+ s1
      end

      a, b, c, d, e, f, g, h = state
      64.times do |index|
        sum1 = rotate_right(e, 6) ^ rotate_right(e, 11) ^ rotate_right(e, 25)
        choose = (e & f) ^ (~e & g)
        temp1 = h &+ sum1 &+ choose &+ K[index] &+ words[index]
        sum0 = rotate_right(a, 2) ^ rotate_right(a, 13) ^ rotate_right(a, 22)
        majority = (a & b) ^ (a & c) ^ (b & c)
        temp2 = sum0 &+ majority
        h, g, f, e, d, c, b, a = g, f, e, d &+ temp1, c, b, a, temp1 &+ temp2
      end

      state[0] &+= a
      state[1] &+= b
      state[2] &+= c
      state[3] &+= d
      state[4] &+= e
      state[5] &+= f
      state[6] &+= g
      state[7] &+= h
    end

    result = Bytes.new(32)
    state.each_with_index do |word, index|
      offset = index * 4
      result[offset] = ((word >> 24) & 0xff_u32).to_u8
      result[offset + 1] = ((word >> 16) & 0xff_u32).to_u8
      result[offset + 2] = ((word >> 8) & 0xff_u32).to_u8
      result[offset + 3] = (word & 0xff_u32).to_u8
    end
    result
  end

  private def rotate_right(value : UInt32, amount : Int32) : UInt32
    (value >> amount) | (value << (32 - amount))
  end
end
