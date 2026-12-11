import { Order, OrderLine, actionLabel, nextStatus, statusLabel, yuan } from '../model/Order';
import { DEMO_STALL_ID, getOrder, setOrderStatus } from '../services/OrderApi';

@Component
export struct MerchantOrderDetail {
  orderId: string = '';
  @State private order?: Order = undefined;
  @State private loading: boolean = false;
  @State private acting: boolean = false;
  @State private error: string = '';

  aboutToAppear(): void {
    this.reload();
  }

  async reload(): Promise<void> {
    if (this.loading) return;
    this.loading = true;
    this.error = '';
    try {
      this.order = await getOrder(this.orderId);
    } catch {
      this.error = '暂时无法获取最新订单详情。';
    } finally {
      this.loading = false;
    }
  }

  async advance(): Promise<void> {
    if (!this.order || this.acting) return;
    const next = nextStatus(this.order);
    if (!next) return;
    this.acting = true;
    this.error = '';
    try {
      // 处理成功后用服务端返回的最新订单替换本地状态，保证与学生端一致
      this.order = await setOrderStatus(this.order.id, DEMO_STALL_ID, next);
    } catch {
      this.error = '操作失败，订单状态可能已被变更，请刷新后重试。';
    } finally {
      this.acting = false;
    }
  }

  @Builder details(order: Order) {
    Column({ space: 14 }) {
      Text(statusLabel(order.status)).fontSize(26).fontWeight(FontWeight.Bold).fontColor('#295841')
      Text(order.fulfillment === 'pickup' ? '食堂自取' : '校园配送').fontColor('#526178')
      Text('订单号 ' + order.id).fontSize(13).fontColor('#526178').copyOption(CopyOptions.LocalDevice)
      Text('下单时间 ' + new Date(order.createdAt).toLocaleString()).fontSize(13).fontColor('#526178')
      if (order.dropoff) {
        Text('配送地点 ' + order.dropoff)
      }
      if (order.note) {
        Text('备注 ' + order.note)
      }
      Divider()
      ForEach(order.items, (line: OrderLine) => {
        Row() {
          Text(line.name + ' × ' + line.quantity).layoutWeight(1)
          Text(yuan(line.unitPriceFen * line.quantity))
        }.width('100%')
      }, (line: OrderLine) => line.dishId)
      Divider()
      Row() {
        Text('合计')
        Blank()
        Text(yuan(order.totalFen)).fontSize(20).fontWeight(FontWeight.Bold)
      }.width('100%')
    }.alignItems(HorizontalAlign.Start).width('100%').padding(18).backgroundColor(Color.White).borderRadius(16)
  }

  build() {
    NavDestination() {
      Scroll() {
        Column({ space: 16 }) {
          if (this.order) {
            this.details(this.order)
            if (nextStatus(this.order)) {
              Button(this.acting ? '处理中…' : actionLabel(this.order))
                .backgroundColor('#295841').fontColor(Color.White)
                .width('100%')
                .enabled(!this.acting && !this.loading)
                .onClick(() => this.advance())
            } else {
              Text('订单已完成').fontColor('#526178')
            }
          }
          if (this.error) {
            Text(this.error).fontColor('#9C3427')
          }
          Button(this.loading ? '刷新中' : '刷新订单状态')
            .backgroundColor('#E3EBE3').fontColor('#295841')
            .enabled(!this.loading).onClick(() => this.reload())
        }.width('100%').padding(20)
      }.width('100%').height('100%').backgroundColor('#F3F6F2')
    }.title('商家订单处理')
  }
}
