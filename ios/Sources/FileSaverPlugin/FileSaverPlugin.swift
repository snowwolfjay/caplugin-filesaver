import Foundation
import Capacitor

/**
 * Please read the Capacitor iOS Plugin Development Guide
 * here: https://capacitorjs.com/docs/plugins/ios
 */
@objc(FileSaverPlugin)
public class FileSaverPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "FileSaverPlugin"
    public let jsName = "FileSaver"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "sendChunk", returnType: CAPPluginReturnPromise)
        CAPPluginMethod(name: "cleanup", returnType: CAPPluginReturnPromise)
    ]
    private let implementation = FileSaver()

    
    // 发送文件块方法
    @objc func sendChunk(_ call: CAPPluginCall) {
        this.implementation.sendChunk(call)
    }
    
    // 清理旧文件方法
    @objc func cleanup(_ call: CAPPluginCall) {
        this.implementation.cleanup(call)
    }
}
