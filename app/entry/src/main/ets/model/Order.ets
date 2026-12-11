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
