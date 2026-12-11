/**
 * 菜品模型（全组共用，按 docs/api.md 的字段建，勿改字段名）
 *   GET /api/v1/stalls/{stallId}/dishes 返回的每一项
 *
 * 出处：与 B 的 `model/Dish.ets` 合并保留一份，别各建一套。
 * 金额单位：分（priceFen）。
 */
export interface Dish {
  id: string;
  stallId: string;
  name: string;
  category: string;
  priceFen: number;
  available: boolean;
}
