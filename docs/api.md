# HTTP 接口与数据约定

客户端使用 HTTP JSON 请求，基础路径为 `/api/v1`。ID 使用字符串，金额使用整数分，时间使用 ISO 8601。订单明细保留下单时的菜名、单价和数量，由服务端按菜单计算总额。

| 场景 | 方法和路径 | 请求或响应 |
| --- | --- | --- |
| 窗口列表 | `GET /stalls` | 返回窗口数组，每项包含 `id, name` |
| 窗口菜单 | `GET /stalls/{stallId}/dishes` | 返回菜品数组，每项包含 `id, stallId, name, category, priceFen, available` |
| 创建订单 | `POST /orders` | 收到下单请求后返回 201 和完整订单 |
| 查询订单 | `GET /orders?studentId=student-demo` 或 `GET /orders?stallId=stall-1` | 分别用于学生订单或商家列表 |
| 订单详情 | `GET /orders/{orderId}` | 返回完整订单 |
| 推进订单 | `PATCH /orders/{orderId}/status` | 提交 `stallId, status`，返回更新后的订单 |

下单请求示例

```json
{
  "requestId": "demo-request-001",
  "studentId": "student-demo",
  "stallId": "stall-1",
  "fulfillment": "pickup",
  "note": "少辣",
  "items": [{"dishId": "dish-1", "quantity": 1}]
}
```

配送使用 `fulfillment: "delivery"` 并提供 `dropoff`。同一次下单重试复用 `requestId`，避免重复建单。新订单状态为 `pending`。订单响应包含 `id, studentId, stallId, fulfillment, status, totalFen, items, createdAt, updatedAt`，以及存在时的 `note, dropoff`。响应中的明细包含 `dishId, name, unitPriceFen, quantity`。

| 状态 | 显示 | 可进入 |
| --- | --- | --- |
| `pending` | 待接单 | `preparing` |
| `preparing` | 制作中 | 自取进入 `ready`，配送进入 `delivering` |
| `ready` | 待取餐 | `completed` |
| `delivering` | 配送中 | `completed` |
| `completed` | 已完成 | 终态 |

服务端校验菜品可售、所属窗口、正整数数量和状态转换。错误返回 `{"code":"INVALID_STATUS","message":"当前订单无法执行此操作"}`，参数错误用 400，资源不存在用 404，状态冲突或菜品停售用 409。重复提交同一目标状态可以返回当前订单。

创建订单的响应示例（HTTP 201）

```json
{
  "id": "order-001",
  "studentId": "student-demo",
  "stallId": "stall-1",
  "fulfillment": "pickup",
  "status": "pending",
  "note": "少辣",
  "totalFen": 1200,
  "items": [{"dishId": "dish-1", "name": "鸡腿饭", "unitPriceFen": 1200, "quantity": 1}],
  "createdAt": "2026-12-11T04:00:00Z",
  "updatedAt": "2026-12-11T04:00:00Z"
}
```
