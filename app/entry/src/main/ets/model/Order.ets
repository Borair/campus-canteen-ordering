export type Fulfillment = 'pickup' | 'delivery';
export type OrderStatus = 'pending' | 'preparing' | 'ready' | 'delivering' | 'completed';

export interface OrderLine {
  dishId: string;
  name: string;
  unitPriceFen: number;
  quantity: number;
}

export interface OrderDraftLine {
  dishId: string;
  quantity: number;
}

export interface OrderDraft {
  requestId: string;
  studentId: string;
  stallId: string;
  fulfillment: Fulfillment;
  note?: string;
  dropoff?: string;
  items: OrderDraftLine[];
}

export interface Order {
  id: string;
  studentId: string;
  stallId: string;
  fulfillment: Fulfillment;
  status: OrderStatus;
  totalFen: number;
  items: OrderLine[];
  createdAt: string;
  updatedAt: string;
  note?: string;
  dropoff?: string;
}

export function statusLabel(status: OrderStatus): string {
  switch (status) {
    case 'pending': return '待接单';
    case 'preparing': return '制作中';
    case 'ready': return '待取餐';
    case 'delivering': return '配送中';
    case 'completed': return '已完成';
    default: return '状态未知';
  }
}

export function yuan(fen: number): string {
  return '¥' + (fen / 100).toFixed(2);
}

// 商家端状态推进：返回该订单下一步合法状态，已完成订单返回 undefined
export function nextStatus(order: Order): OrderStatus | undefined {
  switch (order.status) {
    case 'pending': return 'preparing';
    case 'preparing': return order.fulfillment === 'pickup' ? 'ready' : 'delivering';
    case 'ready':
    case 'delivering': return 'completed';
    default: return undefined;
  }
}

// 商家端操作按钮文案，与 nextStatus 一一对应
export function actionLabel(order: Order): string {
  switch (order.status) {
    case 'pending': return '接单';
    case 'preparing': return '出餐';
    case 'ready': return '确认取餐';
    case 'delivering': return '确认送达';
    default: return '';
  }
}
