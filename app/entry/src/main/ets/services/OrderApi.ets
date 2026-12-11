import { http } from '@kit.NetworkKit';
import { Order, OrderDraft, OrderStatus } from '../model/Order';

interface ApiFailure {
  message?: string;
}

interface StatusChange {
  stallId: string;
  status: OrderStatus;
}

export const DEMO_STUDENT_ID = 'student-demo';
export const DEMO_STALL_ID = 'stall-1';
export const API_BASE_URL = 'http://10.0.2.2:8787/api/v1';

async function request<T>(path: string, method: http.RequestMethod, body?: string): Promise<T> {
  const client = http.createHttp();
  try {
    const result = await client.request(API_BASE_URL + path, {
      method,
      header: { 'Content-Type': 'application/json' },
      extraData: body,
      connectTimeout: 5000,
      readTimeout: 5000,
      expectDataType: http.HttpDataType.STRING
    });
    const payload = result.result as string;
    if (result.responseCode < 200 || result.responseCode >= 300) {
      const failure = JSON.parse(payload) as ApiFailure;
      throw new Error(failure.message ?? '订单服务暂不可用');
    }
    return JSON.parse(payload) as T;
  } finally {
    client.destroy();
  }
}

export function listStudentOrders(studentId: string): Promise<Order[]> {
  return request<Order[]>('/orders?studentId=' + encodeURIComponent(studentId), http.RequestMethod.GET);
}

export function listStallOrders(stallId: string): Promise<Order[]> {
  return request<Order[]>('/orders?stallId=' + encodeURIComponent(stallId), http.RequestMethod.GET);
}

export function getOrder(orderId: string): Promise<Order> {
  return request<Order>('/orders/' + encodeURIComponent(orderId), http.RequestMethod.GET);
}

export function submitOrder(draft: OrderDraft): Promise<Order> {
  return request<Order>('/orders', http.RequestMethod.POST, JSON.stringify(draft));
}

export function setOrderStatus(orderId: string, stallId: string, status: OrderStatus): Promise<Order> {
  const change: StatusChange = { stallId, status };
  return request<Order>('/orders/' + encodeURIComponent(orderId) + '/status',
    http.RequestMethod.PATCH, JSON.stringify(change));
}
