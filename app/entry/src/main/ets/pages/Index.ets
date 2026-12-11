import { stallPhoto } from '../model/FoodPhotos';
import { Stall } from '../model/Menu';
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

const featuredStalls: Stall[] = [
  { id: 'stall-1', name: '一食堂盖饭窗口' },
  { id: 'stall-2', name: '二食堂面食档' },
  { id: 'stall-3', name: '三食堂轻食沙拉' },
  { id: 'stall-4', name: '西区夜宵烧烤' }
];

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
      StallMenu({ stall: param as Stall })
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
      List({ space: 12 }) {
        ListItem() {
          Column({ space: 14 }) {
            this.homeHeader()
          }.width('100%')
        }
        ForEach(this.orders, (order: Order) => {
          ListItem() {
            this.orderCard(order)
          }.onClick(() => this.stack.pushPath({
            name: 'order-detail', param: order.id, onPop: () => { this.reload(); }
          }))
        }, (order: Order) => order.id + ':' + order.status)
      }.width('100%').height('100%').padding(20).backgroundColor('#F3F6F2')
    }.mode(NavigationMode.Stack).hideTitleBar(true).navDestination(this.destination)
  }

  @Builder homeHeader() {
    Row() {
      Text('校园食堂').fontSize(28).fontWeight(FontWeight.Bold).fontColor('#182C23')
      Blank()
      Button('商家端').height(44).backgroundColor('#E3EBE3').fontColor('#295841')
        .onClick(() => this.stack.pushPath({ name: 'merchant-home' }))
    }.width('100%')

    Column({ space: 12 }) {
      this.featuredCarousel()
      Row({ space: 10 }) {
        Button('开始点餐').layoutWeight(1).height(46).backgroundColor('#295841')
          .onClick(() => this.stack.pushPath({ name: 'stall-list' }))
        Button(this.cartCount > 0 ? `购物车 · ${this.cartCount}` : '购物车')
          .height(46).backgroundColor('#E3EBE3').fontColor('#295841')
          .onClick(() => this.stack.pushPath({
            name: 'cart',
            onPop: () => { this.reload(); }
          }))
      }.width('100%')
    }.padding(12).width('100%').backgroundColor(Color.White).borderRadius(20)

    Row() {
      Text('我的订单').fontSize(21).fontWeight(FontWeight.Bold).fontColor('#182C23')
      Blank()
      Button('刷新').height(42).backgroundColor('#E3EBE3').fontColor('#295841')
        .enabled(!this.loading).onClick(() => this.reload())
    }.width('100%')
    if (this.loading) {
      LoadingProgress().width(32).height(32)
    }
    if (this.error) {
      Text(this.error).fontColor('#9C3427')
    } else if (!this.loading && this.orders.length === 0) {
      Text('暂无订单').fontSize(15).fontColor('#526178').textAlign(TextAlign.Center)
        .width('100%').padding(22).backgroundColor(Color.White).borderRadius(16)
    }
  }

  @Builder featuredCarousel() {
    Swiper() {
      ForEach(featuredStalls, (stall: Stall) => {
        Stack({ alignContent: Alignment.BottomStart }) {
          Image(stallPhoto(stall.id)).width('100%').height('100%').objectFit(ImageFit.Cover)
          Text(stall.name + '  ›').fontSize(15).fontWeight(FontWeight.Medium)
            .fontColor(Color.White).padding({ left: 12, right: 12, top: 7, bottom: 7 })
            .borderRadius(12).backgroundColor('#244A38')
            .margin({ left: 12, bottom: 28 })
        }.width('100%').height('100%').clip(true)
          .onClick(() => this.stack.pushPath({ name: 'stall-menu', param: stall }))
      }, (stall: Stall) => stall.id)
    }.width('100%').height(172).borderRadius(14).clip(true)
      .autoPlay(true).interval(4500).loop(true)
      .indicator(Indicator.dot().color('#B6CBB9').selectedColor('#295841'))
  }

  @Builder orderCard(order: Order) {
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
  }
}
