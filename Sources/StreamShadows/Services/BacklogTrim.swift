import Accelerate

/// Removes a lasting backlog from one capture buffer without an audible gap.
///
/// Late packets or a fast capture clock leave extra audio in the buffer, so sound arrives after the
/// picture. That audio also hides the next late packet. The trim therefore waits until the lowest level
/// shows a part that is never used, then plays about 1% faster until it is gone. It skips whole blocks
/// only while the input is quiet. When a dropout follows a trim, the source needed that audio, so the
/// next trim waits much longer.
struct BacklogTrim {
    private static let block = AudioMixer.chunkFrames * AudioMixer.channels
    /// Audio left after each block that may stay: just under 40 ms. A trim starts at this level and stops below it.
    private static let trigger = 2 * block
    /// Frames removed from each 20 ms block, a pitch change of about a sixth of a semitone.
    private static let fasterFrames = 10
    private static let quietPeak: Float = 0.004
    private static let firstWait = 8 * 50, longestWait = 512 * 50  // In 20 ms blocks.

    private var wait = firstWait
    private var unusedBlocks = 0
    private var lowest = Int.max
    private var surplus = 0
    private var blocksSinceTrim: Int?

    /// Forget the level but keep what earlier dropouts taught.
    mutating func restart() {
        unusedBlocks = 0
        lowest = .max
        surplus = 0
    }

    mutating func pop(_ buffer: inout FloatRingBuffer, into output: inout [Float]) {
        if surplus > 0, buffer.count >= Self.trigger + Self.block {
            blocksSinceTrim = 0
            surplus -= Self.popFaster(&buffer, into: &output, limit: surplus)
            if surplus <= 0 { restart() }
            return
        }
        surplus = 0
        let short = buffer.count < output.count
        buffer.pop(into: &output)
        if short {
            if blocksSinceTrim != nil { wait = min(wait * 8, Self.longestWait) }
            blocksSinceTrim = nil
        } else if let blocks = blocksSinceTrim {
            // A trim that caused no dropout for this long was safe.
            blocksSinceTrim = blocks < Self.longestWait ? blocks + 1 : nil
            if blocksSinceTrim == nil { wait = Self.firstWait }
        }
        guard buffer.count >= Self.trigger else { return restart() }
        lowest = min(lowest, buffer.count)
        unusedBlocks += 1
        if unusedBlocks >= wait { surplus = lowest - Self.trigger + 2 * Self.fasterFrames }
    }

    /// Fills one block from slightly more than one block of input. Returns the extra samples used.
    private static func popFaster(_ buffer: inout FloatRingBuffer, into output: inout [Float], limit: Int) -> Int {
        let input = buffer.peek(count: 2 * block)
        var peak: Float = 0
        vDSP_maxmgv(input, 1, &peak, vDSP_Length(input.count))
        if limit >= block, peak < quietPeak {
            for i in 0..<block {
                let weight = Float(i / 2) / Float(AudioMixer.chunkFrames)
                output[i] = input[i] * (1 - weight) + input[block + i] * weight
            }
            buffer.discardOldest(2 * block)
            return block
        }
        // The next block starts exactly where this one ends, so consecutive blocks join without a step.
        let step = Double(AudioMixer.chunkFrames + fasterFrames) / Double(AudioMixer.chunkFrames)
        for frame in 0..<AudioMixer.chunkFrames {
            let position = Double(frame) * step
            let index = Int(position), t = Float(position - Double(index))
            for channel in 0..<2 {
                // Cubic interpolation keeps high frequencies steadier than a straight line.
                let b = input[2 * index + channel], c = input[2 * index + 2 + channel]
                let a = index > 0 ? input[2 * index - 2 + channel] : b
                let d = input[2 * index + 4 + channel]
                output[2 * frame + channel] = b + 0.5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)))
            }
        }
        buffer.discardOldest(block + 2 * fasterFrames)
        return 2 * fasterFrames
    }
}
