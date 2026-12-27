import UIKit
import Flutter
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, UIDocumentPickerDelegate {
    private var pending: FlutterResult?
    private var shield: UIView?
    private var protect = false
    override func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        GeneratedPluginRegistrant.register(with:self)
        let root = window!.rootViewController as! FlutterViewController
        FlutterMethodChannel(name:"rackbox/device",binaryMessenger:root.binaryMessenger).setMethodCallHandler { [weak self] call, reply in
            guard let self = self else { reply(nil); return }
            switch call.method {
            case "shield":
                self.protect = call.arguments as? Bool ?? false
                reply(nil)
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
            case "export":
                guard self.pending == nil, let path = call.arguments as? String,
                      path.hasPrefix(NSTemporaryDirectory()),FileManager.default.fileExists(atPath:path),
                      let controller = self.window?.rootViewController, controller.presentedViewController == nil else { reply(false); return }
                let picker = UIDocumentPickerViewController(forExporting:[URL(fileURLWithPath:path)],asCopy:true)
                picker.delegate = self
                self.pending = reply
                controller.present(picker,animated:true)
            default: reply(FlutterMethodNotImplemented)
            }
        }
        return super.application(application,didFinishLaunchingWithOptions:options)
    }
    func documentPicker(_ controller:UIDocumentPickerViewController,didPickDocumentsAt urls:[URL]) {
        pending?(!urls.isEmpty)
        pending = nil
    }
    func documentPickerWasCancelled(_ controller:UIDocumentPickerViewController) {
        pending?(false)
        pending = nil
    }
    override func applicationWillResignActive(_ application:UIApplication) {
        super.applicationWillResignActive(application)
        guard protect,let w = window,shield == nil else { return }
        let cover = UIView(frame:w.bounds)
        cover.backgroundColor = UIColor(red:0.06,green:0.09,blue:0.14,alpha:1)
        cover.autoresizingMask = [.flexibleWidth,.flexibleHeight]
        let mark = UIImageView(image:UIImage(systemName:"lock.fill"))
        mark.tintColor = .systemBlue
        mark.frame = CGRect(x:w.bounds.midX-14,y:w.bounds.midY-17,width:28,height:34)
        mark.autoresizingMask = [.flexibleLeftMargin,.flexibleRightMargin,.flexibleTopMargin,.flexibleBottomMargin]
        cover.addSubview(mark)
        w.addSubview(cover)
        shield = cover
    }
    override func applicationDidBecomeActive(_ application:UIApplication) {
        super.applicationDidBecomeActive(application)
        shield?.removeFromSuperview()
        shield = nil
    }
}
