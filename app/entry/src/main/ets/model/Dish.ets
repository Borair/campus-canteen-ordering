// 菜品模型，字段严格对齐 docs/api.md 中 GET /stalls/{stallId}/dishes 的返回结构。
// 若 A 在 feat/menu 中已定义同名模型，删掉本文件并改为 import A 的定义即可。
export interface Dish {
  id: string;
  stallId: string;
  name: string;
  category: string;
  priceFen: number;
  available: boolean;
}
