/**
 * 菜单模块数据模型（A）
 *
 * 字段严格对齐 docs/api.md：
 *   GET /stalls                      -> Stall[]  { id, name }
 *   GET /stalls/{stallId}/dishes     -> Dish[]   { id, stallId, name, category, priceFen, available }
 *
 * 金额一律为整数分（priceFen），时间与订单字段见 model/Order.ets。
 */
export interface Stall {
  id: string;
  name: string;
}

export interface Dish {
  id: string;
  stallId: string;
  name: string;
  category: string;
  priceFen: number;
  available: boolean;
}

/** 分类栏的“全部”选项，页面与过滤函数共用同一个常量，避免各处硬编码中文字符串 */
export const ALL_CATEGORY: string = '全部';

/** 从菜品里抽取分类，保持接口返回顺序，首项固定为“全部” */
export function dishCategories(dishes: Dish[]): string[] {
  const result: string[] = [ALL_CATEGORY];
  for (let i = 0; i < dishes.length; i++) {
    const category: string = dishes[i].category;
    if (result.indexOf(category) < 0) {
      result.push(category);
    }
  }
  return result;
}

/**
 * 分类 + 关键词过滤：
 *   分类为“全部”时不限分类；关键词同时匹配菜名与分类名，忽略大小写和首尾空格。
 *   纯函数，便于单元测试（见 README 测试用例 2/3）。
 */
export function filterDishes(dishes: Dish[], category: string, keyword: string): Dish[] {
  const key: string = keyword.trim().toLowerCase();
  const result: Dish[] = [];
  for (let i = 0; i < dishes.length; i++) {
    const dish: Dish = dishes[i];
    const categoryHit: boolean = category === ALL_CATEGORY || dish.category === category;
    const keywordHit: boolean = key.length === 0
      || dish.name.toLowerCase().indexOf(key) >= 0
      || dish.category.toLowerCase().indexOf(key) >= 0;
    if (categoryHit && keywordHit) {
      result.push(dish);
    }
  }
  return result;
}

/** 某分类下可售菜品数量，用于分类栏角标 */
export function availableCount(dishes: Dish[], category: string): number {
  let count: number = 0;
  for (let i = 0; i < dishes.length; i++) {
    if ((category === ALL_CATEGORY || dishes[i].category === category) && dishes[i].available) {
      count++;
    }
  }
  return count;
}
