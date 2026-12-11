import { Dish } from '../model/Menu';

/**
 * A → B 的唯一交接点：加购
 *
 * B 负责购物车（store/cart、持久化、结算），A 只负责把「用户点了哪道菜、点了几个」交给它。
 * 为了 A 能独立跑通并录屏，这里先给一份最小的桩实现：只累加件数，不落盘。
 * B 合并时替换 cartService 即可，A 的页面代码不需要改动；
 * 若签名需要调整，请先在 PR 里同步，双方确认后再改。
 */

export interface CartLine {
  stallId: string;
  dishId: string;
  name: string;
  unitPriceFen: number;
  quantity: number;
}

export interface CartService {
  /** 加菜，返回加完后的购物车总件数（用于角标） */
  add(dish: Dish, quantity: number): number;
  /** 当前购物车总件数 */
  totalQuantity(): number;
}

class StubCartService implements CartService {
  private lines: CartLine[] = [];

  add(dish: Dish, quantity: number): number {
    if (!dish.available || quantity <= 0) {
      return this.totalQuantity();
    }
    let hit: CartLine | undefined = undefined;
    for (let i = 0; i < this.lines.length; i++) {
      if (this.lines[i].dishId === dish.id) {
        hit = this.lines[i];
        break;
      }
    }
    if (hit) {
      hit.quantity = hit.quantity + quantity;
    } else {
      this.lines.push({
        stallId: dish.stallId,
        dishId: dish.id,
        name: dish.name,
        unitPriceFen: dish.priceFen,
        quantity: quantity
      });
    }
    return this.totalQuantity();
  }

  totalQuantity(): number {
    let total: number = 0;
    for (let i = 0; i < this.lines.length; i++) {
      total = total + this.lines[i].quantity;
    }
    return total;
  }
}

export const cartService: CartService = new StubCartService();

/** 页面里一行调用，便于将来整体替换实现 */
export function addToCart(dish: Dish, quantity: number): number {
  return cartService.add(dish, quantity);
}
