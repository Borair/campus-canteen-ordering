/**
 * 【数量步进器】购物车每一行右侧的 − n + 组件。
 *
 * 一个真实的坑：这个组件最初叫 Counter，结果编译直接报错
 *   "The struct name cannot contain reserved tag name: 'Counter'"
 * 因为 ArkUI 有个内置组件就叫 Counter。改名 CountStepper 才通过。
 * 答辩被问"遇到过什么编译问题"可以讲这个。
 *
 * 组件不自己改数据，只把新值通过 onChanged 回调抛给父组件，
 * 由父组件去调 CartStore.setQuantity —— 这叫"受控组件"，数据只有一份。
 */
@Component
export struct CountStepper {
  @Prop quantity: number = 1;   // 当前数量，父组件传进来（购物车行的 quantity）
  @Prop minValue: number = 0;   // 最小值，0 表示允许减到 0（等于删除）
  onChanged: (value: number) => void = (value: number): void => {
    // 默认空实现，父组件必须传自己的回调进来
  };

  build() {
    Row() {
      // 减号：数量已经到最小值时变灰，视觉上告诉用户"不能再减了"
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
