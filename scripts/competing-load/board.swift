// R16 synthetic 4K60 board writer: CPU-drawn BGRA frames, AVAssetWriter H.264 (hardware), real-time paced.
// Replaces the retired R15 MovieLoadTests writer. No camera, microphone or display.
// usage: board OUTPUT.mov SECONDS
import AVFoundation
import CoreVideo
import Foundation

let args = CommandLine.arguments
guard args.count == 3, let seconds = Double(args[2]) else { fatalError("usage: board OUT.mov SECONDS") }
let url = URL(fileURLWithPath: args[1])
let width = 3840, height = 2160, fps = 60
let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
])
input.expectsMediaDataInRealTime = true
let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
])
writer.add(input)
guard writer.startWriting() else { fatalError("\(String(describing: writer.error))") }
writer.startSession(atSourceTime: .zero)
print("BOARD started \(width)x\(height) fps=\(fps) seconds=\(Int(seconds))"); fflush(stdout)
let total = Int(seconds * Double(fps))
let start = DispatchTime.now().uptimeNanoseconds
var sent = 0, skips = 0
for frame in 0..<total {
    let due = start + UInt64(frame) * 1_000_000_000 / UInt64(fps)
    let now = DispatchTime.now().uptimeNanoseconds
    if now < due { usleep(UInt32((due - now) / 1000)) }
    guard input.isReadyForMoreMediaData, let pool = adaptor.pixelBufferPool else { skips += 1; continue }
    var buffer: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
    guard let pb = buffer else { skips += 1; continue }
    CVPixelBufferLockBaseAddress(pb, [])
    let base = CVPixelBufferGetBaseAddress(pb)!.assumingMemoryBound(to: UInt32.self)
    let stride = CVPixelBufferGetBytesPerRow(pb) / 4
    // Moving bars: touches every pixel each frame, like a drawn slate.
    let shift = UInt32(frame * 8)
    DispatchQueue.concurrentPerform(iterations: 8) { band in
        for y in (band * height / 8)..<((band + 1) * height / 8) {
            let row = base + y * stride
            let tint = UInt32(y & 0xFF) << 8
            for x in 0..<width { row[x] = 0xFF00_0000 | tint | ((UInt32(x) &+ shift) & 0xFF) << 16 | UInt32((x >> 4) & 0xFF) }
        }
    }
    CVPixelBufferUnlockBaseAddress(pb, [])
    if adaptor.append(pb, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(fps))) { sent += 1 } else { skips += 1 }
}
input.markAsFinished()
let done = DispatchSemaphore(value: 0)
writer.finishWriting { done.signal() }
done.wait()
print("BOARD completed sent=\(sent) skips=\(skips) status=\(writer.status.rawValue)")
