# 校园食堂外卖点餐

移动应用开发实践期末项目。客户端使用 HarmonyOS、ArkTS 和 ArkUI，在同一个 App 内演示学生点餐和食堂窗口接单。

演示流程为选窗口与菜品 → 加购 → 确认订单与模拟支付 → 窗口接单、出餐 → 学生查看进度 → 完成交付。

- [四人分工和 Git 协作](docs/development.md)
- [数据结构与 HTTP 接口约定](docs/api.md)
- [联调与答辩验收](docs/acceptance.md)

订单模块已包含学生订单界面和可运行的模拟服务。组员可按接口示例并行接入各自模块。

## 订单模块联调

在仓库根目录运行 `node mock-server/server.mjs`。服务默认监听 `127.0.0.1:8787`，订单保存到 `mock-server/data/orders.json`。可用 `ORDER_DATA_FILE` 指定一份独立演示数据文件。跨设备联调时，在可信开发网络内设置 `HOST=0.0.0.0`，并将 `app/entry/src/main/ets/services/OrderApi.ets` 中的 `API_BASE_URL` 改成设备可访问的地址。默认值采用模拟器宿主机地址 `10.0.2.2`，以实际网络为准。

把 DevEco 项目放在纯英文路径，打开 `app/`。学生端打开后会查询 `student-demo` 的订单。菜单、购物车和商家界面由对应成员继续接入。B 可调用 `submitOrder`，D 可调用 `listStallOrders` 和 `setOrderStatus`。支付与身份使用演示数据，服务只用于本地课程联调。

还没接购物车时，可在宿主机终端建立一笔自取订单，再刷新学生订单页：

```sh
curl -fsS http://127.0.0.1:8787/api/v1/orders \
  -H 'Content-Type: application/json' \
  -d '{"requestId":"order-demo-001","studentId":"student-demo","stallId":"stall-1","fulfillment":"pickup","items":[{"dishId":"dish-1","quantity":1}]}'
```
