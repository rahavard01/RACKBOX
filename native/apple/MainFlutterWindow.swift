import Cocoa
import FlutterMacOS
import WidgetKit

class MainFlutterWindow: NSWindow {
    override func awakeFromNib() {
        let controller = FlutterViewController()
        let original = frame
        contentViewController = controller
        minSize = NSSize(width:840,height:550)
        let area = screen?.visibleFrame ?? original
        setContentSize(NSSize(width:min(1180,area.width-24),height:min(760,area.height-54)))
        center()
        RegisterGeneratedPlugins(registry:controller)
        FlutterMethodChannel(name:"rackbox/device",binaryMessenger:controller.engine.binaryMessenger).setMethodCallHandler { call,reply in
            switch call.method {
            case "overview":
                guard let group = Bundle.main.object(forInfoDictionaryKey:"RackGroup") as? String,
                      let root = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier:group)
                else { reply(FlutterError(code:"group",message:"Widget group unavailable",details:nil));return }
                let url = root.appendingPathComponent("cards.json")
                do {
                    let text = call.arguments as? String ?? "[]"
                    try Data(text.utf8).write(to:url,options:.atomic)
                    WidgetCenter.shared.reloadAllTimelines()
                    reply(nil)
                } catch { reply(FlutterError(code:"widget",message:"Could not update widget",details:nil)) }
            default: reply(FlutterMethodNotImplemented)
            }
        }
        super.awakeFromNib()
    }
}
