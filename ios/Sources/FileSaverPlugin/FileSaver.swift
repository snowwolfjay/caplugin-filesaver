import Foundation

@objc public class FileSaver: NSObject {
    @objc public func echo(_ value: String) -> String {
        print(value)
        return value
    }
}
