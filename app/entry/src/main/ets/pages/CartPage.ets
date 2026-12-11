import { CartLine, lineSubtotalFen } from '../model/Cart';
import { Dish } from '../model/Dish';
import { yuan } from '../model/Order';
import { DEMO_STALL_ID } from '../services/OrderApi';
import { CartStore } from '../store/CartStore';
import { CountStepper } from '../components/CountStepper';

@Component
export struct CartPage {
  stack: NavPathStack = new NavPathStack();
  // @StorageLink 的键必须是字面量，与 CartStore 里的 K_* 常量保持一致
  @StorageLink('cartLines') cartLines: CartLine[] = [];
  @StorageLink('cartTotalFen') totalFen: number = 0;
  @StorageLink('cartCount') count: number = 0;

  private toast(msg: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: msg, duration: 1500 });
    } catch (err) {
      console.error(`CartPage toast 失败：${JSON.stringify(err)}`);
    }
  }

  /**
   * 联调兜底：A 的菜单页接入前，用 mock-server 里真实存在的两道菜
   * 验证加购、改数量、持久化。菜品 ID 必须与 mock-server/menu.json 一致，
   * 否则服务端会以「菜品不存在」拒绝下单。
   * A 的 feat/menu 合入后可以删掉本方法和 emptyView 里的入口。
   */
  private addDemoDishes(): void {
    const demos: Dish[] = [
      { id: 'dish-1', stallId: DEMO_STALL_ID, name: '鸡腿饭', category: '盖饭', priceFen: 1200, available: true },
      { id: 'dish-2', stallId: DEMO_STALL_ID, name: '番茄鸡蛋饭', category: '盖饭', priceFen: 900, available: true }
    ];
    for (const dish of demos) {
      CartStore.add(dish, 1);
    }
    this.toast('已加入 2 道示例菜品');
  }

  @Builder
  emptyView() {
    Column({ space: 16 }) {
      Text('🛒').fontSize(56)
      Text('购物车还是空的').fontSize(18).fontColor('#526178')
      Text('去菜单挑几道菜吧').fontSize(14).fontColor('#8A97A8')
      Button('添加示例菜品（联调用）')
        .fontSize(14)
        .backgroundColor('#295841')
        .onClick(() => this.addDemoDishes())
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  lineCard(line: CartLine) {
    Column({ space: 10 }) {
      Row() {
        Column({ space: 6 }) {
          Text(line.name).fontSize(17).fontColor('#1D2A22')
          Text(yuan(line.priceFen) + ' / 份').fontSize(13).fontColor('#526178')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        CountStepper({
          quantity: line.quantity,
          minValue: 0,
          onChanged: (value: number) => {
            CartStore.setQuantity(line.dishId, value);
          }
        })
      }
      .width('100%')

      Row() {
        Text('小计').fontSize(13).fontColor('#8A97A8')
        Blank()
        Text(yuan(lineSubtotalFen(line))).fontSize(15).fontColor('#1D2A22').fontWeight(FontWeight.Medium)
      }
      .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }

  @Builder
  checkoutBar() {
    Column({ space: 12 }) {
      Row() {
        Column({ space: 4 }) {
          Text('合计').fontSize(13).fontColor('#526178')
          Text(yuan(this.totalFen)).fontSize(22).fontWeight(FontWeight.Bold).fontColor('#1D2A22')
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Text(`共 ${this.count} 件`).fontSize(13).fontColor('#526178')
      }
      .width('100%')

      Button(`去结算（${this.count} 件）`)
        .width('100%')
        .height(48)
        .fontSize(17)
        .backgroundColor('#295841')
        .enabled(this.cartLines.length > 0)
        .onClick(() => {
          this.stack.pushPath({ name: 'confirm-order' });
        })
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 14, bottom: 20 })
    .backgroundColor(Color.White)
    .borderRadius({ topLeft: 20, topRight: 20 })
  }

  build() {
    NavDestination() {
      Column() {
        if (this.cartLines.length === 0) {
          this.emptyView()
        } else {
          Scroll() {
            Column({ space: 12 }) {
              ForEach(this.cartLines, (line: CartLine) => {
                this.lineCard(line);
              }, (line: CartLine) => `${line.dishId}:${line.quantity}`)

              Row() {
                Text('清空购物车')
                  .fontSize(14)
                  .fontColor('#9C3427')
                  .onClick(() => {
                    CartStore.clear();
                    this.toast('已清空购物车');
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.End)
              .padding({ top: 4 })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 16 })
          }
          .layoutWeight(1)
          .align(Alignment.Top)
          .scrollBar(BarState.Off)

          this.checkoutBar()
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F3F6F2')
    }
    .title('购物车')
  }
}
