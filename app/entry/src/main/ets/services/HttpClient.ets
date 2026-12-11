import { http } from '@kit.NetworkKit';
// 服务地址只维护一份：沿用 OrderApi 里的 API_BASE_URL，联调改一个地方即可
import { API_BASE_URL } from './OrderApi';

interface ApiFailure {
  code?: string;
  message?: string;
}

/**
 * 公共 GET 请求封装（A 模块新增，B/C 可复用）
 * - 统一 baseURL、超时和 JSON 解析
 * - 非 2xx 时优先取服务端 { code, message } 里的 message 作为可直接展示的文案
 */
export async function getJson<T>(path: string): Promise<T> {
  const client = http.createHttp();
  try {
    const result = await client.request(API_BASE_URL + path, {
      method: http.RequestMethod.GET,
      header: { 'Content-Type': 'application/json' },
      connectTimeout: 5000,
      readTimeout: 5000,
      expectDataType: http.HttpDataType.STRING
    });
    const payload = result.result as string;
    if (result.responseCode < 200 || result.responseCode >= 300) {
      let message: string = '服务返回错误（' + result.responseCode + '）';
      try {
        const failure = JSON.parse(payload) as ApiFailure;
        if (failure.message) {
          message = failure.message;
        }
      } catch {
        // 响应体不是 JSON 时保留默认文案
      }
      throw new Error(message);
    }
    return JSON.parse(payload) as T;
  } finally {
    client.destroy();
  }
}
