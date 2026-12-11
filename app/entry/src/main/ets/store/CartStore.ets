import { Dish } from '../model/Dish';

/**
 * ============================================================
 * 【B 负责的购物车接口】—— A 侧只按这个签名调用
 * ============================================================
 * 与 B 约定的调用方式（B 的 PR 说明第四节给的示例）：
 *   const r = CartStore.add(dish, 1);
 *   r === 'window-conflict'  -> 弹窗「是否清空并加入」
 *   确认后                    -> CartStore.replaceWindow(dish, 1)
 *
 * 本文件是**接口桩**：B 的 store/CartStore.ets 合入后直接覆盖它即可，
 * 只要方法签名和返回字面量不变，A 的页面对话框逻辑不用改。
 * 桩实现放在内存里，只保证 A 能独立运行和录屏，不做持久化。
 * ============================================================
 */

export type CartAddResult = 'ok' | 'window-conflict';

export interface CartItem {
  stallId: string;
  dishId: string;
  name: string;
  unitPriceFen: number;
  quantity: number;
}

export class CartStore {
  private static items: CartItem[] = [];

  /**
   * 加菜。购物车按窗口结算：已有其他窗口的菜时返回 'window-conflict'，
   * 由界面决定是否清空（调用 replaceWindow）。
   */
  static add(dish: Dish, quantity: number): CartAddResult {
    if (!dish.available || quantity <= 0) {
      return 'ok';
    }
    if (CartStore.items.length > 0 && CartStore.items[0].stallId !== dish.stallId) {
      return 'window-conflict';
    }
    CartStore.append(dish, quantity);
    return 'ok';
  }

  /** 清空当前窗口的购物车并加入这道菜（用户确认「清空并加入」后调用） */
  static replaceWindow(dish: Dish, quantity: number): void {
    CartStore.items = [];
    CartStore.append(dish, quantity);
  }

  /** 当前窗口购物车总件数，用于角标 */
  static count(): number {
    let total: number = 0;
    for (let i = 0; i < CartStore.items.length; i++) {
      total = total + CartStore.items[i].quantity;
    }
    return total;
  }

  /** 当前购物车所属窗口，没有菜时为空串 */
  static stallId(): string {
    return CartStore.items.length > 0 ? CartStore.items[0].stallId : '';
  }

  private static append(dish: Dish, quantity: number): void {
    for (let i = 0; i < CartStore.items.length; i++) {
      if (CartStore.items[i].dishId === dish.id) {
        CartStore.items[i].quantity = CartStore.items[i].quantity + quantity;
        return;
      }
    }
    CartStore.items.push({
      stallId: dish.stallId,
      dishId: dish.id,
      name: dish.name,
      unitPriceFen: dish.priceFen,
      quantity: quantity
    });
  }
}
