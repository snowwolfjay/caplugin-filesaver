 
import { ChunkData } from './definitions';
import {FileSaver} from "./index"

// 配置
const CHUNK_SIZE = 1024 * 1024; // 1MB/块
const SEND_DELAY = 50; // 块间延迟（ms）

// 状态管理
let transferQueue: Array<{ blob: Blob; fileName: string; directory: string }> = [];
let isTransferring = false;
let currentFileName = '';
let currentAbortController: AbortController | null = null;

export class FileTransferQueue {
  /**
   * 添加文件到传输队列
   * @param blob 文件 Blob 对象
   * @param fileName 文件名
   * @param directory 保存目录（如 'DOCUMENTS'、'CACHE'）
   */
  static async addFile(blob: Blob, fileName: string, directory: string = 'DOCUMENTS') {
    // 检查文件名冲突
    if (isTransferring && fileName !== currentFileName) {
      console.log(`文件名冲突，中断当前传输：${currentFileName}`);
      this.abortCurrentTransfer();
    }

    // 清空队列（仅保留最新文件）
    transferQueue = [{ blob, fileName, directory }];

    // 开始传输
    if (!isTransferring) {
      await this.processNextFile();
    }
  }

  /**
   * 处理队列中的下一个文件
   */
  private static async processNextFile() {
    if (transferQueue.length === 0) {
      isTransferring = false;
      currentFileName = '';
      return;
    }

    isTransferring = true;
    const { blob, fileName, directory } = transferQueue.shift()!;
    currentFileName = fileName;
    currentAbortController = new AbortController();

    try {
      await this.sendFileInChunks(blob, fileName, directory, currentAbortController.signal);
    } catch (error) {
      if (error instanceof DOMException && error.name === 'AbortError') {
        console.log(`传输已中断：${fileName}`);
      } else {
        console.error(`传输失败：${error}`);
      }
    } finally {
      this.processNextFile();
    }
  }

  /**
   * 中断当前传输
   */
  private static async abortCurrentTransfer() {
    if (currentAbortController) {
      currentAbortController.abort();
      // 通知原生清理
      await FileSaver.cleanup({ fileName: currentFileName });
    }
  }

  /**
   * 分段发送文件
   */
  private static async sendFileInChunks(
    blob: Blob,
    fileName: string,
    directory: string,
    signal: AbortSignal
  ) {
    const fileSize = blob.size;
    const totalChunks = Math.ceil(fileSize / CHUNK_SIZE);

    for (let chunkIndex = 0; chunkIndex < totalChunks; chunkIndex++) {
      if (signal.aborted) {
        throw new DOMException('Transfer aborted', 'AbortError');
      }

      // 分割块
      const start = chunkIndex * CHUNK_SIZE;
      const end = Math.min(start + CHUNK_SIZE, fileSize);
      const chunkBlob = blob.slice(start, end);

      // 转为 ArrayBuffer → Base64
      const chunkBuffer = await chunkBlob.arrayBuffer();
      const base64Chunk = this.arrayBufferToBase64(chunkBuffer);

      // 构造块数据
      const chunkData: ChunkData = {
        fileName,
        chunkIndex,
        totalChunks,
        chunkSize: end - start,
        fileSize,
        isLastChunk: chunkIndex === totalChunks - 1,
        data: base64Chunk,
        directory
      };

      // 发送到原生
      await FileSaver.sendChunk({ chunkData });

      // 延迟
      await new Promise(resolve => setTimeout(resolve, SEND_DELAY));
    }
  }

  /**
   * ArrayBuffer 转 Base64
   */
  private static arrayBufferToBase64(buffer: ArrayBuffer): string {
    const uint8Array = new Uint8Array(buffer);
    let binary = '';
    for (let i = 0; i < uint8Array.length; i++) {
      binary += String.fromCharCode(uint8Array[i]);
    }
    return btoa(binary);
  }
}