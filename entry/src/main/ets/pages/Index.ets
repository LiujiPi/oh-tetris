import { BOARD_COLS, BOARD_ROWS, ClearCell, PIECE_COLORS, TetrisGame } from '../game/TetrisModel';
import { ShatterSystem } from '../game/ShatterEffect';
import { FireworksSystem, FwParticle } from '../game/Fireworks';
import {
  AudioManager,
  SFX_APPLAUSE,
  SFX_CLEAR,
  SFX_DROP,
  SFX_LEVEL,
  SFX_MOVE,
  SFX_OVER,
  SFX_PAUSE,
  SFX_RECORD,
  SFX_ROTATE
} from '../audio/AudioManager';
import { ThreeDCircleButton } from '../components/ThreeDCircleButton';

const CELL: number = 20;
const NEXT_CELL: number = 16;
const PANEL_BG: string = '#0F1A2C';
const PANEL_BORDER: string = '#1B2B45';
const BEST_KEY: string = 'tetris_best_score';
const BEST_HARD_KEY: string = 'tetris_best_score_hard';

PersistentStorage.persistProp(BEST_KEY, 0);
PersistentStorage.persistProp(BEST_HARD_KEY, 0);

@Entry
@Component
struct Index {
  private game: TetrisGame = new TetrisGame();
  private shatter: ShatterSystem = new ShatterSystem();
  private fw: FireworksSystem = new FireworksSystem();
  private audio: AudioManager = new AudioManager();
  private boardCtx: CanvasRenderingContext2D =
    new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private nextCtx: CanvasRenderingContext2D =
    new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private fwCtx: CanvasRenderingContext2D =
    new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private timerId: number = -1;
  private fxTimer: number = -1;
  private dropTimer: number = -1;
  private fwTimer: number = -1;
  private fwReady: boolean = false;
  private recordBroken: boolean = false;
  private boardReady: boolean = false;
  private nextReady: boolean = false;
  private overNotified: boolean = false;
  private recordNotified: boolean = false;
  private prevLevel: number = 1;

  @State score: number = 0;
  @State lines: number = 0;
  @State level: number = 1;
  @State over: boolean = false;
  @State paused: boolean = false;
  @State started: boolean = false;
  @State soundOn: boolean = true;
  @State speedText: string = '1.0';
  @State hardMode: boolean = false;
  @StorageLink(BEST_KEY) bestScore: number = 0;
  @StorageLink(BEST_HARD_KEY) bestHardScore: number = 0;

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext();
    if (ctx !== undefined) {
      this.audio.init(ctx);
    }
    this.audio.setEnabled(this.soundOn);
    this.game.reset();
    this.sync();
  }

  aboutToDisappear(): void {
    this.clearTimer();
    this.clearFxTimer();
    this.clearDropTimer();
    this.clearFwTimer();
    this.shatter.clear();
    this.fw.stop();
    this.audio.release();
  }

  onPageShow(): void {
    if (this.started && !this.paused && !this.over) {
      this.schedule();
      this.audio.resumeBgm();
    }
  }

  onPageHide(): void {
    this.clearTimer();
    this.clearDropTimer();
    this.audio.pauseBgm();
  }

  private delay(): number {
    let d = 850 - (this.level - 1) * 70;
    if (d < 150) {
      d = 150;
    }
    return d;
  }

  private clearTimer(): void {
    if (this.timerId !== -1) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }
  }

  private clearFxTimer(): void {
    if (this.fxTimer !== -1) {
      clearInterval(this.fxTimer);
      this.fxTimer = -1;
    }
  }

  private clearDropTimer(): void {
    if (this.dropTimer !== -1) {
      clearInterval(this.dropTimer);
      this.dropTimer = -1;
    }
  }

  private finishDropNow(): void {
    if (this.dropTimer === -1) {
      return;
    }
    this.clearDropTimer();
    this.game.softDrop();
    this.sync();
  }

  private clearFwTimer(): void {
    if (this.fwTimer !== -1) {
      clearInterval(this.fwTimer);
      this.fwTimer = -1;
    }
  }

  private drawFireworks(): void {
    if (!this.fwReady) {
      return;
    }
    const ctx = this.fwCtx;
    ctx.clearRect(0, 0, BOARD_COLS * CELL, BOARD_ROWS * CELL);
    const list: FwParticle[] = this.fw.particles;
    for (let i = 0; i < list.length; i++) {
      const p = list[i];
      const a = p.life > 0 ? p.life : 0;
      ctx.globalAlpha = a > 0.25 ? 0.25 : a;
      ctx.fillStyle = p.color;
      ctx.fillRect(p.x - p.size * 1.4, p.y - p.size * 1.4, p.size * 2.8, p.size * 2.8);
      ctx.globalAlpha = a;
      ctx.fillRect(p.x - p.size / 2, p.y - p.size / 2, p.size, p.size);
    }
    ctx.globalAlpha = 1;
  }

  private startCelebrate(): void {
    this.clearFwTimer();
    this.fw.start(BOARD_COLS * CELL, BOARD_ROWS * CELL);
    this.fwTimer = setInterval(() => {
      this.fw.update();
      this.drawFireworks();
      if (!this.fw.isActive()) {
        this.clearFwTimer();
        this.drawFireworks();
      }
    }, 16);
  }

  private stopCelebrate(): void {
    this.clearFwTimer();
    this.fw.stop();
    this.drawFireworks();
  }

  private schedule(): void {
    this.clearTimer();
    if (!this.started || this.over || this.paused) {
      return;
    }
    this.timerId = setTimeout(() => {
      this.timerId = -1;
      this.tick();
    }, this.delay());
  }

  private tick(): void {
    if (!this.started || this.over || this.paused) {
      return;
    }
    this.game.softDrop();
    this.sync();
    if (!this.over) {
      this.schedule();
    }
  }

  private sync(): void {
    this.score = this.game.score;
    this.lines = this.game.lines;
    this.level = this.game.level;
    this.over = this.game.over;
    this.speedText = (850 / this.delay()).toFixed(1);

    const cells: ClearCell[] = this.game.consumeClearCells();
    if (cells.length > 0) {
      this.shatter.spawn(cells, CELL);
      this.audio.play(SFX_CLEAR);
      this.startShatterLoop();
    }

    if (this.level > this.prevLevel) {
      this.prevLevel = this.level;
      this.audio.play(SFX_LEVEL);
    }

    if (this.score > this.bestOf()) {
      if (this.hardMode) {
        this.bestHardScore = this.score;
      } else {
        this.bestScore = this.score;
      }
      if (!this.recordNotified) {
        this.recordNotified = true;
        this.recordBroken = true;
        console.info('tetris record broken: ' + this.score);
        this.audio.play(SFX_RECORD);
      }
    }

    if (this.over && !this.overNotified) {
      this.overNotified = true;
      this.clearTimer();
      this.audio.stopBgm();
      this.audio.play(SFX_OVER);
      if (this.recordBroken) {
        this.startCelebrate();
        setTimeout(() => {
          this.audio.play(SFX_APPLAUSE);
        }, 700);
      }
    }

    this.drawBoard();
    this.drawNext();
  }

  private startShatterLoop(): void {
    if (this.fxTimer !== -1) {
      return;
    }
    this.fxTimer = setInterval(() => {
      this.shatter.update();
      this.drawBoard();
      if (!this.shatter.isActive()) {
        this.clearFxTimer();
        this.shatter.clear();
        this.drawBoard();
      }
    }, 16);
  }

  private doMove(dx: number): void {
    if (!this.started || this.over || this.paused || this.dropTimer !== -1) {
      return;
    }
    this.game.move(dx);
    this.audio.play(SFX_MOVE);
    this.drawBoard();
  }

  private doRotate(): void {
    if (!this.started || this.over || this.paused || this.dropTimer !== -1) {
      return;
    }
    this.game.rotate();
    this.audio.play(SFX_ROTATE);
    this.drawBoard();
  }

  private doSoftDrop(): void {
    if (!this.started || this.over || this.paused || this.dropTimer !== -1) {
      return;
    }
    this.game.softDrop();
    this.sync();
    this.schedule();
  }

  private doHardDrop(): void {
    if (!this.started || this.over || this.paused || this.dropTimer !== -1) {
      return;
    }
    const target = this.game.ghostY();
    const dist = target - this.game.curY;
    if (dist <= 0) {
      this.game.softDrop();
      this.audio.play(SFX_DROP);
      this.sync();
      this.schedule();
      return;
    }
    this.clearTimer();
    this.game.score += dist * 2;
    this.dropTimer = setInterval(() => {
      if (!this.started || this.over || this.paused) {
        this.clearDropTimer();
        return;
      }
      if (this.game.curY < target) {
        this.game.curY += 1;
        this.drawBoard();
        return;
      }
      this.clearDropTimer();
      this.game.softDrop();
      this.audio.play(SFX_DROP);
      this.sync();
      this.schedule();
    }, 12);
  }

  private togglePause(): void {
    if (!this.started || this.over) {
      return;
    }
    this.finishDropNow();
    this.paused = !this.paused;
    if (this.paused) {
      this.clearTimer();
      this.audio.pauseBgm();
    } else {
      this.schedule();
      this.audio.resumeBgm();
    }
    this.audio.play(SFX_PAUSE);
  }

  private toggleSound(): void {
    this.soundOn = !this.soundOn;
    this.audio.setEnabled(this.soundOn);
  }

  private onStartPause(): void {
    if (!this.started || this.over) {
      this.startGame();
      return;
    }
    this.togglePause();
  }

  private bestOf(): number {
    return this.hardMode ? this.bestHardScore : this.bestScore;
  }

  private setHardMode(on: boolean): void {
    if (this.started && !this.over) {
      return;
    }
    this.hardMode = on;
    this.resetGame();
  }

  private resetGame(): void {
    this.clearTimer();
    this.clearFxTimer();
    this.clearDropTimer();
    this.stopCelebrate();
    this.shatter.clear();
    this.game.hardMode = this.hardMode;
    this.game.reset();
    this.started = false;
    this.paused = false;
    this.over = false;
    this.overNotified = false;
    this.recordNotified = false;
    this.recordBroken = false;
    this.prevLevel = 1;
    this.sync();
    this.audio.stopBgm();
  }

  private startGame(): void {
    this.clearTimer();
    this.clearFxTimer();
    this.clearDropTimer();
    this.stopCelebrate();
    this.shatter.clear();
    this.game.hardMode = this.hardMode;
    this.game.reset();
    this.started = true;
    this.paused = false;
    this.over = false;
    this.overNotified = false;
    this.recordNotified = false;
    this.recordBroken = false;
    this.prevLevel = 1;
    this.sync();
    this.audio.startBgm();
    this.schedule();
  }

  private paintCell(ctx: CanvasRenderingContext2D, gx: number, gy: number, color: string): void {
    const x = gx * CELL;
    const y = gy * CELL;
    ctx.fillStyle = color;
    ctx.fillRect(x + 1, y + 1, CELL - 2, CELL - 2);
    ctx.fillStyle = 'rgba(255,255,255,0.25)';
    ctx.fillRect(x + 1, y + 1, CELL - 2, 3);
    ctx.fillStyle = 'rgba(0,0,0,0.20)';
    ctx.fillRect(x + 1, y + CELL - 4, CELL - 2, 3);
  }

  private paintGhost(ctx: CanvasRenderingContext2D): void {
    const pts = this.game.cellsOf(this.game.curKind, this.game.curRot,
      this.game.curX, this.game.ghostY());
    ctx.strokeStyle = 'rgba(148,163,184,0.55)';
    ctx.lineWidth = 1.5;
    for (let i = 0; i < pts.length; i += 2) {
      const cx = pts[i];
      const cy = pts[i + 1];
      if (cy < 0 || cy >= BOARD_ROWS || cx < 0 || cx >= BOARD_COLS) {
        continue;
      }
      ctx.strokeRect(cx * CELL + 2.5, cy * CELL + 2.5, CELL - 5, CELL - 5);
    }
  }

  private drawShatter(ctx: CanvasRenderingContext2D): void {
    if (this.shatter.flash > 0) {
      const alpha = this.shatter.flash * 0.55;
      ctx.fillStyle = `rgba(255,255,255,${alpha})`;
      for (let i = 0; i < this.shatter.flashRows.length; i++) {
        ctx.fillRect(0, this.shatter.flashRows[i] * CELL, BOARD_COLS * CELL, CELL);
      }
    }
    for (let i = 0; i < this.shatter.particles.length; i++) {
      const p = this.shatter.particles[i];
      ctx.globalAlpha = p.life;
      ctx.fillStyle = p.color;
      ctx.fillRect(p.x, p.y, p.size, p.size);
    }
    ctx.globalAlpha = 1;
  }

  private drawBoard(): void {
    if (!this.boardReady) {
      return;
    }
    const ctx = this.boardCtx;
    const w = BOARD_COLS * CELL;
    const h = BOARD_ROWS * CELL;
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = '#0B1220';
    ctx.fillRect(0, 0, w, h);

    ctx.strokeStyle = '#1E293B';
    ctx.lineWidth = 1;
    for (let c = 1; c < BOARD_COLS; c++) {
      ctx.beginPath();
      ctx.moveTo(c * CELL + 0.5, 0);
      ctx.lineTo(c * CELL + 0.5, h);
      ctx.stroke();
    }
    for (let r = 1; r < BOARD_ROWS; r++) {
      ctx.beginPath();
      ctx.moveTo(0, r * CELL + 0.5);
      ctx.lineTo(w, r * CELL + 0.5);
      ctx.stroke();
    }

    if (this.started && !this.over) {
      this.paintGhost(ctx);
    }

    const grid: number[] = this.started ? this.game.renderGrid() : this.game.board;
    for (let r = 0; r < BOARD_ROWS; r++) {
      for (let c = 0; c < BOARD_COLS; c++) {
        const v = grid[r * BOARD_COLS + c];
        if (v !== 0) {
          this.paintCell(ctx, c, r, PIECE_COLORS[v]);
        }
      }
    }

    this.drawShatter(ctx);
  }

  private drawNext(): void {
    if (!this.nextReady) {
      return;
    }
    const ctx = this.nextCtx;
    const w = 4 * NEXT_CELL;
    const h = 4 * NEXT_CELL;
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = '#0B1220';
    ctx.fillRect(0, 0, w, h);

    const pts = this.game.cellsOf(this.game.nextKind, 0, 0, 0);
    let minX = 9;
    let maxX = -9;
    let minY = 9;
    let maxY = -9;
    for (let i = 0; i < pts.length; i += 2) {
      const x = pts[i];
      const y = pts[i + 1];
      if (x < minX) {
        minX = x;
      }
      if (x > maxX) {
        maxX = x;
      }
      if (y < minY) {
        minY = y;
      }
      if (y > maxY) {
        maxY = y;
      }
    }
    const offX = (4 - (maxX - minX + 1)) / 2 - minX;
    const offY = (4 - (maxY - minY + 1)) / 2 - minY;
    ctx.fillStyle = PIECE_COLORS[this.game.nextKind];
    for (let i = 0; i < pts.length; i += 2) {
      const gx = (pts[i] + offX) * NEXT_CELL;
      const gy = (pts[i + 1] + offY) * NEXT_CELL;
      ctx.fillRect(gx + 1, gy + 1, NEXT_CELL - 2, NEXT_CELL - 2);
    }
  }

  @Builder
  StatusBar() {
    Row() {
      Column() {
        Text('俄罗斯方块')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#E5EDF7')
        Text('BLOCK STACK')
          .fontSize(9)
          .letterSpacing(1.5)
          .fontColor('#4A5C74')
          .margin({ top: 1 })
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Row() {
        Image($r('app.media.ic_speed'))
          .width(14)
          .height(14)
        Text(`×${this.speedText}`)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#22D3EE')
          .margin({ left: 4 })
      }
      .padding({ left: 8, right: 10, top: 5, bottom: 5 })
      .borderRadius(999)
      .backgroundColor('#12233A')
      .border({ width: 1, color: '#1E3A5F' })
      .margin({ right: 10 })

      if (this.soundOn) {
        ThreeDCircleButton({
          diameter: 34,
          iconSize: 18,
          iconRes: $r('app.media.ic_sound_on'),
          topColor: '#67E8F9',
          bottomColor: '#0891B2',
          shadowColor: '#400891B2',
          repeatEnabled: false,
          onAction: () => {
            this.toggleSound();
          }
        })
      } else {
        ThreeDCircleButton({
          diameter: 34,
          iconSize: 18,
          iconRes: $r('app.media.ic_sound_off'),
          topColor: '#64748B',
          bottomColor: '#334155',
          shadowColor: '#40334155',
          repeatEnabled: false,
          onAction: () => {
            this.toggleSound();
          }
        })
      }
    }
    .width('100%')
    .height(46)
    .padding({ left: 14, right: 6 })
    .borderRadius(23)
    .backgroundColor(PANEL_BG)
    .border({ width: 1, color: PANEL_BORDER })
  }

  @Builder
  KeyHint() {
    Stack() {
      Column()
        .width(26)
        .height(26)
        .borderRadius(13)
        .linearGradient({
          angle: 160,
          colors: [['#FF6B6B', 0], ['#8E0F0F', 0.62], ['#00000059', 1]]
        })
      Image($r('app.media.ic_play'))
        .width(12)
        .height(12)
        .objectFit(ImageFit.Contain)
    }
    .width(26)
    .height(26)
  }

  @Builder
  BoardArea() {
    Row({ space: 10 }) {
      Stack() {
        Canvas(this.boardCtx)
          .width(BOARD_COLS * CELL)
          .height(BOARD_ROWS * CELL)
          .onReady(() => {
            this.boardReady = true;
            this.drawBoard();
          })

        Canvas(this.fwCtx)
          .width(BOARD_COLS * CELL)
          .height(BOARD_ROWS * CELL)
          .hitTestBehavior(HitTestMode.None)
          .zIndex(10)
          .onReady(() => {
            this.fwReady = true;
          })

        if (this.over) {
          Column({ space: 12 }) {
            Text('游戏结束')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FF6B6B')
            if (this.recordBroken) {
              Text('新纪录！')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FBBF24')
            }
            Text(`最终得分 ${this.score}`)
              .fontSize(14)
              .fontColor('#CBD5E1')
            Text(`最高分 ${this.bestOf()}`)
              .fontSize(12)
              .fontColor('#FBBF24')
            Button('开始')
              .height(40)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .backgroundColor('#E53935')
              .borderRadius(10)
              .padding({ left: 28, right: 28 })
              .margin({ top: 4 })
              .onClick(() => {
                this.startGame();
              })
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#E60B1220')
        } else if (this.paused) {
          Column({ space: 12 }) {
            Text('已暂停')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor('#93C5FD')
            Row({ space: 3 }) {
              Text('点击')
                .fontSize(12)
                .fontColor('#93A4BC')
              this.KeyHint()
              Text('继续')
                .fontSize(12)
                .fontColor('#93A4BC')
            }
            .alignItems(VerticalAlign.Center)
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#B30B1220')
        } else if (!this.started) {
          Column({ space: 10 }) {
            Text('准备开始')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor('#E5EDF7')
            Row({ space: 3 }) {
              Text('点击')
                .fontSize(13)
                .fontColor('#93A4BC')
              this.KeyHint()
              Text('开始游戏')
                .fontSize(13)
                .fontColor('#93A4BC')
            }
            .alignItems(VerticalAlign.Center)
            Text(`最高分 ${this.bestOf()}`)
              .fontSize(12)
              .fontColor('#FBBF24')
              .margin({ top: 2 })
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#99070D18')
        }
      }
      .width(BOARD_COLS * CELL)
      .height(BOARD_ROWS * CELL)
      .clip(true)
      .borderRadius(12)
      .border({ width: 2, color: '#1E293B' })

      Column({ space: 6 }) {
        Text('下一个')
          .fontSize(12)
          .fontColor('#94A3B8')

        Column() {
          Canvas(this.nextCtx)
            .width(4 * NEXT_CELL)
            .height(4 * NEXT_CELL)
            .onReady(() => {
              this.nextReady = true;
              this.drawNext();
            })
        }
        .padding(5)
        .borderRadius(10)
        .backgroundColor('#0B1220')

        Column({ space: 2 }) {
          Text(`${this.score}`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#22D3EE')
          Text('分数')
            .fontSize(11)
            .fontColor('#64748B')
        }
        .width('100%')
        .padding({ top: 5, bottom: 5 })
        .borderRadius(10)
        .backgroundColor('#111C30')

        Column({ space: 2 }) {
          Text(`${this.lines}`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#4ADE80')
          Text('行数')
            .fontSize(11)
            .fontColor('#64748B')
        }
        .width('100%')
        .padding({ top: 5, bottom: 5 })
        .borderRadius(10)
        .backgroundColor('#111C30')

        Column({ space: 2 }) {
          Text(`${this.level}`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FB923C')
          Text('等级')
            .fontSize(11)
            .fontColor('#64748B')
        }
        .width('100%')
        .padding({ top: 5, bottom: 5 })
        .borderRadius(10)
        .backgroundColor('#111C30')

        Column({ space: 2 }) {
          Text(`${this.bestOf()}`)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FBBF24')
          Text('最高')
            .fontSize(11)
            .fontColor('#64748B')
        }
        .width('100%')
        .padding({ top: 5, bottom: 5 })
        .borderRadius(10)
        .backgroundColor('#111C30')

        Row({ space: 6 }) {
          Toggle({ type: ToggleType.Switch, isOn: this.hardMode })
            .selectedColor('#F472B6')
            .switchPointColor('#FFFFFF')
            .width(54)
            .height(32)
            .enabled(!this.started || this.over)
            .onChange((isOn: boolean) => {
              this.setHardMode(isOn);
            })
          Text(this.hardMode ? '高难度' : '标准')
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.hardMode ? '#F472B6' : '#22D3EE')
            .width(40)
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .margin({ top: 6 })
        .alignItems(VerticalAlign.Center)
      }
      .layoutWeight(1)
      .height(BOARD_ROWS * CELL)
      .alignItems(HorizontalAlign.Center)
      .justifyContent(FlexAlign.Start)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .margin({ top: 12 })
  }

  @Builder
  Controls() {
    Row() {
      Column() {
        Row({ space: 16 }) {
          ThreeDCircleButton({
            diameter: 68,
            iconSize: 30,
            iconRes: $r('app.media.ic_arrow_left'),
            topColor: '#5EE7FF',
            bottomColor: '#0284C7',
            shadowColor: '#4D0284C7',
            repeatEnabled: true,
            holdDelay: 260,
            repeatInterval: 80,
            onAction: () => {
              this.doMove(-1);
            },
            onRepeat: () => {
              this.doMove(-1);
            }
          })
          ThreeDCircleButton({
            diameter: 68,
            iconSize: 30,
            iconRes: $r('app.media.ic_arrow_right'),
            topColor: '#5EE7FF',
            bottomColor: '#0284C7',
            shadowColor: '#4D0284C7',
            repeatEnabled: true,
            holdDelay: 260,
            repeatInterval: 80,
            onAction: () => {
              this.doMove(1);
            },
            onRepeat: () => {
              this.doMove(1);
            }
          })
        }

        Row({ space: 16 }) {
          ThreeDCircleButton({
            diameter: 58,
            iconSize: 26,
            iconRes: $r('app.media.ic_reset'),
            topColor: '#CBD5E1',
            bottomColor: '#334155',
            shadowColor: '#40334155',
            repeatEnabled: false,
            onAction: () => {
              this.resetGame();
            }
          })
          if (!this.started || this.over || this.paused) {
            ThreeDCircleButton({
              diameter: 58,
              iconSize: 24,
              iconRes: $r('app.media.ic_play'),
              topColor: '#FF6B6B',
              bottomColor: '#8E0F0F',
              shadowColor: '#4DE53935',
              repeatEnabled: false,
              onAction: () => {
                this.onStartPause();
              }
            })
          } else {
            ThreeDCircleButton({
              diameter: 58,
              iconSize: 24,
              iconRes: $r('app.media.ic_pause'),
              topColor: '#FF6B6B',
              bottomColor: '#8E0F0F',
              shadowColor: '#4DE53935',
              repeatEnabled: false,
              onAction: () => {
                this.onStartPause();
              }
            })
          }
        }
        .margin({ top: 24 })
      }
      .width(152)
      .padding({ top: 40 })
      .alignItems(HorizontalAlign.Center)

      Blank()

      Stack() {
        Column() {
          ThreeDCircleButton({
            diameter: 70,
            iconSize: 34,
            iconRes: $r('app.media.ic_rotate'),
            topColor: '#D8B4FE',
            bottomColor: '#7C3AED',
            shadowColor: '#4D7C3AED',
            repeatEnabled: false,
            onAction: () => {
              this.doRotate();
            }
          })
        }
        .offset({ x: 70, y: 40 })

        Column() {
          ThreeDCircleButton({
            diameter: 70,
            iconSize: 34,
            iconRes: $r('app.media.ic_drop'),
            topColor: '#FDBA74',
            bottomColor: '#EA580C',
            shadowColor: '#4DEA580C',
            repeatEnabled: true,
            holdDelay: 300,
            repeatInterval: 60,
            onAction: () => {
              this.doHardDrop();
            },
            onRepeat: () => {
              this.doSoftDrop();
            }
          })
        }
        .offset({ x: 0, y: 126 })
      }
      .width(140)
      .height(210)
      .alignContent(Alignment.TopStart)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .margin({ top: 16 })
  }

  build() {
    Scroll() {
      Column() {
        this.StatusBar()
        this.BoardArea()
        this.Controls()
      }
      .width('100%')
      .padding({ top: 10, bottom: 16, left: 12, right: 12 })
      .constraintSize({ minHeight: '100%' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#070D18')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
  }
}
