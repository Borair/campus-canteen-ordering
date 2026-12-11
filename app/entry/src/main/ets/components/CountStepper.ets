/**
 * 数量步进器 − n +
 * 注意不能命名为 Counter，会和 ArkUI 内置组件 Counter 重名导致编译报错。
 */
@Component
export struct CountStepper {
  @Prop quantity: number = 1;
  @Prop minValue: number = 0;
  onChanged: (value: number) => void = (value: number): void => {
    // 默认空实现，由父组件传入
  };

  build() {
    Row() {
      Text('−')
        .fontSize(18)
        .fontColor(this.quantity <= this.minValue ? '#B8C0CC' : '#295841')
        .width(30)
        .height(30)
        .textAlign(TextAlign.Center)
        .borderRadius(15)
        .backgroundColor('#EEF2EE')
        .onClick(() => {
          if (this.quantity > this.minValue) {
            this.onChanged(this.quantity - 1);
          }
        })
      Text(`${this.quantity}`)
        .fontSize(16)
        .width(34)
        .textAlign(TextAlign.Center)
        .fontColor('#1D2A22')
      Text('+')
        .fontSize(18)
        .fontColor('#295841')
        .width(30)
        .height(30)
        .textAlign(TextAlign.Center)
        .borderRadius(15)
        .backgroundColor('#EEF2EE')
        .onClick(() => {
          this.onChanged(this.quantity + 1);
        })
    }
    .alignItems(VerticalAlign.Center)
  }
}
