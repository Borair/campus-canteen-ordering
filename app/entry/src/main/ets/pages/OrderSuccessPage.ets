/**
 * 【支付成功页】下单成功后的落地页，是 C 的订单详情页的兜底/跳板。
 *
 * 为什么需要这一页而不是直接跳订单详情：
 *   给用户一个明确的"支付成功"反馈（大对勾），并提供两个去处：
 *   看订单详情、或返回首页。流程闭环更完整。
 *
 * orderId 由 ConfirmOrderPage 通过路由参数传进来，
 * 用来跳到 C 写的 order-detail 页面。
 */
@Component
export struct OrderSuccessPage {
  stack: NavPathStack = new NavPathStack();
  orderId: string = '';   // 服务端返回的订单号，路由参数带入

  build() {
    NavDestination() {
      Column({ space: 20 }) {
        Column({ space: 8 }) {
          Text('✓')
            .fontSize(46)
            .fontColor(Color.White)
            .width(88)
            .height(88)
            .textAlign(TextAlign.Center)
            .borderRadius(44)
            .backgroundColor('#295841')
          Text('支付成功')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1D2A22')
            .margin({ top: 8 })
          Text('订单已提交给食堂窗口，等待接单')
            .fontSize(14)
            .fontColor('#526178')
        }
        .width('100%')
        .padding({ top: 40, bottom: 8 })

        Column({ space: 10 }) {
          Row() {
            Text('订单号').fontSize(14).fontColor('#526178')
            Text(this.orderId)
              .fontSize(12)
              .fontColor('#1D2A22')
              // UUID 订单号有 36 位，很长。用 layoutWeight 占满剩余宽度 +
              // 右对齐 + 最多两行，避免溢出卡片右边界（我修过这个显示 bug）。
              .layoutWeight(1)
              .textAlign(TextAlign.End)
              .maxLines(2)
              .copyOption(CopyOptions.LocalDevice)
          }
          .width('100%')
          Row() {
            Text('支付方式').fontSize(14).fontColor('#526178')
            Blank()
            Text('模拟支付').fontSize(14).fontColor('#1D2A22')
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(16)

        Blank()

        Column({ space: 12 }) {
          Button('查看订单详情')
            .width('100%')
            .height(48)
            .fontSize(17)
            .backgroundColor('#295841')
            .onClick(() => {
              // replacePathByName：用订单详情替换掉当前页，
              // 这样按返回键不会回到"成功页"（成功页没有回头意义）
              this.stack.replacePathByName('order-detail', this.orderId);
            })
          Button('返回首页')
            .width('100%')
            .height(48)
            .fontSize(17)
            .fontColor('#295841')
            .backgroundColor('#E6EFE8')
            .onClick(() => {
              // clear() 清掉所有 push 过的页面，回到 Navigation 根内容（首页）。
              // 注意不能用 popToIndex(0)：根页面不在栈里，0 指的是购物车页。
              this.stack.clear();
            })
        }
        .width('100%')
        .padding({ bottom: 24 })
      }
      .width('100%')
      .height('100%')
      .padding({ left: 20, right: 20 })
      .backgroundColor('#F3F6F2')
    }
    .title('下单成功')
  }
}
