import { dishPhoto } from '../model/FoodPhotos';
import { CartLine, lineSubtotalFen } from '../model/Cart';
import { Dish } from '../model/Dish';
import { yuan } from '../model/Order';
import { DEMO_STALL_ID } from '../services/OrderApi';
import { CartStore } from '../store/CartStore';
import { CountStepper } from '../components/CountStepper';

/**
 * 【购物车页】B 模块的展示主页面。
 *
 * 数据来源：三个 @StorageLink 直接绑定 CartStore 发布到 AppStorage 的键。
 *   好处：CartStore 一改，这个页面自动重绘，不用手动传值、不用写刷新逻辑。
 *   注意：@StorageLink 的键名必须是字符串字面量（编译期要求），
 *   所以这里不能写 @StorageLink(K_LINES)，只能手写 'cartLines'，
 *   要和 CartStore 里的常量保持一致——这是个容易踩的编译坑。
 *
 * 页面分三种状态：空购物车（emptyView）/ 有商品的列表 / 底部结算栏。
 */
@Component
export struct CartPage {
  // Navigation 路由栈，由首页传入，用来 push 到确认订单页
  stack: NavPathStack = new NavPathStack();
  @StorageLink('cartLines') cartLines: CartLine[] = [];
  @StorageLink('cartTotalFen') totalFen: number = 0;
  @StorageLink('cartCount') count: number = 0;

  /**
   * Toast 提示。为什么要包 try/catch：
   *   新版 ArkUI 的 showToast 可能抛异常，ArkTS 编译会强制要求处理，
   *   不 catch 的话编译告警"Function may throw exceptions"。
   *   用 getUIContext().getPromptAction() 是新 API，旧写法 promptAction.showToast 已废弃。
   */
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

  /**
   * 空购物车状态。
   * "添加示例菜品"是联调时期的自测入口：A 的菜单页还没合进来时，
   * 用它塞两道真实存在的菜，就能独立验证加购/改数量/持久化/结算全流程。
   * 现在 A 的菜单已经合了，这个按钮保留着也无妨，答辩可以说成"自测工具"。
   */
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

  /**
   * 购物车的一行卡片：菜名 + 单价 + 步进器 + 小计。
   * 步进器的 onChanged 回调调 CartStore.setQuantity，改完 AppStorage 自动刷新。
   */
  @Builder
  lineCard(line: CartLine) {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        Image(dishPhoto(line.dishId)).width(54).height(54).objectFit(ImageFit.Cover).borderRadius(10)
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

  /**
   * 底部固定结算栏：合计金额 + 件数 + "去结算"按钮。
   * enabled 绑定 cartLines.length > 0，空车时按钮灰掉，防止空下单。
   * 点击 push 'confirm-order' 进入结算页。
   */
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
              // ForEach 的 key 必须带上 quantity，这里有个真实 bug：
              // 只写 dishId 时，改数量后"合计"变了但那一行还显示旧数量。
              // 原因：@Builder 的参数不是响应式的，key 不变 ArkUI 就复用旧节点，
              // lineCard 不会重新执行。把 quantity 加进 key，数量一变 key 就变，
              // 强制重建这一行，显示就和合计一致了。答辩讲"最难的问题"可以用这个。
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
          // align(Alignment.Top)：Scroll 内容不足一屏时默认垂直居中，
          // 上面会空出一大块。强制顶部对齐才符合列表页的观感。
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
