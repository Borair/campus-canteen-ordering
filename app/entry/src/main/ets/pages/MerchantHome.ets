import { Order, actionLabel, nextStatus, statusLabel, yuan } from '../model/Order';
import { listStallOrders, setOrderStatus } from '../services/OrderApi';

import { Stall } from '../model/Menu';
import { listStalls } from '../services/MenuApi';

type TabKey = 'all' | 'pending' | 'preparing' | 'active' | 'completed';

interface MerchantTab {
  key: TabKey;
  label: string;
}

const TABS: MerchantTab[] = [
  { key: 'all', label: '全部' },
  { key: 'pending', label: '待接单' },
  { key: 'preparing', label: '制作中' },
  { key: 'active', label: '待取餐/配送' },
  { key: 'completed', label: '已完成' }
];

function matchTab(order: Order, key: TabKey): boolean {
  switch (key) {
    case 'pending': return order.status === 'pending';
    case 'preparing': return order.status === 'preparing';
    case 'active': return order.status === 'ready' || order.status === 'delivering';
    case 'completed': return order.status === 'completed';
    default: return true;
  }
}

function timeAgo(iso: string): string {
  const minutes = Math.floor((Date.now() - new Date(iso).getTime()) / 60000);
  if (minutes < 1) return '刚刚';
  if (minutes < 60) return minutes + ' 分钟前';
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return hours + ' 小时前';
  return new Date(iso).toLocaleDateString();
}

@Component
export struct MerchantHome {
  @State private orders: Order[] = [];
  @State private stalls: Stall[] = [];
  @State private loading: boolean = false;
  @State private error: string = '';
  @State private activeTab: TabKey = 'all';
  // 正在推进状态的订单 id 列表：接口返回前禁止再次点击，防止重复提交
  @State private busyIds: string[] = [];
  private stack?: NavPathStack;

  aboutToAppear(): void {
    this.reload();
  }

  async reload(): Promise<void> {
    if (this.loading || this.busyIds.length > 0) return;
    this.loading = true;
    this.error = '';
    try {
      const stalls = await listStalls();
      const ordersByStall = await Promise.all(stalls.map((stall: Stall) => listStallOrders(stall.id)));
      this.stalls = stalls;
      const orders: Order[] = [];
      for (const stallOrders of ordersByStall) {
        orders.push(...stallOrders);
      }
      this.orders = orders.sort((a: Order, b: Order) => Date.parse(b.createdAt) - Date.parse(a.createdAt));
    } catch {
      this.error = '暂时无法读取订单，请检查模拟服务并重试。';
    } finally {
      this.loading = false;
    }
  }

  async advance(order: Order): Promise<void> {
    const next = nextStatus(order);
    if (!next || this.loading || this.busyIds.includes(order.id)) return;
    this.busyIds = [...this.busyIds, order.id];
    try {
      const updated = await setOrderStatus(order.id, order.stallId, next);
      this.orders = this.orders.map(item => item.id === updated.id ? updated : item);
    } catch {
      this.error = '操作失败，订单可能已被处理，请刷新后重试。';
    } finally {
      this.busyIds = this.busyIds.filter(id => id !== order.id);
    }
  }

  openDetail(order: Order): void {
    this.stack?.pushPath({
      name: 'merchant-order-detail', param: order.id,
      onPop: () => { this.reload(); }
    });
  }

  tabCount(key: TabKey): number {
    return this.orders.filter(order => matchTab(order, key)).length;
  }

  @Builder tabBar() {
    Row({ space: 8 }) {
      ForEach(TABS, (tab: MerchantTab) => {
        Button(tab.label + ' ' + this.tabCount(tab.key))
          .fontSize(13)
          .height(32)
          .backgroundColor(this.activeTab === tab.key ? '#295841' : '#E3EBE3')
          .fontColor(this.activeTab === tab.key ? Color.White : '#295841')
          .onClick(() => { this.activeTab = tab.key; })
      }, (tab: MerchantTab) => tab.key)
    }.width('100%')
  }

  @Builder orderCard(order: Order) {
    Column({ space: 8 }) {
      Text(this.stalls.find(stall => stall.id === order.stallId)?.name ?? order.stallId)
        .fontSize(13).fontColor('#295841').fontWeight(FontWeight.Medium)
      Row() {
        Text(order.fulfillment === 'pickup' ? '食堂自取' : '校园配送').fontColor('#526178')
        Blank()
        Text(statusLabel(order.status)).fontColor('#295841').fontWeight(FontWeight.Medium)
      }.width('100%')
      Text(order.items.map(line => line.name).join('、')).fontSize(17).maxLines(2).width('100%')
      Row() {
        Text(timeAgo(order.createdAt)).fontSize(13).fontColor('#526178')
        Blank()
        Text(yuan(order.totalFen)).fontWeight(FontWeight.Bold)
      }.width('100%')
      if (order.note || order.dropoff) {
        Text((order.dropoff ? '配送至 ' + order.dropoff + '　' : '') + (order.note ? '备注 ' + order.note : ''))
          .fontSize(13).fontColor('#526178').width('100%')
      }
      Row({ space: 12 }) {
        Button('查看详情').fontSize(14).height(34)
          .backgroundColor('#E3EBE3').fontColor('#295841')
          .onClick(() => this.openDetail(order))
        if (nextStatus(order)) {
          Button(this.busyIds.includes(order.id) ? '处理中…' : actionLabel(order))
            .backgroundColor('#295841').fontColor(Color.White)
            .fontSize(14).height(34)
            .enabled(!this.loading && !this.busyIds.includes(order.id))
            .onClick(() => this.advance(order))
        }
      }.width('100%').justifyContent(FlexAlign.End)
    }.alignItems(HorizontalAlign.Start).width('100%').padding(16)
    .backgroundColor(Color.White).borderRadius(16)
  }

  build() {
    NavDestination() {
      Column({ space: 16 }) {
        Row() {
          Text('商家接单').fontSize(28).fontWeight(FontWeight.Bold)
          Blank()
          if (this.tabCount('pending') > 0) {
            Badge({ count: this.tabCount('pending'), style: { badgeColor: '#9C3427' } }) {
              Button('刷新').backgroundColor('#E3EBE3').fontColor('#295841').enabled(!this.loading && this.busyIds.length === 0).onClick(() => this.reload())
            }
          } else {
            Button('刷新').backgroundColor('#E3EBE3').fontColor('#295841').enabled(!this.loading && this.busyIds.length === 0).onClick(() => this.reload())
          }
        }.width('100%')
        this.tabBar()
        if (this.loading) {
          LoadingProgress().width(32).height(32)
        }
        if (this.error) {
          Text(this.error).fontColor('#9C3427')
        }
        List({ space: 12 }) {
          ForEach(this.orders.filter(order => matchTab(order, this.activeTab)), (order: Order) => {
            ListItem() {
              this.orderCard(order)
            }
          }, (order: Order) => order.id + ':' + order.status)
        }.width('100%').layoutWeight(1)
      }.width('100%').height('100%').padding(20).backgroundColor('#F3F6F2')
    }
    .title('商家接单')
    .onReady((context: NavDestinationContext) => {
      this.stack = context.pathStack;
    })
  }
}
