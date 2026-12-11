import { CartLine, lineSubtotalFen } from '../model/Cart';
import { Fulfillment, Order, OrderDraft, OrderDraftLine, yuan } from '../model/Order';
import { DEMO_STUDENT_ID, submitOrder } from '../services/OrderApi';
import { CartStore } from '../store/CartStore';

/**
 * 【确认订单页 + 模拟支付】B 模块的结算核心页面。
 *
 * 数据来源：购物车内容从 AppStorage 读（@StorageLink），
 * 页面自己的表单状态（取餐方式/地址/备注）用 @State 管。
 *
 * 这个页面演示了任务书里的三个模块：
 *   - 网络请求：调 C 写的 submitOrder()，把购物车转成订单发给服务端
 *   - 状态管理：submitting 控制按钮禁用，防止重复点击下单
 *   - 数据持久化：支付成功后清空购物车并落盘
 */
@Component
export struct ConfirmOrderPage {
  stack: NavPathStack = new NavPathStack();
  @StorageLink('cartLines') cartLines: CartLine[] = [];
  @StorageLink('cartTotalFen') totalFen: number = 0;
  @StorageLink('cartStallId') stallId: string = '';  // 下单要给服务端指明哪个窗口

  @State private fulfillment: Fulfillment = 'pickup';  // 取餐方式，默认自取
  @State private dropoff: string = '';   // 配送地址
  @State private note: string = '';      // 备注
  @State private submitting: boolean = false;  // 是否正在提交，防止连点
  @State private error: string = '';     // 错误信息，失败时页面显示

  /**
   * 同一笔下单的重试必须复用 requestId，服务端据此避免重复建单。
   * 页面创建时生成一次，重试按钮不会换新的。
   */
  private requestId: string = `req-${Date.now()}-${Math.floor(Math.random() * 10000)}`;

  private toast(msg: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: msg, duration: 1500 });
    } catch (err) {
      console.error(`ConfirmOrderPage toast 失败：${JSON.stringify(err)}`);
    }
  }

  /**
   * 【全流程最关键的方法】下单 + 模拟支付。
   * 按顺序答辩即可：校验 → 拼请求 → 发网络请求 → 清空落盘 → 通知首页 → 跳转。
   */
  private async submit(): Promise<void> {
    // 防连点：正在提交时直接返回，避免用户狂点建出多笔订单
    if (this.submitting) {
      return;
    }
    if (this.cartLines.length === 0) {
      this.toast('购物车为空，无法下单');
      return;
    }
    if (this.fulfillment === 'delivery' && this.dropoff.trim().length === 0) {
      this.toast('请填写配送地点');
      return;
    }

    this.submitting = true;
    this.error = '';
    try {
      // 把购物车行转换成服务端要的 OrderDraftLine：只留 dishId 和 quantity。
      // 服务端会按 dishId 自己查菜名和价格、算总额，客户端不传金额（防篡改）。
      const items: OrderDraftLine[] = this.cartLines.map((it: CartLine): OrderDraftLine => {
        const line: OrderDraftLine = { dishId: it.dishId, quantity: it.quantity };
        return line;
      });
      const draft: OrderDraft = {
        requestId: this.requestId,
        studentId: DEMO_STUDENT_ID,
        stallId: this.stallId,
        fulfillment: this.fulfillment,
        items: items
      };
      if (this.note.trim().length > 0) {
        draft.note = this.note.trim();
      }
      if (this.fulfillment === 'delivery') {
        draft.dropoff = this.dropoff.trim();
      }

      // 调 C 写的网络 API 创建订单。await 等服务端返回完整订单（含订单号）。
      // 如果失败（断网/服务端拒绝）会抛异常，走下面的 catch。
      const order: Order = await submitOrder(draft);

      // 关键顺序：先清空并等落盘完成，再跳转。
      // 只调 clear() 不等 persist，杀进程重开时旧购物车会复活。
      CartStore.clear();
      await CartStore.persist();
      // 通知首页刷新订单列表（Index 里用 @Watch 监听这个键）
      AppStorage.setOrCreate<number>('ordersDirty', Date.now());

      this.submitting = false;
      // clear() 清空所有被 push 的页面，回到 Navigation 根内容（首页）。
      // 注意不能用 popToIndex(0)：根页面 Index 不在栈里，0 指的是购物车页。
      this.stack.clear();
      this.stack.pushPath({ name: 'order-success', param: order.id });
    } catch (err) {
      // 失败处理三件事：解除提交锁、保留购物车（不清！用户能重试）、显示错误。
      // 因为 requestId 没变，重试时服务端认出是同一笔，不会重复建单——幂等。
      this.submitting = false;
      this.error = '提交失败，购物车已保留，可直接重试（同一 requestId 不会重复建单）';
      console.error(`下单失败：${JSON.stringify(err)}`);
    }
  }

  /** 取餐方式选择器：自取 / 配送，点击切换 fulfillment 状态 */
  @Builder
  fulfillmentPicker() {
    Row({ space: 12 }) {
      this.fulfillmentOption('pickup', '食堂自取', '到窗口取餐')
      this.fulfillmentOption('delivery', '校园配送', '送到指定地点')
    }
    .width('100%')
  }

  @Builder
  fulfillmentOption(value: Fulfillment, title: string, subtitle: string) {
    Column({ space: 4 }) {
      Text(title).fontSize(16).fontColor(this.fulfillment === value ? '#295841' : '#1D2A22')
        .fontWeight(this.fulfillment === value ? FontWeight.Bold : FontWeight.Normal)
      Text(subtitle).fontSize(12).fontColor('#8A97A8')
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding(14)
    .backgroundColor(this.fulfillment === value ? '#E6EFE8' : Color.White)
    .borderRadius(14)
    .border({ width: 1.5, color: this.fulfillment === value ? '#295841' : '#E3E8E3' })
    .onClick(() => {
      this.fulfillment = value;
    })
  }

  /** 订单明细卡片：列出每行菜 + 小计 + 合计，让用户下单前核对 */
  @Builder
  summaryCard() {
    Column({ space: 12 }) {
      Text('订单明细').fontSize(16).fontWeight(FontWeight.Bold).fontColor('#1D2A22')
      ForEach(this.cartLines, (line: CartLine) => {
        Row() {
          Text(line.name).fontSize(15).layoutWeight(1).fontColor('#1D2A22')
          Text(`× ${line.quantity}`).fontSize(14).fontColor('#526178').margin({ right: 12 })
          Text(yuan(lineSubtotalFen(line))).fontSize(15).fontColor('#1D2A22')
        }
        .width('100%')
      }, (line: CartLine) => line.dishId)
      Divider().color('#EEF2EE')
      Row() {
        Text('合计').fontSize(15).fontColor('#526178')
        Blank()
        Text(yuan(this.totalFen)).fontSize(20).fontWeight(FontWeight.Bold).fontColor('#1D2A22')
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }

  build() {
    NavDestination() {
      Column() {
        Scroll() {
          Column({ space: 14 }) {
            Column({ space: 12 }) {
              Text('取餐方式').fontSize(16).fontWeight(FontWeight.Bold).fontColor('#1D2A22')
              this.fulfillmentPicker()
              // 只有选了配送才显示地址输入框；自取时不需要地址
              if (this.fulfillment === 'delivery') {
                TextInput({ placeholder: '例如：3 号宿舍楼 412', text: this.dropoff })
                  .height(46)
                  .backgroundColor('#F3F6F2')
                  .borderRadius(12)
                  .fontSize(15)
                  .onChange((value: string) => {
                    this.dropoff = value;
                  })
              }
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')
            .padding(16)
            .backgroundColor(Color.White)
            .borderRadius(16)

            Column({ space: 10 }) {
              Text('备注').fontSize(16).fontWeight(FontWeight.Bold).fontColor('#1D2A22')
              TextInput({ placeholder: '口味、餐具等要求（选填）', text: this.note })
                .height(46)
                .backgroundColor('#F3F6F2')
                .borderRadius(12)
                .fontSize(15)
                .onChange((value: string) => {
                  this.note = value;
                })
            }
            .alignItems(HorizontalAlign.Start)
            .width('100%')
            .padding(16)
            .backgroundColor(Color.White)
            .borderRadius(16)

            this.summaryCard()

            if (this.error) {
              Text(this.error)
                .fontSize(13)
                .fontColor('#9C3427')
                .width('100%')
                .padding(12)
                .backgroundColor('#FBEDEA')
                .borderRadius(12)
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 16 })
        }
        .layoutWeight(1)
        .align(Alignment.Top)
        .scrollBar(BarState.Off)

        Column({ space: 10 }) {
          Row() {
            Text('应付').fontSize(13).fontColor('#526178')
            Blank()
            Text(yuan(this.totalFen)).fontSize(24).fontWeight(FontWeight.Bold).fontColor('#9C3427')
          }
          .width('100%')

          Button(this.submitting ? '支付中…' : '模拟支付并提交订单')
            .width('100%')
            .height(48)
            .fontSize(17)
            .backgroundColor('#295841')
            .enabled(!this.submitting && this.cartLines.length > 0)
            .onClick(() => {
              this.submit();
            })
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 14, bottom: 20 })
        .backgroundColor(Color.White)
        .borderRadius({ topLeft: 20, topRight: 20 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F3F6F2')
    }
    .title('确认订单')
  }
}
