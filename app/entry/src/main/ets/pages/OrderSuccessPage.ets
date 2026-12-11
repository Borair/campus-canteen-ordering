@Component
export struct OrderSuccessPage {
  stack: NavPathStack = new NavPathStack();
  orderId: string = '';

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
              this.stack.replacePathByName('order-detail', this.orderId);
            })
          Button('返回首页')
            .width('100%')
            .height(48)
            .fontSize(17)
            .fontColor('#295841')
            .backgroundColor('#E6EFE8')
            .onClick(() => {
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
