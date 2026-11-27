import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController.init()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    // 与 Flutter 侧 window_manager 的初始窗口大小保持一致
    self.setContentSize(NSSize(width: 960,height: 720))

    RegisterGeneratedPlugins(registry: flutterViewController)
    // 内嵌投屏：VideoToolbox 硬解（不依赖 CocoaPods 插件）
    ScrcpyVideoViewPlugin.register(with: flutterViewController.registrar(forPlugin: "ScrcpyVideoViewPlugin"))

    super.awakeFromNib()
  }
}
