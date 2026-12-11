export function dishPhoto(id: string): Resource {
  switch (id) {
    case 'dish-1': return $r('app.media.dish_1');
    case 'dish-2': return $r('app.media.dish_2');
    case 'dish-3': return $r('app.media.dish_3');
    case 'dish-4': return $r('app.media.dish_4');
    case 'dish-5': return $r('app.media.dish_5');
    case 'dish-6': return $r('app.media.dish_6');
    case 'dish-7': return $r('app.media.dish_7');
    case 'dish-8': return $r('app.media.dish_8');
    case 'dish-9': return $r('app.media.dish_9');
    case 'dish-10': return $r('app.media.dish_10');
    case 'dish-11': return $r('app.media.dish_11');
    case 'dish-12': return $r('app.media.dish_12');
    case 'dish-13': return $r('app.media.dish_13');
    case 'dish-14': return $r('app.media.dish_14');
    case 'dish-15': return $r('app.media.dish_15');
    case 'dish-16': return $r('app.media.dish_16');
    case 'dish-17': return $r('app.media.dish_17');
    case 'dish-18': return $r('app.media.dish_18');
    case 'dish-19': return $r('app.media.dish_19');
    case 'dish-20': return $r('app.media.dish_20');
    default: return $r('app.media.canteen_hero');
  }
}

export function stallPhoto(id: string): Resource {
  switch (id) {
    case 'stall-1': return $r('app.media.canteen_hero');
    case 'stall-2': return $r('app.media.dish_7');
    case 'stall-3': return $r('app.media.dish_12');
    case 'stall-4': return $r('app.media.dish_16');
    default: return $r('app.media.canteen_hero');
  }
}
