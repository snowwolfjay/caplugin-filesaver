import { Plugin, PluginCallback, PluginResultData } from '@capacitor/core';

export interface FileSaverPlugin {
   /**
   * 发送文件块到原生
   */
  sendChunk(options: SendChunkOptions): Promise<void>;
  
  /**
   * 清理旧文件资源
   */
  cleanup(options: CleanupOptions): Promise<void>;
}
export interface SendChunkOptions {
  /** 文件块元信息和数据 */
  chunkData: ChunkData;
}

export interface CleanupOptions {
  /** 要清理的文件名 */
  fileName: string;
}

export interface ChunkData {
  /** 文件名 */
  fileName: string;
  /** 块索引 */
  chunkIndex: number;
  /** 总块数 */
  totalChunks: number;
  /** 当前块大小 */
  chunkSize: number;
  /** 文件总大小 */
  fileSize: number;
  /** 是否为最后一块 */
  isLastChunk: boolean;
  /** Base64 编码的块数据 */
  data: string;
  /** 保存目录（Capacitor 支持的目录类型） */
  directory: string;
}