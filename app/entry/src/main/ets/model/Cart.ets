// 购物车模型。购物车按窗口结算：一个订单只能来自同一个 stallId。
export interface CartLine {
  dishId: string;
  stallId: string;
  name: string;
  priceFen: number;
  quantity: number;
}

// 加入购物车的结果，调用方据此决定是否弹「清空并加入」确认框
export type AddResult = 'ok' | 'window-conflict' | 'unavailable';

export function cartCount(lines: CartLine[]): number {
  let n = 0;
  for (const line of lines) {
    n += line.quantity;
  }
  return n;
}

export function cartTotalFen(lines: CartLine[]): number {
  let total = 0;
  for (const line of lines) {
    total += line.priceFen * line.quantity;
  }
  return total;
}

// 单行小计，避免页面各处重复写乘法
export function lineSubtotalFen(line: CartLine): number {
  return line.priceFen * line.quantity;
}
