import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AddResult, CartLine, cartCount, cartTotalFen } from '../model/Cart';
import { Dish } from '../model/Dish';

const TAG: string = 'CartStore';
const STORE_NAME: string = 'canteen_cart';
const KEY_LINES: string = 'cart_lines';

// AppStorage 的键名集中在这里，页面统一引用，避免手写字符串写错
export const K_LINES: string = 'cartLines';
export const K_COUNT: string = 'cartCount';
export const K_TOTAL: string = 'cartTotalFen';
export const K_STALL: string = 'cartStallId';

/**
 * 兼容 A 的 CartBridge 引用的类型名（见 store/CartBridge.ets）。
 * A 侧只判断 'window-conflict'，其余值按成功处理，所以多一个 'unavailable'
 * 不会破坏他的分支逻辑。
 */
export type CartAddResult = AddResult;

/**
 * 购物车共享状态。
 *
 * 三个约束：
 * 1. 购物车按窗口结算，一个订单只能来自同一个 stallId；
 * 2. 任何修改都整体替换 AppStorage 里的数组，不原地改对象属性
 *    （ArkUI V1 对数组内对象属性的变化观察不可靠）；
 * 3. 每次修改都写 Preferences 并 flush，保证杀进程重开还在。
 */
export class CartStore {
  private static prefs: preferences.Preferences | null = null;

  /** 由 EntryAbility.onCreate 调用，读取上次退出时的购物车 */
  static async init(context: common.Context): Promise<void> {
    try {
      CartStore.prefs = await preferences.getPreferences(context, STORE_NAME);
      const raw: preferences.ValueType = await CartStore.prefs.get(KEY_LINES, '[]');
      const text: string = typeof raw === 'string' ? raw : '[]';
      const lines: CartLine[] = CartStore.parse(text);
      CartStore.publish(lines);
      hilog.info(0x0000, TAG, '购物车已恢复，共 %{public}d 条', lines.length);
    } catch (err) {
      hilog.error(0x0000, TAG, '购物车初始化失败：%{public}s', JSON.stringify(err));
      CartStore.publish([]);
    }
  }

  /** 防御性解析：本地文件可能被外部改坏，解析失败就当空购物车 */
  private static parse(text: string): CartLine[] {
    try {
      const arr = JSON.parse(text) as CartLine[];
      if (!Array.isArray(arr)) {
        return [];
      }
      return arr.filter((it: CartLine) => it.dishId !== undefined && it.dishId.length > 0 && it.quantity > 0);
    } catch (err) {
      hilog.error(0x0000, TAG, '购物车数据损坏，已重置：%{public}s', JSON.stringify(err));
      return [];
    }
  }

  /** 把最新数组一次性推给 AppStorage，页面靠 @StorageLink 自动刷新 */
  private static publish(lines: CartLine[]): void {
    AppStorage.setOrCreate<CartLine[]>(K_LINES, lines);
    AppStorage.setOrCreate<number>(K_COUNT, cartCount(lines));
    AppStorage.setOrCreate<number>(K_TOTAL, cartTotalFen(lines));
    AppStorage.setOrCreate<string>(K_STALL, lines.length > 0 ? lines[0].stallId : '');
  }

  /** 落盘。支付成功清空购物车后必须再调一次，否则重开 App 旧数据会回来 */
  static async persist(): Promise<void> {
    if (CartStore.prefs === null) {
      return;
    }
    try {
      const lines: CartLine[] = CartStore.lines();
      await CartStore.prefs.put(KEY_LINES, JSON.stringify(lines));
      await CartStore.prefs.flush();
    } catch (err) {
      hilog.error(0x0000, TAG, '购物车保存失败：%{public}s', JSON.stringify(err));
    }
  }

  static lines(): CartLine[] {
    const value = AppStorage.get<CartLine[]>(K_LINES);
    return value === undefined ? [] : value;
  }

  static stallId(): string {
    const lines: CartLine[] = CartStore.lines();
    return lines.length > 0 ? lines[0].stallId : '';
  }

  static totalFen(): number {
    return cartTotalFen(CartStore.lines());
  }

  static count(): number {
    return cartCount(CartStore.lines());
  }

  /** 统一出口：先发布再落盘 */
  private static commit(next: CartLine[]): void {
    CartStore.publish(next);
    CartStore.persist();
  }

  /**
   * 加入购物车。
   * 返回 'window-conflict' 表示购物车里已有其他窗口的菜，
   * 由调用方弹窗询问，确认后调 replaceWindow 清空再加入。
   */
  static add(dish: Dish, quantity: number = 1): AddResult {
    if (!dish.available) {
      return 'unavailable';
    }
    const lines: CartLine[] = CartStore.lines();
    if (lines.length > 0 && lines[0].stallId !== dish.stallId) {
      return 'window-conflict';
    }
    let hit: boolean = false;
    const next: CartLine[] = lines.map((it: CartLine): CartLine => {
      if (it.dishId === dish.id) {
        hit = true;
        const merged: CartLine = {
          dishId: it.dishId,
          stallId: it.stallId,
          name: it.name,
          priceFen: it.priceFen,
          quantity: it.quantity + quantity
        };
        return merged;
      }
      return it;
    });
    if (!hit) {
      const line: CartLine = {
        dishId: dish.id,
        stallId: dish.stallId,
        name: dish.name,
        priceFen: dish.priceFen,
        quantity: quantity
      };
      next.push(line);
    }
    CartStore.commit(next);
    return 'ok';
  }

  /** 跨窗口冲突时：清空原购物车，只放这一道菜 */
  static replaceWindow(dish: Dish, quantity: number = 1): void {
    const line: CartLine = {
      dishId: dish.id,
      stallId: dish.stallId,
      name: dish.name,
      priceFen: dish.priceFen,
      quantity: quantity
    };
    CartStore.commit([line]);
  }

  /** 直接改数量，减到 0 视为删除 */
  static setQuantity(dishId: string, quantity: number): void {
    if (quantity <= 0) {
      CartStore.remove(dishId);
      return;
    }
    const next: CartLine[] = CartStore.lines().map((it: CartLine): CartLine => {
      if (it.dishId === dishId) {
        const updated: CartLine = {
          dishId: it.dishId,
          stallId: it.stallId,
          name: it.name,
          priceFen: it.priceFen,
          quantity: quantity
        };
        return updated;
      }
      return it;
    });
    CartStore.commit(next);
  }

  static remove(dishId: string): void {
    const next: CartLine[] = CartStore.lines().filter((it: CartLine) => it.dishId !== dishId);
    CartStore.commit(next);
  }

  /** 清空。支付成功后必须调用，并等 persist 落盘完成再跳转 */
  static clear(): void {
    CartStore.commit([]);
  }
}
