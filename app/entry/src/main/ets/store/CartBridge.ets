import { Dish } from '../model/Dish';
import { CartAddResult, CartStore } from './CartStore';

/**
 * A 侧对购物车的唯一入口（薄封装，避免页面里散落 CartStore 调用）
 *
 * 真正的实现在 store/CartStore.ets，由 B 提供。这里只做转发：
 *   addToCart(dish, 1)      -> 'ok' | 'window-conflict'
 *   replaceWindow(dish, 1)  -> 用户确认「清空并加入」后调用
 *   cartCount()             -> 角标件数
 * 接口变更只改这三个函数，StallMenu 不用动。
 */

export function addToCart(dish: Dish, quantity: number): CartAddResult {
  return CartStore.add(dish, quantity);
}

export function replaceWindow(dish: Dish, quantity: number): void {
  CartStore.replaceWindow(dish, quantity);
}

export function cartCount(): number {
  return CartStore.count();
}
