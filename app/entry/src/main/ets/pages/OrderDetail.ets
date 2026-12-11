import { dishPhoto } from '../model/FoodPhotos';
import { Order, OrderLine, statusLabel, yuan } from '../model/Order';
import { getOrder } from '../services/OrderApi';

@Component
export struct OrderDetail {
  orderId: string = '';
  @State private order?: Order = undefined;
  @State private loading: boolean = false;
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
        Row({ space: 10 }) {
          Image(dishPhoto(line.dishId)).width(44).height(44).objectFit(ImageFit.Cover).borderRadius(9)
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
          }
          if (this.error) {
            Text(this.error).fontColor('#9C3427')
          }
          Button(this.loading ? '刷新中' : '刷新订单状态')
            .backgroundColor('#E3EBE3').fontColor('#295841')
            .enabled(!this.loading).onClick(() => this.reload())
        }.width('100%').padding(20)
      }.width('100%').height('100%').backgroundColor('#F3F6F2')
    }.title('订单详情')
  }
}
