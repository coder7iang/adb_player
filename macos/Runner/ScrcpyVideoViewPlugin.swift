import AVFoundation
import AudioToolbox
import Cocoa
import AppKit
import CoreMedia
import CoreVideo
import Darwin
import FlutterMacOS
import Foundation
import VideoToolbox

/// scrcpy raw PCM（s16le / 48kHz / stereo）→ 本机扬声器
/// 用 AudioQueue 直推，比 AVAudioEngine+PlayerNode 对流式 PCM 更稳
private final class ScrcpyPcmPlayer {
  private var queue: AudioQueueRef?
  private let lock = NSLock()
  private var started = false
  private var enqueued = 0
  private let maxEnqueued = 24
  private var fedPackets = 0
  private let sampleRate: Double
  private let channels: UInt32

  init(sampleRate: Double = 48000, channels: AVAudioChannelCount = 2) {
    self.sampleRate = sampleRate
    self.channels = UInt32(channels)
  }

  func start() throws {
    lock.lock()
    defer { lock.unlock() }
    guard !started else { return }

    var asbd = AudioStreamBasicDescription(
      mSampleRate: sampleRate,
      mFormatID: kAudioFormatLinearPCM,
      mFormatFlags: kLinearPCMFormatFlagIsSignedInteger
        | kLinearPCMFormatFlagIsPacked,
      mBytesPerPacket: 4,
      mFramesPerPacket: 1,
      mBytesPerFrame: 4,
      mChannelsPerFrame: channels,
      mBitsPerChannel: 16,
      mReserved: 0
    )

    var newQueue: AudioQueueRef?
    let status = AudioQueueNewOutput(
      &asbd,
      { userData, aq, buffer in
        // 缓冲区播完回收，降低积压计数
        guard let userData else { return }
        let player = Unmanaged<ScrcpyPcmPlayer>.fromOpaque(userData)
          .takeUnretainedValue()
        player.lock.lock()
        player.enqueued = max(0, player.enqueued - 1)
        player.lock.unlock()
        AudioQueueFreeBuffer(aq, buffer)
      },
      Unmanaged.passUnretained(self).toOpaque(),
      nil,
      nil,
      0,
      &newQueue
    )
    guard status == noErr, let newQueue else {
      throw NSError(
        domain: "ScrcpyPcmPlayer",
        code: Int(status),
        userInfo: [NSLocalizedDescriptionKey: "AudioQueueNewOutput failed: \(status)"]
      )
    }

    // 略提高音量，避免部分机子默认偏小
    AudioQueueSetParameter(newQueue, kAudioQueueParam_Volume, 1.0)
    let startStatus = AudioQueueStart(newQueue, nil)
    guard startStatus == noErr else {
      AudioQueueDispose(newQueue, true)
      throw NSError(
        domain: "ScrcpyPcmPlayer",
        code: Int(startStatus),
        userInfo: [NSLocalizedDescriptionKey: "AudioQueueStart failed: \(startStatus)"]
      )
    }

    queue = newQueue
    started = true
    enqueued = 0
    fedPackets = 0
    NSLog("[ScrcpyPCM] AudioQueue started %.0fHz ch=%u", sampleRate, channels)
  }

  func stop() {
    lock.lock()
    let q = queue
    queue = nil
    started = false
    enqueued = 0
    lock.unlock()
    if let q {
      AudioQueueStop(q, true)
      AudioQueueDispose(q, true)
    }
    NSLog("[ScrcpyPCM] AudioQueue stopped")
  }

  /// 喂入 interleaved Int16 LE PCM（通常 4096 字节/包）
  func feedInterleavedInt16(_ data: Data) {
    guard !data.isEmpty else { return }
    // 对齐到立体声帧；多余字节丢掉
    let usable = data.count - (data.count % 4)
    guard usable > 0 else { return }

    lock.lock()
    guard started, let q = queue else {
      lock.unlock()
      return
    }
    if enqueued >= maxEnqueued {
      lock.unlock()
      return
    }
    enqueued += 1
    fedPackets += 1
    let packetNo = fedPackets
    lock.unlock()

    var buffer: AudioQueueBufferRef?
    let alloc = AudioQueueAllocateBuffer(q, UInt32(usable), &buffer)
    guard alloc == noErr, let buffer else {
      lock.lock()
      enqueued = max(0, enqueued - 1)
      lock.unlock()
      return
    }
    data.withUnsafeBytes { raw in
      guard let src = raw.baseAddress else { return }
      memcpy(buffer.pointee.mAudioData, src, usable)
    }
    buffer.pointee.mAudioDataByteSize = UInt32(usable)
    let enq = AudioQueueEnqueueBuffer(q, buffer, 0, nil)
    if enq != noErr {
      AudioQueueFreeBuffer(q, buffer)
      lock.lock()
      enqueued = max(0, enqueued - 1)
      lock.unlock()
      return
    }
    if packetNo == 1 || packetNo == 30 {
      NSLog("[ScrcpyPCM] fed packet #%d bytes=%d queued=%d", packetNo, usable, enqueued)
    }
  }
}

private let videoToolboxOutputCallback: VTDecompressionOutputCallback = {
  refCon, _, status, _, imageBuffer, _, _ in
  guard status == noErr, let refCon, let imageBuffer else { return }
  Unmanaged<RawH264Texture>.fromOpaque(refCon)
    .takeUnretainedValue()
    .didDecode(imageBuffer)
}

private final class RawH264Texture: NSObject, FlutterTexture {
  private let registry: FlutterTextureRegistry
  private let lock = NSLock()
  private var latestPixelBuffer: CVPixelBuffer?
  private var formatDescription: CMVideoFormatDescription?
  private var decompressionSession: VTDecompressionSession?
  private var sps: Data?
  private var pps: Data?
  private var frameNotifyScheduled = false
  var textureId: Int64 = -1

  init(registry: FlutterTextureRegistry) {
    self.registry = registry
  }

  func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
    lock.lock()
    defer { lock.unlock() }
    guard let latestPixelBuffer else { return nil }
    return Unmanaged.passRetained(latestPixelBuffer)
  }

  func decode(
    data: Data,
    presentationTimeUs: Int64,
    isConfig: Bool,
    isKeyFrame: Bool
  ) throws {
    let nalUnits = Self.splitAnnexB(data)
    guard !nalUnits.isEmpty else { throw DecoderError.invalidAnnexB }

    if isConfig {
      storeParameterSets(nalUnits)
      try configureIfReady()
      return
    }
    if decompressionSession == nil {
      storeParameterSets(nalUnits)
      try configureIfReady()
    }
    guard let decompressionSession, let formatDescription else {
      throw DecoderError.missingParameterSets
    }

    let sampleData = Self.makeAVCCSample(nalUnits)
    var blockBuffer: CMBlockBuffer?
    var status = CMBlockBufferCreateWithMemoryBlock(
      allocator: kCFAllocatorDefault,
      memoryBlock: nil,
      blockLength: sampleData.count,
      blockAllocator: kCFAllocatorDefault,
      customBlockSource: nil,
      offsetToData: 0,
      dataLength: sampleData.count,
      flags: 0,
      blockBufferOut: &blockBuffer
    )
    guard status == kCMBlockBufferNoErr, let blockBuffer else {
      throw DecoderError.coreMedia(status)
    }
    status = sampleData.withUnsafeBytes { bytes in
      guard let baseAddress = bytes.baseAddress else {
        return kCMBlockBufferBadLengthParameterErr
      }
      return CMBlockBufferReplaceDataBytes(
        with: baseAddress,
        blockBuffer: blockBuffer,
        offsetIntoDestination: 0,
        dataLength: sampleData.count
      )
    }
    guard status == kCMBlockBufferNoErr else {
      throw DecoderError.coreMedia(status)
    }

    // 不用设备 PTS 卡拍：投屏要「尽快出画」，按 PTS 1x 播会把触控后的画面拖慢
    _ = presentationTimeUs
    var timing = CMSampleTimingInfo(
      duration: .invalid,
      presentationTimeStamp: .zero,
      decodeTimeStamp: .invalid
    )
    var sampleSize = sampleData.count
    var sampleBuffer: CMSampleBuffer?
    status = CMSampleBufferCreateReady(
      allocator: kCFAllocatorDefault,
      dataBuffer: blockBuffer,
      formatDescription: formatDescription,
      sampleCount: 1,
      sampleTimingEntryCount: 1,
      sampleTimingArray: &timing,
      sampleSizeEntryCount: 1,
      sampleSizeArray: &sampleSize,
      sampleBufferOut: &sampleBuffer
    )
    guard status == noErr, let sampleBuffer else {
      throw DecoderError.coreMedia(status)
    }

    if !isKeyFrame,
       let attachments = CMSampleBufferGetSampleAttachmentsArray(
         sampleBuffer,
         createIfNecessary: true
       ) as? [NSMutableDictionary],
       let attachment = attachments.first {
      attachment[kCMSampleAttachmentKey_NotSync] = true
    }

    var infoFlags = VTDecodeInfoFlags()
    status = VTDecompressionSessionDecodeFrame(
      decompressionSession,
      sampleBuffer: sampleBuffer,
      // 异步解 + 允许丢帧追最新，不要 1xRealTimePlayback（会按时间戳排队）
      flags: [._EnableAsynchronousDecompression],
      frameRefcon: nil,
      infoFlagsOut: &infoFlags
    )
    guard status == noErr else { throw DecoderError.videoToolbox(status) }
  }

  private func storeParameterSets(_ nalUnits: [Data]) {
    for nal in nalUnits where !nal.isEmpty {
      switch nal[0] & 0x1f {
      case 7: sps = nal
      case 8: pps = nal
      default: break
      }
    }
  }

  private func configureIfReady() throws {
    guard let sps, let pps else { return }
    invalidateDecoder()

    var description: CMFormatDescription?
    let formatStatus: OSStatus = sps.withUnsafeBytes { spsBytes in
      pps.withUnsafeBytes { ppsBytes in
        guard
          let spsAddress = spsBytes.bindMemory(to: UInt8.self).baseAddress,
          let ppsAddress = ppsBytes.bindMemory(to: UInt8.self).baseAddress
        else { return kCMFormatDescriptionError_InvalidParameter }
        let pointers = [spsAddress, ppsAddress]
        let sizes = [sps.count, pps.count]
        return pointers.withUnsafeBufferPointer { pointerBuffer in
          sizes.withUnsafeBufferPointer { sizeBuffer in
            CMVideoFormatDescriptionCreateFromH264ParameterSets(
              allocator: kCFAllocatorDefault,
              parameterSetCount: 2,
              parameterSetPointers: pointerBuffer.baseAddress!,
              parameterSetSizes: sizeBuffer.baseAddress!,
              nalUnitHeaderLength: 4,
              formatDescriptionOut: &description
            )
          }
        }
      }
    }
    guard formatStatus == noErr, let description else {
      throw DecoderError.coreMedia(formatStatus)
    }
    formatDescription = description

    let attributes: [CFString: Any] = [
      kCVPixelBufferPixelFormatTypeKey: Int(kCVPixelFormatType_32BGRA),
      kCVPixelBufferMetalCompatibilityKey: true,
    ]
    var callback = VTDecompressionOutputCallbackRecord(
      decompressionOutputCallback: videoToolboxOutputCallback,
      decompressionOutputRefCon: Unmanaged.passUnretained(self).toOpaque()
    )
    var session: VTDecompressionSession?
    let sessionStatus = VTDecompressionSessionCreate(
      allocator: kCFAllocatorDefault,
      formatDescription: description,
      decoderSpecification: nil,
      imageBufferAttributes: attributes as CFDictionary,
      outputCallback: &callback,
      decompressionSessionOut: &session
    )
    guard sessionStatus == noErr, let session else {
      throw DecoderError.videoToolbox(sessionStatus)
    }
    decompressionSession = session
    VTSessionSetProperty(
      session,
      key: kVTDecompressionPropertyKey_RealTime,
      value: kCFBooleanTrue
    )
  }

  func didDecode(_ pixelBuffer: CVPixelBuffer) {
    lock.lock()
    latestPixelBuffer = pixelBuffer
    let shouldNotify = !frameNotifyScheduled
    if shouldNotify {
      frameNotifyScheduled = true
    }
    lock.unlock()
    // 合并主线程刷新：积压时只通知一次，copyPixelBuffer 仍取最新帧
    guard shouldNotify else { return }
    let id = textureId
    DispatchQueue.main.async { [weak self] in
      guard let self, id >= 0 else { return }
      self.lock.lock()
      self.frameNotifyScheduled = false
      self.lock.unlock()
      self.registry.textureFrameAvailable(id)
    }
  }

  func invalidate() {
    invalidateDecoder()
    lock.lock()
    latestPixelBuffer = nil
    lock.unlock()
  }

  private func invalidateDecoder() {
    if let session = decompressionSession {
      VTDecompressionSessionFinishDelayedFrames(session)
      VTDecompressionSessionWaitForAsynchronousFrames(session)
      VTDecompressionSessionInvalidate(session)
    }
    decompressionSession = nil
    formatDescription = nil
  }

  private static func splitAnnexB(_ data: Data) -> [Data] {
    let bytes = [UInt8](data)
    var starts: [(offset: Int, prefix: Int)] = []
    var index = 0
    while index + 3 <= bytes.count {
      if index + 4 <= bytes.count,
         bytes[index] == 0,
         bytes[index + 1] == 0,
         bytes[index + 2] == 0,
         bytes[index + 3] == 1 {
        starts.append((index, 4))
        index += 4
      } else if bytes[index] == 0,
                bytes[index + 1] == 0,
                bytes[index + 2] == 1 {
        starts.append((index, 3))
        index += 3
      } else {
        index += 1
      }
    }
    guard !starts.isEmpty else { return [] }
    return starts.enumerated().compactMap { entry in
      let start = entry.element.offset + entry.element.prefix
      let end = entry.offset + 1 < starts.count
        ? starts[entry.offset + 1].offset
        : bytes.count
      guard end > start else { return nil }
      return Data(bytes[start..<end])
    }
  }

  private static func makeAVCCSample(_ nalUnits: [Data]) -> Data {
    var result = Data()
    for nal in nalUnits {
      var length = UInt32(nal.count).bigEndian
      withUnsafeBytes(of: &length) { result.append(contentsOf: $0) }
      result.append(nal)
    }
    return result
  }
}

private enum DecoderError: LocalizedError {
  case invalidAnnexB
  case missingParameterSets
  case coreMedia(OSStatus)
  case videoToolbox(OSStatus)

  var errorDescription: String? {
    switch self {
    case .invalidAnnexB: return "H.264 packet is not Annex-B formatted"
    case .missingParameterSets: return "H.264 SPS/PPS have not been received"
    case .coreMedia(let status): return "CoreMedia failed with status \(status)"
    case .videoToolbox(let status):
      return "VideoToolbox failed with status \(status)"
    }
  }
}

public class ScrcpyVideoViewPlugin: NSObject, FlutterPlugin {
  private let registry: FlutterTextureRegistry
  private let decodeQueue = DispatchQueue(
    label: "scrcpy_video_view.videotoolbox",
    qos: .userInteractive
  )
  private var textures: [Int64: RawH264Texture] = [:]
  private var pendingSessionCleanup: DirectSessionCleanup?
  private var pcmPlayer: ScrcpyPcmPlayer?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "scrcpy_video_view",
      binaryMessenger: registrar.messenger
    )
    let plugin = ScrcpyVideoViewPlugin(registry: registrar.textures)
    registrar.addMethodCallDelegate(plugin, channel: channel)
  }

  init(registry: FlutterTextureRegistry) {
    self.registry = registry
    super.init()
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(applicationWillTerminate),
      name: NSApplication.willTerminateNotification,
      object: nil
    )
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  @objc private func applicationWillTerminate(_ notification: Notification) {
    pcmPlayer?.stop()
    pcmPlayer = nil
    cleanUpPendingSession()
  }

  public func handle(
    _ call: FlutterMethodCall,
    result: @escaping FlutterResult
  ) {
    let arguments = call.arguments as? [String: Any]
    switch call.method {
    case "createTexture":
      let texture = RawH264Texture(registry: registry)
      let textureId = registry.register(texture)
      texture.textureId = textureId
      textures[textureId] = texture
      result(textureId)
    case "decodeFrame":
      guard
        let textureId = arguments?["textureId"] as? Int64,
        let texture = textures[textureId],
        let typedData = arguments?["data"] as? FlutterStandardTypedData,
        let pts = arguments?["pts"] as? Int64,
        let isConfig = arguments?["config"] as? Bool,
        let isKeyFrame = arguments?["keyFrame"] as? Bool
      else {
        result(FlutterError(
          code: "bad_arguments",
          message: "Invalid decode arguments",
          details: nil
        ))
        return
      }
      // 立刻回 Dart，别等 VT 解完——否则收流被 MethodChannel 堵住，触控后画面更拖
      result(nil)
      decodeQueue.async {
        do {
          try texture.decode(
            data: typedData.data,
            presentationTimeUs: pts,
            isConfig: isConfig,
            isKeyFrame: isKeyFrame
          )
        } catch {
          NSLog("[ScrcpyVT] decode failed: %@", error.localizedDescription)
        }
      }
    case "disposeTexture":
      guard
        let textureId = arguments?["textureId"] as? Int64,
        let texture = textures.removeValue(forKey: textureId)
      else {
        result(nil)
        return
      }
      decodeQueue.async {
        texture.invalidate()
        DispatchQueue.main.async {
          self.registry.unregisterTexture(textureId)
          result(nil)
        }
      }
    case "registerSessionCleanup":
      guard
        let adbPath = arguments?["adbPath"] as? String,
        let serial = arguments?["serial"] as? String,
        let forwardPort = (arguments?["forwardPort"] as? NSNumber)?.intValue
      else {
        result(FlutterError(
          code: "bad_arguments",
          message: "Invalid direct-session cleanup arguments",
          details: nil
        ))
        return
      }
      let processId = (arguments?["serverProcessId"] as? NSNumber)
        .map { pid_t($0.int32Value) }
      pendingSessionCleanup = DirectSessionCleanup(
        adbPath: adbPath,
        serial: serial,
        forwardPort: forwardPort,
        serverProcessId: processId
      )
      result(nil)
    case "clearSessionCleanup":
      pendingSessionCleanup = nil
      result(nil)
    case "startAudioPlayback":
      let sampleRate =
        (arguments?["sampleRate"] as? NSNumber)?.doubleValue ?? 48000
      let channels =
        AVAudioChannelCount((arguments?["channels"] as? NSNumber)?.uintValue ?? 2)
      // AudioQueue 启停必须在主线程
      let startBlock = {
        self.pcmPlayer?.stop()
        let player = ScrcpyPcmPlayer(sampleRate: sampleRate, channels: channels)
        do {
          try player.start()
          self.pcmPlayer = player
          result(nil)
        } catch {
          self.pcmPlayer = nil
          result(FlutterError(
            code: "audio_start_failed",
            message: error.localizedDescription,
            details: nil
          ))
        }
      }
      if Thread.isMainThread {
        startBlock()
      } else {
        DispatchQueue.main.async(execute: startBlock)
      }
    case "feedPcm":
      result(nil)
      guard let typedData = arguments?["data"] as? FlutterStandardTypedData else {
        NSLog("[ScrcpyPCM] feedPcm bad data type")
        return
      }
      pcmPlayer?.feedInterleavedInt16(typedData.data)
    case "stopAudioPlayback":
      pcmPlayer?.stop()
      pcmPlayer = nil
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func cleanUpPendingSession() {
    guard let cleanup = pendingSessionCleanup else { return }
    pendingSessionCleanup = nil

    if let processId = cleanup.serverProcessId {
      kill(processId, SIGTERM)
    }
    Self.runAndWait(
      executable: cleanup.adbPath,
      arguments: [
        "-s", cleanup.serial, "forward", "--remove",
        "tcp:\(cleanup.forwardPort)",
      ]
    )
    Self.runAndWait(
      executable: cleanup.adbPath,
      arguments: [
        "-s", cleanup.serial, "shell", "rm", "-f",
        "/data/local/tmp/scrcpy-video-view-server.jar",
      ]
    )
    Self.runAndWait(
      executable: cleanup.adbPath,
      arguments: [
        "-s", cleanup.serial, "shell", "rm", "-f",
        "/data/local/tmp/adbplayer-scrcpy-server.jar",
      ]
    )
  }

  private static func runAndWait(executable: String, arguments: [String]) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: executable)
    process.arguments = arguments
    do {
      try process.run()
      process.waitUntilExit()
    } catch {
      // App termination must continue if adb is already unavailable.
    }
  }
}

private struct DirectSessionCleanup {
  let adbPath: String
  let serial: String
  let forwardPort: Int
  let serverProcessId: pid_t?
}
