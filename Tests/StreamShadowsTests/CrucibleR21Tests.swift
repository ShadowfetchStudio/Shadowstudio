import AVFoundation
import Foundation
import XCTest
@testable import StreamShadows

final class CrucibleR21Tests: XCTestCase {
    func testMonoNonInterleavedBufferWithTrailingEmptySecondBufferDoesNotCrash() throws {
        // Construct a 1-channel non-interleaved AudioBufferList with mNumberBuffers = 2
        // where buffer[1] has mDataByteSize = 0 and mData = nil.
        // Without checking `channels > 1`, decodePCM selects buffers[1].mData (nil) or reads OOB.
        let numFrames = 16
        var samples = [Float](repeating: 0.5, count: numFrames)
        let listSize = MemoryLayout<AudioBufferList>.size + MemoryLayout<AudioBuffer>.stride
        let raw = UnsafeMutableRawPointer.allocate(byteCount: listSize, alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        let ablPtr = raw.bindMemory(to: AudioBufferList.self, capacity: 1)
        ablPtr.pointee.mNumberBuffers = 2

        let decoded: [Float]? = samples.withUnsafeMutableBytes { buf in
            let ptr = UnsafeMutableAudioBufferListPointer(ablPtr)
            ptr[0] = AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(numFrames * MemoryLayout<Float>.size), mData: buf.baseAddress)
            ptr[1] = AudioBuffer(mNumberChannels: 1, mDataByteSize: 0, mData: nil)
            return AudioMixer.decodePCM(Float.self, buffers: ptr, numFrames: numFrames, channels: 1, nonInterleaved: true, convert: { $0 })
        }
        let stereo = try XCTUnwrap(decoded, "Mono non-interleaved audio must duplicate channel 0 rather than reading trailing empty buffer[1]")
        XCTAssertEqual(stereo.count, numFrames * 2)
        XCTAssertEqual(stereo[0], 0.5, accuracy: 0.001)
        XCTAssertEqual(stereo[1], 0.5, accuracy: 0.001)
    }
}
