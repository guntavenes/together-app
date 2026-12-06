import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TimeCapsuleVideo") else { return }
    let channel = FlutterMethodChannel(
      name: "together/time_capsule_video",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "encodeFrames",
            let args = call.arguments as? [String: Any],
            let frames = args["frames"] as? [String],
            let outputPath = args["outputPath"] as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      let width = args["width"] as? Int ?? 1080
      let height = args["height"] as? Int ?? 1920
      let fps = args["fps"] as? Int ?? 30
      let seconds = args["secondsPerFrame"] as? Int ?? 2
      DispatchQueue.global(qos: .userInitiated).async {
        do {
          try TimeCapsuleVideoEncoder.encode(
            framePaths: frames,
            outputPath: outputPath,
            width: width,
            height: height,
            fps: fps,
            secondsPerFrame: seconds
          )
          DispatchQueue.main.async { result(outputPath) }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "video_encoding_failed", message: error.localizedDescription, details: nil))
          }
        }
      }
    }
  }
}

private enum TimeCapsuleVideoEncoder {
  static func encode(
    framePaths: [String],
    outputPath: String,
    width: Int,
    height: Int,
    fps: Int,
    secondsPerFrame: Int
  ) throws {
    let outputURL = URL(fileURLWithPath: outputPath)
    try? FileManager.default.removeItem(at: outputURL)
    let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
    let input = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
        AVVideoCompressionPropertiesKey: [
          AVVideoAverageBitRateKey: 4_000_000,
          AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
        ],
      ]
    )
    input.expectsMediaDataInRealTime = false
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: input,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
      ]
    )
    guard writer.canAdd(input) else { throw EncoderError.writerInput }
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? EncoderError.writerStart }
    writer.startSession(atSourceTime: .zero)

    let repeats = max(1, fps * secondsPerFrame)
    var frameNumber: Int64 = 0
    for path in framePaths {
      guard let image = UIImage(contentsOfFile: path),
            let buffer = pixelBuffer(image: image, width: width, height: height) else {
        throw EncoderError.frame
      }
      for _ in 0..<repeats {
        while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
        let time = CMTime(value: frameNumber, timescale: CMTimeScale(fps))
        guard adaptor.append(buffer, withPresentationTime: time) else {
          throw writer.error ?? EncoderError.append
        }
        frameNumber += 1
      }
    }
    input.markAsFinished()
    let semaphore = DispatchSemaphore(value: 0)
    writer.finishWriting { semaphore.signal() }
    semaphore.wait()
    guard writer.status == .completed else { throw writer.error ?? EncoderError.finish }
  }

  private static func pixelBuffer(image: UIImage, width: Int, height: Int) -> CVPixelBuffer? {
    var buffer: CVPixelBuffer?
    let attributes: [String: Any] = [
      kCVPixelBufferCGImageCompatibilityKey as String: true,
      kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
    ]
    guard CVPixelBufferCreate(
      kCFAllocatorDefault,
      width,
      height,
      kCVPixelFormatType_32BGRA,
      attributes as CFDictionary,
      &buffer
    ) == kCVReturnSuccess, let buffer else { return nil }
    CVPixelBufferLockBaseAddress(buffer, [])
    defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
    guard let context = CGContext(
      data: CVPixelBufferGetBaseAddress(buffer),
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
    ), let cgImage = image.cgImage else { return nil }
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: 1, y: -1)
    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
    return buffer
  }

  private enum EncoderError: Error {
    case writerInput, writerStart, frame, append, finish
  }
}
