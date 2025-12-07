import Foundation

@objc public class FileSaver: NSObject {
    @objc public func echo(_ value: String) -> String {
        print(value)
        return value
    }
    // 当前接收的文件状态
    private var currentState: CurrentFileState?
    
    // 内部类：文件状态
    private struct CurrentFileState {
        let fileURL: URL
        let fileHandle: FileHandle
        let fileName: String
    }
    
    // 发送文件块方法
    func sendChunk(_ call: CAPPluginCall) {
        guard let chunkData = call.getObject("chunkData") else {
            call.reject("Missing chunkData")
            return
        }
        
        // 解析块数据
        guard let fileName = chunkData["fileName"] as? String,
              let chunkIndex = chunkData["chunkIndex"] as? Int,
              let base64Data = chunkData["data"] as? String,
              let chunkData = Data(base64Encoded: base64Data) else {
            call.reject("Invalid chunkData")
            return
        }
        
        // 获取保存目录
        let directory = chunkData["directory"] as? String ?? "DOCUMENTS"
        let fileURL = getFileURL(fileName: fileName, directory: directory)
        
        // 检查是否为新文件
        if currentState?.fileName != fileName {
            cleanupCurrentFile()
            
            // 创建空文件
            FileManager.default.createFile(atPath: fileURL.path, contents: nil)
            
            // 初始化文件句柄
            do {
                let fileHandle = try FileHandle(forWritingTo: fileURL)
                currentState = CurrentFileState(fileURL: fileURL, fileHandle: fileHandle, fileName: fileName)
            } catch {
                call.reject("Failed to create file handle: \(error)")
                return
            }
        }
        
        guard let state = currentState else {
            call.reject("No current file state")
            return
        }
        
        // 写入文件
        do {
            let chunkSize = chunkData["chunkSize"] as? Int ?? 0
            let offset = Int64(chunkIndex * chunkSize)
            
            try state.fileHandle.seek(toOffset: offset)
            state.fileHandle.write(chunkData)
            
            // 检查是否为最后一块
            if chunkData["isLastChunk"] as? Bool == true {
                state.fileHandle.closeFile()
                currentState = nil
            }
            
            call.resolve()
        } catch {
            cleanupCurrentFile()
            call.reject("Failed to write file: \(error)")
        }
    }
    
    // 清理旧文件方法
     func cleanup(_ call: CAPPluginCall) {
        guard let fileName = call.getString("fileName") else {
            call.reject("Missing fileName")
            return
        }
        
        if currentState?.fileName == fileName {
            cleanupCurrentFile()
        }
        
        call.resolve()
    }
    
    // 清理当前文件
    private func cleanupCurrentFile() {
        if let state = currentState {
            state.fileHandle.closeFile()
            // 删除未完成的临时文件
            try? FileManager.default.removeItem(at: state.fileURL)
            currentState = nil
        }
    }
    
    // 根据 directory 参数获取文件 URL
    private func getFileURL(fileName: String, directory: String) -> URL {
        let fileManager = FileManager.default
        let baseURL: URL
        
        switch directory {
        case "DOCUMENTS":
            baseURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        case "CACHE":
            baseURL = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        case "EXTERNAL":
            // iOS 没有真正的外部存储，使用文档目录替代
            baseURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        default:
            baseURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        }
        
        return baseURL.appendingPathComponent(fileName)
    }
}
