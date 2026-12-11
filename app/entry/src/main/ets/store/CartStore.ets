// ============================================================
// 文件的四个依赖，答辩要能说清各自干什么：
//   AbilityKit  - 拿应用上下文 context，Preferences 要用它定位存储目录
//   ArkData     - Preferences API，负责把购物车写到本地文件（持久化）
//   PerformanceAnalysisKit - hilog，打日志，实测取证靠它
//   ../model/Cart - 购物车的数据模型和 count/total 计算函数（我自己写的）
//   ../model/Dish - 菜品模型，是 A 定义、全组共用的，加购时要把 Dish 转成 CartLine
// ============================================================
import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AddResult, CartLine, cartCount, cartTotalFen } from '../model/Cart';
import { Dish } from '../model/Dish';

const TAG: string = 'CartStore';
// Preferences 实例的名字，相当于本地存储的一个"分区"
const STORE_NAME: string = 'canteen_cart';
// 在这个分区里，购物车数组实际存的键名（值是 JSON 字符串）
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
 * 【本模块最核心的类】购物车共享状态 —— 全 App 只有这一份数据。
 *
 * 为什么做成 static 类而不是 @Observed 对象？
 *   因为购物车要被三个地方同时用到：A 的菜单页加购、我的购物车页、结算页。
 *   static 类 + AppStorage 是最简单可靠的全局共享方式，谁改了大家都能看到。
 *
 * 三条设计约束（答辩时按这三条讲，逻辑就清楚了）：
 *   1. 按窗口结算：一个订单只能来自同一个 stallId。加别的窗口的菜要先清空。
 *   2. 整体替换数组：改数量时生成新数组再 set 回去，不写 this.arr[i].count++。
 *      原因：ArkUI V1 对"数组内对象的属性变化"观察不可靠，界面可能不刷新。
 *      这是我踩过的真实 bug——合计变了但那一行还显示旧数量。
 *   3. 改完就落盘：每次变更都写 Preferences 并 flush，
 *      保证"退出重开/强杀进程"后购物车还在。
 *
 * 对应任务书的三大模块：状态管理（AppStorage）+ 数据持久化（Preferences）
 *                    + 跨页面数据共享（A 的菜单 → 我的购物车）。
 */
export class CartStore {
  // Preferences 实例。静态持有，整个 App 生命周期只初始化一次。
  private static prefs: preferences.Preferences | null = null;

  /**
   * 启动时恢复购物车。【调用点】EntryAbility.onCreate。
   * 流程：拿到 Preferences → 读 cart_lines 键 → JSON 解析 → 发布到 AppStorage。
   * 为什么必须在这里做：否则页面 @StorageLink 读到的是空数组，重开就没了。
   */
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

  /**
   * 防御性解析本地数据。
   * 为什么要 try/catch：本地 JSON 可能被写坏（比如上次写到一半进程被杀），
   * 直接 JSON.parse 抛异常会让整个 App 启动失败。这里坏了就当空购物车，
   * 保证"数据损坏也不崩"，这是稳定性上的考量。
   * filter 再挡一道：丢掉没有 dishId 或数量 ≤0 的脏数据。
   */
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

  /**
   * 【状态管理的核心】把最新数组一次性发布到 AppStorage。
   * 一次发布 4 个键：数组本身 + 件数 + 总金额 + 所属窗口。
   * 为什么要冗余存 count/total：页面直接 @StorageLink('cartTotalFen') 就能显示，
   * 不用每个页面自己遍历数组求和，也避免各处算法不一致。
   * 为什么页面用 @StorageLink 能自动刷新：AppStorage 是全局响应式存储，
   * setOrCreate 一写，所有绑定了同名 key 的组件立刻重绘。
   */
  private static publish(lines: CartLine[]): void {
    AppStorage.setOrCreate<CartLine[]>(K_LINES, lines);
    AppStorage.setOrCreate<number>(K_COUNT, cartCount(lines));
    AppStorage.setOrCreate<number>(K_TOTAL, cartTotalFen(lines));
    AppStorage.setOrCreate<string>(K_STALL, lines.length > 0 ? lines[0].stallId : '');
  }

  /**
   * 【持久化模块的核心】把内存里的购物车写到本地文件。
   * put 只是改内存缓存，flush 才是真正落盘到磁盘——两步缺一不可。
   *
   * 最重要的一条规则：支付成功清空购物车后，必须再调一次 persist()。
   * 否则内存里空了、页面上也没了，但磁盘文件里还是旧的，
   * 强杀进程重开时购物车会"复活"。这是演示时最容易翻车的点，
   * 我在 ConfirmOrderPage 里专门 await 了它。
   */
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

  /** 从 AppStorage 读当前购物车数组，未初始化时给空数组兜底 */
  static lines(): CartLine[] {
    const value = AppStorage.get<CartLine[]>(K_LINES);
    return value === undefined ? [] : value;
  }

  /** 当前购物车属于哪个窗口（取第一道菜的 stallId）；按窗口结算要用 */
  static stallId(): string {
    const lines: CartLine[] = CartStore.lines();
    return lines.length > 0 ? lines[0].stallId : '';
  }

  /** 总金额（分）。金额全项目统一用整数分，避免浮点误差 */
  static totalFen(): number {
    return cartTotalFen(CartStore.lines());
  }

  /** 总件数。A 的菜单页角标用的就是这个方法（通过 CartBridge 转发） */
  static count(): number {
    return cartCount(CartStore.lines());
  }

  /**
   * 【所有写操作的总出口】先发布到 AppStorage，再落盘。
   * 为什么收口到一个方法：保证任何一次修改都不会漏掉 publish 或 persist，
   * add/remove/setQuantity/clear 全走这里，行为一致、好维护。
   */
  private static commit(next: CartLine[]): void {
    CartStore.publish(next);
    CartStore.persist();
  }

  /**
   * 【加购主逻辑】A 的菜单页点"加入购物车"最终就调到这里。
   *
   * 三段判断，答辩可以按顺序讲：
   *   1. 菜品售罄 → 返回 'unavailable'
   *   2. 购物车已有别的窗口的菜 → 返回 'window-conflict'，
   *      由 A 的页面弹窗问"是否清空并加入"，用户确认后调 replaceWindow。
   *      这是业务约束（一个订单只能一个窗口）落到状态设计上的体现。
   *   3. 正常情况 → 已存在这道菜就累加数量，不存在就新增一行。
   *
   * 返回值设计成三种结果而不是 boolean，是为了让调用方知道"为什么没加上"，
   * 才能给出准确的提示。这也是和 A 对齐接口时约定的。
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

  /**
   * 用户确认"清空并加入"后调用：丢掉原来那个窗口的所有菜，只放这一道。
   * 注意这里直接 commit([line])，是一次性整体替换，所以界面会立刻刷新。
   */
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

  /**
   * 购物车页的步进器（− n +）改数量时调这里。
   * 减到 0 就走 remove 删除这一行，避免出现数量为 0 的"幽灵条目"。
   * 同样用 map 生成新数组，不原地改——这是响应式刷新的关键。
   */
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

  /** 删除某一行，用 filter 生成新数组 */
  static remove(dishId: string): void {
    const next: CartLine[] = CartStore.lines().filter((it: CartLine) => it.dishId !== dishId);
    CartStore.commit(next);
  }

  /**
   * 清空购物车。支付成功后调用，提交空数组 = 清空。
   * 它内部会 commit，也就是已经落盘了；结算页每次改完还额外 await persist()
   * 是为了确保"落盘完成"这个时序发生在跳转之前，万无一失。
   */
  static clear(): void {
    CartStore.commit([]);
  }
}
