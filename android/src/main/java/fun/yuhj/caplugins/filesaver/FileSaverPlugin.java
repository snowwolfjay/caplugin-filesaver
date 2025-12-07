package fun.yuhj.caplugins.filesaver;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

import android.os.Environment;
import com.getcapacitor.*;
import java.io.File;
import java.io.RandomAccessFile;


@CapacitorPlugin(name = "FileSaver")
public class FileSaverPlugin extends Plugin {

    private FileSaver implementation = new FileSaver();

    @PluginMethod
    public void echo(PluginCall call) {
        String value = call.getString("value");

        JSObject ret = new JSObject();
        ret.put("value", implementation.echo(value));
        call.resolve(ret);
    }
    // 当前接收的文件状态
    private var currentState: CurrentFileState? = null

    // 内部类：文件状态
    private data class CurrentFileState(
        val file: File,
        val raf: RandomAccessFile,
        val fileName: String
    )

    // 发送文件块方法
    @PluginMethod
    fun sendChunk(call: PluginCall) {
        val chunkData = call.getObject("chunkData") ?: run {
            call.reject("Missing chunkData")
            return
        }

        try {
            // 解析块数据
            val fileName = chunkData.getString("fileName") ?: run {
                call.reject("Missing fileName")
                return
            }
            val chunkIndex = chunkData.getInt("chunkIndex")
            val base64Data = chunkData.getString("data") ?: run {
                call.reject("Missing data")
                return
            }
            val chunkBytes = android.util.Base64.decode(base64Data, android.util.Base64.DEFAULT)

            // 获取保存目录
            val directory = chunkData.getString("directory") ?: "DOCUMENTS"
            val file = getFile(fileName, directory)

            // 检查是否为新文件
            if (currentState?.fileName != fileName) {
                cleanupCurrentFile()

                // 创建空文件
                file.createNewFile()

                // 初始化随机访问文件
                val raf = RandomAccessFile(file, "rw")
                currentState = CurrentFileState(file, raf, fileName)
            }

            currentState?.let { state ->
                // 写入文件
                val chunkSize = chunkData.getInt("chunkSize")
                val offset = (chunkIndex * chunkSize).toLong()

                state.raf.seek(offset)
                state.raf.write(chunkBytes)

                // 检查是否为最后一块
                if (chunkData.getBoolean("isLastChunk")) {
                    state.raf.close()
                    currentState = null
                }

                call.resolve()
            } ?: run {
                call.reject("No current file state")
            }
        } catch (e: Exception) {
            cleanupCurrentFile()
            call.reject("Failed to process chunk: ${e.message}")
        }
    }

    // 清理旧文件方法
    @PluginMethod
    fun cleanup(call: PluginCall) {
        val fileName = call.getString("fileName") ?: run {
            call.reject("Missing fileName")
            return
        }

        if (currentState?.fileName == fileName) {
            cleanupCurrentFile()
        }

        call.resolve()
    }

    // 清理当前文件
    private fun cleanupCurrentFile() {
        currentState?.let { state ->
            state.raf.close()
            // 删除未完成的临时文件
            state.file.delete()
            currentState = null
        }
    }

    // 根据 directory 参数获取文件
    private fun getFile(fileName: String, directory: String): File {
        val context = context
        val baseDir: File

        when (directory) {
            "DOCUMENTS" -> baseDir = context.filesDir
            "CACHE" -> baseDir = context.cacheDir
            "EXTERNAL" -> baseDir = context.getExternalFilesDir(Environment.DIRECTORY_DOCUMENTS)
                ?: context.filesDir
            else -> baseDir = context.filesDir
        }

        return File(baseDir, fileName)
    }
}