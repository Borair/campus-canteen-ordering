# 联调验收记录（D：商家接单与出餐）

验收人：D ｜ 日期：2026-12-11 ｜ 环境：DevEco Studio 模拟器 + 本地模拟服务（`mock-server/server.mjs`）

## 验收结论

在同一个模拟器内，从菜单现场点出新订单并完成商家端全处理，学生端逐步核对状态，**自取与配送两条链路全部通过**，A（菜单加购）、B（购物车结算）、C（学生订单）与 D（商家处理）的交接点全部验证一致。

## 流程一：食堂自取（订单号 `266f9e6a-5dbc-417b-acf9-47f43aa516a9`）

| 步骤 | 操作 | 预期状态 | 截图 |
|---|---|---|---|
| 1 | 菜单加购 → 购物车 → 模拟支付 | 下单成功 | [pickup-01-order-success.png](pickup-01-order-success.png) |
| 2 | 学生端「我的订单」刷新 | 待接单 | [pickup-02-student-pending.png](pickup-02-student-pending.png) |
| 3 | 商家端接单 | 制作中（按钮变「出餐」） | [pickup-03-merchant-preparing.png](pickup-03-merchant-preparing.png) |
| 4 | 学生端刷新核对 | 制作中 | [pickup-04-student-preparing.png](pickup-04-student-preparing.png) |
| 5 | 商家端出餐 | 待取餐（按钮变「确认取餐」） | [pickup-05-merchant-ready.png](pickup-05-merchant-ready.png) |
| 6 | 学生端刷新核对 | 待取餐 | [pickup-06-student-ready.png](pickup-06-student-ready.png) |
| 7 | 商家端确认取餐 | 已完成（操作按钮消失） | [pickup-07-merchant-completed.png](pickup-07-merchant-completed.png) |
| 8 | 学生端刷新核对 | 已完成 | [pickup-08-student-completed.png](pickup-08-student-completed.png) |

## 流程二：校园配送（订单号 `6748970d-f8be-42c2-be26-9cbaca7ec72d`，配送至 9 号楼 101）

| 步骤 | 操作 | 预期状态 | 截图 |
|---|---|---|---|
| 1 | 菜单加购 → 购物车 → 选配送、填地点 → 模拟支付 | 下单成功 | [delivery-01-order-success.png](delivery-01-order-success.png) |
| 2 | 学生端「我的订单」刷新 | 待接单 | [delivery-02-student-pending.png](delivery-02-student-pending.png) |
| 3 | 商家端接单 | 制作中（卡片显示配送地点） | [delivery-03-merchant-preparing.png](delivery-03-merchant-preparing.png) |
| 4 | 学生端刷新核对 | 制作中 | [delivery-04-student-preparing.png](delivery-04-student-preparing.png) |
| 5 | 商家端出餐 | 配送中（按钮变「确认送达」） | [delivery-05-merchant-delivering.png](delivery-05-merchant-delivering.png) |
| 6 | 学生端刷新核对 | 配送中 | [delivery-06-student-delivering.png](delivery-06-student-delivering.png) |
| 7 | 商家端确认送达 | 已完成 | [delivery-07-merchant-completed.png](delivery-07-merchant-completed.png) |
| 8 | 学生端刷新核对 | 已完成 | [delivery-08-student-completed.png](delivery-08-student-completed.png) |

## 核对要点

- 每个状态推进后，学生端与商家端显示一致，无延迟错乱
- 自取出餐后流转为「待取餐」，配送出餐后流转为「配送中」，与状态机规则一致
- 订单完成后商家端不再显示操作按钮，计数（待接单角标、Tab 数量）同步更新
- 商家端处理过程中刷新按钮角标与待接单 Tab 计数联动正确
