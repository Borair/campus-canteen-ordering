import { Stall } from '../model/Menu';
import { listStalls } from '../services/MenuApi';

/**
 * A · 食堂窗口列表
 * 验收点：进入页面即从接口加载窗口；失败显示原因并可重试；无数据有空状态。
 */
@Component
export struct StallList {
  @State private stalls: Stall[] = [];
  @State private loading: boolean = false;
  @State private error: string = '';
  private stack?: NavPathStack;

  aboutToAppear(): void {
    this.reload();
  }

  async reload(): Promise<void> {
    if (this.loading) {
      return;
    }
    this.loading = true;
    this.error = '';
    try {
      this.stalls = await listStalls();
    } catch {
      // 请求失败时保留已有数据，同时给出可重试的提示
      this.error = '暂时无法读取窗口列表，请确认模拟服务已启动后重试。';
    } finally {
      this.loading = false;
    }
  }

  openMenu(stall: Stall): void {
    this.stack?.pushPath({
      name: 'stall-menu',
      param: stall,
      onPop: () => {
        this.reload();
      }
    });
  }

  @Builder stallCard(stall: Stall) {
    Row({ space: 12 }) {
      if (stall.id === 'stall-1') {
        Image($r('app.media.canteen_hero')).width(76).height(60)
          .objectFit(ImageFit.Cover).borderRadius(12)
      } else {
        Text(stall.name.slice(0, 1)).width(76).height(60).borderRadius(12)
          .textAlign(TextAlign.Center).fontSize(22).fontWeight(FontWeight.Bold)
          .fontColor('#295841').backgroundColor('#E3EBE3')
      }

      Column({ space: 4 }) {
        Text(stall.name).fontSize(17).fontWeight(FontWeight.Medium).fontColor('#1F2A24')
        Text('查看菜单').fontSize(13).fontColor('#526178')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text('›').fontSize(22).fontColor('#9AA6B2')
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }

  build() {
    NavDestination() {
      Column({ space: 16 }) {
        Row() {
          Text('选择食堂窗口').fontSize(28).fontWeight(FontWeight.Bold)
          Blank()
          Button('刷新').enabled(!this.loading).onClick(() => this.reload())
        }
        .width('100%')

        if (this.loading && this.stalls.length === 0) {
          LoadingProgress().width(32).height(32)
        }

        if (this.error) {
          Text(this.error).fontColor('#9C3427')
        }

        if (!this.loading && !this.error && this.stalls.length === 0) {
          Text('暂无可用窗口').fontSize(17).fontColor('#526178').padding(24)
        }

        List({ space: 12 }) {
          ForEach(this.stalls, (stall: Stall) => {
            ListItem() {
              this.stallCard(stall)
            }
            .onClick(() => {
              this.openMenu(stall);
            })
          }, (stall: Stall) => stall.id)
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .padding(20)
      .backgroundColor('#F3F6F2')
    }
    .title('食堂窗口')
    .onReady((context: NavDestinationContext) => {
      this.stack = context.pathStack;
    })
  }
}
