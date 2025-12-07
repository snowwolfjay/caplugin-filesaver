import { WebPlugin } from '@capacitor/core';

import type { FileSaverPlugin } from './definitions';

export class FileSaverWeb extends WebPlugin implements FileSaverPlugin {

  async sendChunk(options: any): Promise<void> {
    // Web 端仅作占位，实际逻辑在原生端
    console.log('Web 端不支持文件传输，仅用于原生端');
  }

  async cleanup(options: any): Promise<void> {
    console.log('Web 端清理文件');
  }
}
const FileTransfer = new FileSaverWeb();
export { FileTransfer };
