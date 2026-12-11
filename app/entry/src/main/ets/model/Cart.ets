/**
 * 【购物车的数据模型 + 纯计算函数】
 * 这一层只定义"数据长什么样"和"怎么算"，不含任何 UI、不碰存储，
 * 所以谁都能引用：菜单页、购物车页、结算页、CartStore。
 */

/**
 * 购物车里的一行，对应一道菜。
 * 字段说明：
 *   dishId   - 菜品 ID，A 的菜单里 dish.id，服务端就认这个
 *   stallId  - 窗口 ID，用来做"按窗口结算"的约束
 *   name     - 菜名，下单时带出去，订单详情要显示
 *   priceFen - 单价，单位是【分】不是元（1200 = ¥12.00）
 *   quantity - 数量
 *
 * 为什么冗余存 name/priceFen 而不是只存 dishId：
 *   加购那一刻把菜名和价格快照下来，之后菜单改价也不影响购物车，
 *   而且下单时不用再回头查菜单，直接能拼出订单明细。
 */
export interface CartLine {
  dishId: string;
  stallId: string;
  name: string;
  priceFen: number;
  quantity: number;
}

/**
 * 加购结果，三种取值：
 *   ok             - 加成功了
 *   window-conflict- 购物车里有别的窗口的菜（要弹窗确认清空）
 *   unavailable    - 菜品售罄
 * 为什么不用 boolean：调用方需要知道"为什么没加上"才能给准确提示。
 */
export type AddResult = 'ok' | 'window-conflict' | 'unavailable';

/** 总件数：把每行的 quantity 加起来（不是行数！） */
export function cartCount(lines: CartLine[]): number {
  let n = 0;
  for (const line of lines) {
    n += line.quantity;
  }
  return n;
}

/**
 * 总金额（分）：单价 × 数量 再累加。
 * 全项目金额一律用整数分，只有显示时才除以 100，避免 0.1+0.2 这种浮点误差。
 */
export function cartTotalFen(lines: CartLine[]): number {
  let total = 0;
  for (const line of lines) {
    total += line.priceFen * line.quantity;
  }
  return total;
}

/** 单行小计（分）。抽成函数避免购物车页和结算页各写一遍乘法 */
export function lineSubtotalFen(line: CartLine): number {
  return line.priceFen * line.quantity;
}
