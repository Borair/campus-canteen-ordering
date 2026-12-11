import { Order, statusLabel, yuan } from '../model/Order';
import { DEMO_STUDENT_ID, listStudentOrders } from '../services/OrderApi';
import { CartPage } from './CartPage';
import { ConfirmOrderPage } from './ConfirmOrderPage';
import { MerchantHome } from './MerchantHome';
import { MerchantOrderDetail } from './MerchantOrderDetail';
import { OrderDetail } from './OrderDetail';
import { OrderSuccessPage } from './OrderSuccessPage';
import { StallList } from './StallList';
import { StallMenu } from './StallMenu';

@Entry
@Component
struct Index {
  private stack: NavPathStack = new NavPathStack();
  @State private orders: Order[] = [];
  @State private loading: boolean = false;
  @State private error: string = '';
  // 购物车角标，由 CartStore 写入 AppStorage
  @StorageLink('cartCount') cartCount: number = 0;
  // 下单成功后 ConfirmOrderPage 会写这个时间戳，这里监听并自动刷新订单列表
  @StorageLink('ordersDirty') @Watch('onOrdersDirty') ordersDirty: number = 0;

  onOrdersDirty(): void {
    this.reload();
  }

  aboutToAppear(): void {
    this.reload();
  }

  async reload(): Promise<void> {
    if (this.loading) return;
    this.loading = true;
    this.error = '';
    try {
      this.orders = await listStudentOrders(DEMO_STUDENT_ID);
    } catch {
      this.error = '暂时无法读取订单，请检查模拟服务并重试。';
    } finally {
      this.loading = false;
    }
  }

  @Builder destination(name: string, param: Object) {
    if (name === 'order-detail') {
      OrderDetail({ orderId: param as string })
    } else if (name === 'merchant-home') {
      MerchantHome()
    } else if (name === 'merchant-order-detail') {
      MerchantOrderDetail({ orderId: param as string })
    } else if (name === 'stall-list') {
      StallList()
    } else if (name === 'stall-menu') {
      StallMenu({ stallId: param as string })
    } else if (name === 'cart') {
      CartPage({ stack: this.stack })
    } else if (name === 'confirm-order') {
      ConfirmOrderPage({ stack: this.stack })
    } else if (name === 'order-success') {
      OrderSuccessPage({ stack: this.stack, orderId: param as string })
    }
  }

  build() {
    Navigation(this.stack) {
      Column({ space: 16 }) {
        Row({ space: 4 }) {
          Text('我的订单').fontSize(20).fontWeight(FontWeight.Bold)
          Blank()
          Button('点餐')
            .fontSize(12)
            .height(30)
            .padding({ left: 10, right: 10 })
            .onClick(() => this.stack.pushPath({ name: 'stall-list' }))
          Button(this.cartCount > 0 ? `购物车 ${this.cartCount}` : '购物车')
            .fontSize(12)
            .height(30)
            .padding({ left: 10, right: 10 })
            .onClick(() => this.stack.pushPath({
              name: 'cart',
              // 从购物车/结算流程退回时刷新订单列表，让新订单立刻出现
              onPop: () => { this.reload(); }
            }))
          Button('商家端')
            .fontSize(12)
            .height(30)
            .padding({ left: 10, right: 10 })
            .onClick(() => this.stack.pushPath({ name: 'merchant-home' }))
          Button('刷新')
            .fontSize(12)
            .height(30)
            .padding({ left: 10, right: 10 })
            .enabled(!this.loading)
            .onClick(() => this.reload())
        }.width('100%')
        if (this.loading) {
          LoadingProgress().width(32).height(32)
        }
        if (this.error) {
          Text(this.error).fontColor('#9C3427')
        } else if (!this.loading && this.orders.length === 0) {
          Text('暂无订单').fontSize(17).fontColor('#526178').padding(24)
        }
        List({ space: 12 }) {
          ForEach(this.orders, (order: Order) => {
            ListItem() {
              Row() {
                Column({ space: 8 }) {
                  Text(order.items.map(line => line.name).join('、')).fontSize(17).maxLines(2)
                  Text(order.fulfillment === 'pickup' ? '食堂自取' : '校园配送').fontColor('#526178')
                }.alignItems(HorizontalAlign.Start).layoutWeight(1)
                Column({ space: 8 }) {
                  Text(statusLabel(order.status)).fontColor('#295841')
                  Text(yuan(order.totalFen)).fontWeight(FontWeight.Bold)
                }.alignItems(HorizontalAlign.End)
              }.width('100%').padding(16).backgroundColor(Color.White).borderRadius(16)
            }.onClick(() => this.stack.pushPath({
              name: 'order-detail', param: order.id, onPop: () => { this.reload(); }
            }))
          }, (order: Order) => order.id + ':' + order.status)
        }.width('100%').layoutWeight(1)
      }.width('100%').height('100%').padding(20).backgroundColor('#F3F6F2')
    }.mode(NavigationMode.Stack).hideTitleBar(true).navDestination(this.destination)
  }
}
