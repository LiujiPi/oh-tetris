@Component
export struct ThreeDCircleButton {
  diameter: number = 68;
  iconSize: number = 30;
  iconRes: Resource = $r('app.media.ic_arrow_left');
  topColor: string = '#5EE7FF';
  bottomColor: string = '#0284C7';
  shadowColor: string = '#4D0284C7';
  repeatEnabled: boolean = false;
  holdDelay: number = 320;
  repeatInterval: number = 90;
  onAction: () => void = () => {
  };
  onRepeat: () => void = () => {
  };

  private holdTimer: number = -1;
  private repeatTimer: number = -1;
  private longPressed: boolean = false;
  private pressed: boolean = false;

  aboutToDisappear(): void {
    this.stopRepeat();
  }

  private stopRepeat(): void {
    if (this.holdTimer !== -1) {
      clearTimeout(this.holdTimer);
      this.holdTimer = -1;
    }
    if (this.repeatTimer !== -1) {
      clearInterval(this.repeatTimer);
      this.repeatTimer = -1;
    }
  }

  private handleDown(): void {
    this.longPressed = false;
    this.pressed = true;
    this.stopRepeat();
    if (!this.repeatEnabled) {
      return;
    }
    this.holdTimer = setTimeout(() => {
      this.holdTimer = -1;
      this.longPressed = true;
      this.onRepeat();
      this.repeatTimer = setInterval(() => {
        this.onRepeat();
      }, this.repeatInterval);
    }, this.holdDelay);
  }

  private handleUp(): void {
    const wasPressed = this.pressed;
    this.pressed = false;
    this.stopRepeat();
    if (!wasPressed) {
      return;
    }
    if (!this.longPressed) {
      this.onAction();
    }
    this.longPressed = false;
  }

  private handleCancel(): void {
    this.pressed = false;
    this.stopRepeat();
    this.longPressed = false;
  }

  private onTouchEvent(event: TouchEvent): void {
    if (event.type === TouchType.Down) {
      this.handleDown();
    } else if (event.type === TouchType.Up) {
      this.handleUp();
    } else if (event.type === TouchType.Cancel) {
      this.handleCancel();
    }
  }

  build() {
    Stack() {
      Column()
        .width(this.diameter)
        .height(this.diameter)
        .borderRadius(this.diameter / 2)
        .linearGradient({
          angle: 160,
          colors: [[this.topColor, 0], [this.bottomColor, 0.62], ['#00000059', 1]]
        })
        .shadow({ radius: 12, color: this.shadowColor, offsetX: 0, offsetY: 6 })

      Column()
        .width(this.diameter - 5)
        .height(this.diameter - 5)
        .borderRadius((this.diameter - 5) / 2)
        .border({ width: 1, color: '#4DFFFFFF' })

      Column()
        .width(this.diameter * 0.60)
        .height(this.diameter * 0.30)
        .borderRadius({
          topLeft: this.diameter * 0.30,
          topRight: this.diameter * 0.30,
          bottomLeft: this.diameter * 0.12,
          bottomRight: this.diameter * 0.12
        })
        .linearGradient({ angle: 180, colors: [['#8CFFFFFF', 0], ['#00FFFFFF', 1]] })
        .offset({ x: 0, y: -this.diameter * 0.22 })

      Column()
        .width(this.diameter * 0.66)
        .height(this.diameter * 0.16)
        .borderRadius(this.diameter * 0.08)
        .backgroundColor('#33000000')
        .offset({ x: 0, y: this.diameter * 0.28 })

      Image(this.iconRes)
        .width(this.iconSize)
        .height(this.iconSize)
        .objectFit(ImageFit.Contain)
    }
    .width(this.diameter)
    .height(this.diameter)
    .stateStyles({
      pressed: {
        .scale({ x: 0.93, y: 0.93 })
        .opacity(0.86)
      },
      normal: {
        .scale({ x: 1, y: 1 })
        .opacity(1)
      }
    })
    .onTouch((event: TouchEvent) => {
      this.onTouchEvent(event);
    })
  }
}
