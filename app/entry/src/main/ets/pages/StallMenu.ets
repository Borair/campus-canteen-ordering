import { dishPhoto } from '../model/FoodPhotos';
import { promptAction } from '@kit.ArkUI';
import { ALL_CATEGORY, dishCategories, filterDishes, Stall } from '../model/Menu';
import { Dish } from '../model/Dish';
import { listStallDishes } from '../services/MenuApi';
import { addToCart, replaceWindow } from '../store/CartBridge';
import { yuan } from '../model/Order';

/**
 * A · 某个窗口的菜单页
 * 验收点：分类切换 + 关键词搜索、加购并更新角标、加载失败可重试、空菜单有提示。
 * 加购走 B 的 CartStore：返回 'window-conflict' 时弹窗确认，确认后 replaceWindow。
 */
@Component
export struct StallMenu {
  stall: Stall = { id: '', name: '' };
  @State private dishes: Dish[] = [];
  @State private loading: boolean = false;
  @State private error: string = '';
  @State private keyword: string = '';
  @State private category: string = ALL_CATEGORY;
  @StorageLink('cartCount') cartCount: number = 0;
  @StorageLink('cartTotalFen') cartTotalFen: number = 0;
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
      this.dishes = await listStallDishes(this.stall.id);
      this.category = ALL_CATEGORY;
    } catch {
      this.error = '菜单加载失败，请检查模拟服务后重试。';
    } finally {
      this.loading = false;
    }
  }

  /** 切换分类时保留关键词，两者共同过滤 */
  private visibleDishes(): Dish[] {
    return filterDishes(this.dishes, this.category, this.keyword);
  }

  private onAdd(dish: Dish): void {
    const result: string = addToCart(dish, 1);
    if (result === 'window-conflict') {
      this.confirmReplaceWindow(dish);
      return;
    }
    if (result === 'unavailable') {
      this.toast('这道菜暂时无法加购');
      return;
    }
    this.toast('已加入购物车，共 ' + this.cartCount + ' 件');
  }

  /** 购物车按窗口结算：有别的窗口的菜时，确认后再清空加入 */
  private confirmReplaceWindow(dish: Dish): void {
    this.getUIContext().getPromptAction().showDialog({
      title: '购物车里有其他窗口的菜',
      message: '购物车按窗口结算，清空后加入「' + dish.name + '」？',
      buttons: [
        { text: '取消', color: '#526178' },
        { text: '清空并加入', color: '#295841' }
      ]
    }).then((data: promptAction.ShowDialogSuccessResponse) => {
      if (data.index === 1) {
        replaceWindow(dish, 1);
        this.toast('已清空并加入「' + dish.name + '」');
      }
    });
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 1200 });
  }

  @Builder categoryBar() {
    Scroll() {
      Row({ space: 8 }) {
        ForEach(dishCategories(this.dishes), (item: string) => {
          Button(item)
            .fontSize(13)
            .height(32)
            .backgroundColor(this.category === item ? '#295841' : '#E3EBE3')
            .fontColor(this.category === item ? Color.White : '#295841')
            .onClick(() => {
              this.category = item;
            })
        }, (item: string) => item)
      }
      .padding({ left: 2, right: 2 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder dishRow(dish: Dish) {
    Row({ space: 12 }) {
      Image(dishPhoto(dish.id)).width(72).height(68)
        .objectFit(ImageFit.Cover).borderRadius(12).opacity(dish.available ? 1 : 0.55)

      Column({ space: 6 }) {
        Row({ space: 8 }) {
          Text(dish.name)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(dish.available ? '#1F2A24' : '#9AA6B2')
            .layoutWeight(1)
            .maxLines(1)
          if (!dish.available) {
            Text('已停售')
              .fontSize(11)
              .fontColor('#9C3427')
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(4)
              .backgroundColor('#FBEDEB')
          }
        }
        .width('100%')

        Row({ space: 8 }) {
          Text(yuan(dish.priceFen)).fontSize(15).fontColor('#295841').fontWeight(FontWeight.Bold)
          Blank()
          Button(dish.available ? '加入购物车' : '不可购买')
            .fontSize(12)
            .height(30)
            .enabled(dish.available)
            .backgroundColor(dish.available ? '#295841' : '#D8DEE3')
            .onClick(() => {
              this.onAdd(dish);
            })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }

  build() {
    NavDestination() {
      Column({ space: 12 }) {
        Row() {
          Column({ space: 4 }) {
            Text(this.stall.name).fontSize(23).fontWeight(FontWeight.Bold).maxLines(2)
            Text('共 ' + this.dishes.length + ' 道菜').fontSize(12).fontColor('#526178')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')

        TextInput({ placeholder: '搜索菜名或分类', text: this.keyword })
          .height(40)
          .fontSize(14).backgroundColor(Color.White).borderRadius(12)
          .onChange((value: string) => {
            this.keyword = value;
          })

        this.categoryBar()

        if (this.loading && this.dishes.length === 0) {
          LoadingProgress().width(32).height(32)
        }

        if (this.error) {
          Text(this.error).fontColor('#9C3427')
          Button('重试').backgroundColor('#E3EBE3').fontColor('#295841').enabled(!this.loading).onClick(() => this.reload())
        }

        if (!this.loading && !this.error && this.dishes.length === 0) {
          Text('该窗口暂无菜品').fontSize(17).fontColor('#526178').padding(24)
        } else if (!this.loading && !this.error && this.visibleDishes().length === 0) {
          Text('没有匹配的菜品，换个关键词试试').fontSize(15).fontColor('#526178').padding(24)
        }

        List({ space: 12 }) {
          ForEach(this.visibleDishes(), (dish: Dish) => {
            ListItem() {
              this.dishRow(dish)
            }
          }, (dish: Dish) => dish.id)
        }
        .width('100%')
        .layoutWeight(1)

        Row({ space: 12 }) {
          Column({ space: 4 }) {
            Text(yuan(this.cartTotalFen)).fontSize(21).fontWeight(FontWeight.Bold).fontColor('#295841')
            Text(this.cartCount > 0 ? `购物车 · ${this.cartCount} 件` : '购物车暂无菜品')
              .fontSize(13).fontColor('#526178')
          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
          Button('去购物车').height(44)
            .backgroundColor(this.cartCount > 0 ? '#295841' : '#E3EBE3')
            .fontColor(this.cartCount > 0 ? Color.White : '#295841')
            .enabled(this.cartCount > 0)
            .onClick(() => this.stack?.pushPath({ name: 'cart' }))
        }.width('100%').padding(12).backgroundColor(Color.White).borderRadius(16)
      }
      .width('100%')
      .height('100%')
      .padding(20)
      .backgroundColor('#F3F6F2')
    }
    .title('菜单')
    .onReady((context: NavDestinationContext) => {
      this.stack = context.pathStack;
    })
  }
}
