import { Stall } from '../model/Menu';
import { Dish } from '../model/Dish';
import { getJson } from './HttpClient';

/**
 * 菜单接口（A 负责的服务实现，B/C/D 只读调用）
 *   GET /api/v1/stalls                  窗口列表
 *   GET /api/v1/stalls/{stallId}/dishes 某窗口的全部菜品
 * 失败时抛出 Error，message 可直接展示；页面负责“失败 + 重试”交互。
 */

export function listStalls(): Promise<Stall[]> {
  return getJson<Stall[]>('/stalls');
}

export function listStallDishes(stallId: string): Promise<Dish[]> {
  return getJson<Dish[]>('/stalls/' + encodeURIComponent(stallId) + '/dishes');
}
