export const BOARD_COLS: number = 10;
export const BOARD_ROWS: number = 20;

export const PIECE_I: number = 1;
export const PIECE_O: number = 2;
export const PIECE_T: number = 3;
export const PIECE_S: number = 4;
export const PIECE_Z: number = 5;
export const PIECE_J: number = 6;
export const PIECE_L: number = 7;
export const PIECE_U: number = 8;
export const PIECE_PLUS: number = 9;

export const PIECE_COLORS: string[] = [
  '#000000',
  '#22D3EE',
  '#FACC15',
  '#C084FC',
  '#4ADE80',
  '#F87171',
  '#60A5FA',
  '#FB923C',
  '#F472B6',
  '#A3E635'
];

const KIND_CELLS: number[] = [0, 4, 4, 4, 4, 4, 4, 4, 5, 5];

const SHAPES: number[] = [
  // I
  0, 1, 1, 1, 2, 1, 3, 1,
  2, 0, 2, 1, 2, 2, 2, 3,
  0, 2, 1, 2, 2, 2, 3, 2,
  1, 0, 1, 1, 1, 2, 1, 3,
  // O
  1, 0, 2, 0, 1, 1, 2, 1,
  1, 0, 2, 0, 1, 1, 2, 1,
  1, 0, 2, 0, 1, 1, 2, 1,
  1, 0, 2, 0, 1, 1, 2, 1,
  // T
  1, 0, 0, 1, 1, 1, 2, 1,
  1, 0, 1, 1, 2, 1, 1, 2,
  0, 1, 1, 1, 2, 1, 1, 2,
  1, 0, 0, 1, 1, 1, 1, 2,
  // S
  1, 0, 2, 0, 0, 1, 1, 1,
  1, 0, 1, 1, 2, 1, 2, 2,
  1, 1, 2, 1, 0, 2, 1, 2,
  0, 0, 0, 1, 1, 1, 1, 2,
  // Z
  0, 0, 1, 0, 1, 1, 2, 1,
  2, 0, 1, 1, 2, 1, 1, 2,
  0, 1, 1, 1, 1, 2, 2, 2,
  1, 0, 0, 1, 1, 1, 0, 2,
  // J
  0, 0, 0, 1, 1, 1, 2, 1,
  1, 0, 2, 0, 1, 1, 1, 2,
  0, 1, 1, 1, 2, 1, 2, 2,
  1, 0, 1, 1, 0, 2, 1, 2,
  // L
  2, 0, 0, 1, 1, 1, 2, 1,
  1, 0, 1, 1, 1, 2, 2, 2,
  0, 1, 1, 1, 2, 1, 0, 2,
  0, 0, 1, 0, 1, 1, 1, 2,
  // U
  0, 0, 2, 0, 0, 1, 1, 1, 2, 1,
  0, 0, 1, 0, 0, 1, 0, 2, 1, 2,
  0, 0, 1, 0, 2, 0, 0, 1, 2, 1,
  0, 0, 1, 0, 1, 1, 0, 2, 1, 2,
  // PLUS
  1, 0, 0, 1, 1, 1, 2, 1, 1, 2,
  1, 0, 0, 1, 1, 1, 2, 1, 1, 2,
  1, 0, 0, 1, 1, 1, 2, 1, 1, 2,
  1, 0, 0, 1, 1, 1, 2, 1, 1, 2
];

function shapeBase(kind: number, rot: number): number {
  let base = 0;
  for (let k = 1; k < kind; k++) {
    base += KIND_CELLS[k] * 2 * 4;
  }
  return base + rot * KIND_CELLS[kind] * 2;
}

export class ClearCell {
  x: number = 0;
  y: number = 0;
  kind: number = 0;

  constructor(x: number, y: number, kind: number) {
    this.x = x;
    this.y = y;
    this.kind = kind;
  }
}

export class TetrisGame {
  board: number[] = [];
  curKind: number = PIECE_I;
  curRot: number = 0;
  curX: number = 3;
  curY: number = 0;
  nextKind: number = PIECE_I;
  score: number = 0;
  lines: number = 0;
  level: number = 1;
  over: boolean = false;
  hardMode: boolean = false;
  private bag: number[] = [];
  private pendingClears: ClearCell[] = [];

  constructor() {
    this.reset();
  }

  reset(): void {
    this.board = [];
    for (let i = 0; i < BOARD_ROWS * BOARD_COLS; i++) {
      this.board.push(0);
    }
    this.score = 0;
    this.lines = 0;
    this.level = 1;
    this.over = false;
    this.bag = [];
    this.pendingClears = [];
    this.nextKind = this.takeKind();
    this.spawn();
  }

  private refillBag(): void {
    const arr: number[] = [PIECE_I, PIECE_O, PIECE_T, PIECE_S, PIECE_Z, PIECE_J, PIECE_L];
    if (this.hardMode && Math.random() < 0.55) {
      arr.push(Math.random() < 0.5 ? PIECE_U : PIECE_PLUS);
    }
    for (let i = arr.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      const tmp = arr[i];
      arr[i] = arr[j];
      arr[j] = tmp;
    }
    this.bag = arr;
  }

  private takeKind(): number {
    if (this.bag.length === 0) {
      this.refillBag();
    }
    const k = this.bag.pop();
    return k === undefined ? PIECE_I : k;
  }

  cellsOf(kind: number, rot: number, px: number, py: number): number[] {
    const base = shapeBase(kind, rot);
    const count = KIND_CELLS[kind] * 2;
    const out: number[] = [];
    for (let i = 0; i < count; i += 2) {
      out.push(px + SHAPES[base + i]);
      out.push(py + SHAPES[base + i + 1]);
    }
    return out;
  }

  canPlace(kind: number, rot: number, px: number, py: number): boolean {
    const base = shapeBase(kind, rot);
    const count = KIND_CELLS[kind] * 2;
    for (let i = 0; i < count; i += 2) {
      const x = px + SHAPES[base + i];
      const y = py + SHAPES[base + i + 1];
      if (x < 0 || x >= BOARD_COLS || y >= BOARD_ROWS) {
        return false;
      }
      if (y >= 0 && this.board[y * BOARD_COLS + x] !== 0) {
        return false;
      }
    }
    return true;
  }

  private spawn(): void {
    this.curKind = this.nextKind;
    this.nextKind = this.takeKind();
    this.curRot = 0;
    this.curX = 3;
    this.curY = 0;
    if (!this.canPlace(this.curKind, this.curRot, this.curX, this.curY)) {
      this.over = true;
    }
  }

  move(dx: number): void {
    if (this.over) {
      return;
    }
    if (this.canPlace(this.curKind, this.curRot, this.curX + dx, this.curY)) {
      this.curX += dx;
    }
  }

  rotate(): void {
    if (this.over || this.curKind === PIECE_O || this.curKind === PIECE_PLUS) {
      return;
    }
    const nr = (this.curRot + 1) % 4;
    const kicks: number[] = [0, -1, 1, -2, 2];
    for (let i = 0; i < kicks.length; i++) {
      const nx = this.curX + kicks[i];
      if (this.canPlace(this.curKind, nr, nx, this.curY)) {
        this.curRot = nr;
        this.curX = nx;
        return;
      }
    }
  }

  softDrop(): boolean {
    if (this.over) {
      return false;
    }
    if (this.canPlace(this.curKind, this.curRot, this.curX, this.curY + 1)) {
      this.curY += 1;
      return true;
    }
    this.lockPiece();
    return false;
  }

  hardDrop(): void {
    if (this.over) {
      return;
    }
    let dropped = 0;
    while (this.canPlace(this.curKind, this.curRot, this.curX, this.curY + 1)) {
      this.curY += 1;
      dropped++;
    }
    this.score += dropped * 2;
    this.lockPiece();
  }

  ghostY(): number {
    let y = this.curY;
    while (this.canPlace(this.curKind, this.curRot, this.curX, y + 1)) {
      y++;
    }
    return y;
  }

  private lockPiece(): void {
    const base = shapeBase(this.curKind, this.curRot);
    const count = KIND_CELLS[this.curKind] * 2;
    for (let i = 0; i < count; i += 2) {
      const x = this.curX + SHAPES[base + i];
      const y = this.curY + SHAPES[base + i + 1];
      if (x >= 0 && x < BOARD_COLS && y >= 0 && y < BOARD_ROWS) {
        this.board[y * BOARD_COLS + x] = this.curKind;
      }
    }
    this.clearLines();
    this.spawn();
  }

  private clearLines(): void {
    let cleared = 0;
    for (let r = BOARD_ROWS - 1; r >= 0; r--) {
      let full = true;
      for (let c = 0; c < BOARD_COLS; c++) {
        if (this.board[r * BOARD_COLS + c] === 0) {
          full = false;
          break;
        }
      }
      if (full) {
        for (let c = 0; c < BOARD_COLS; c++) {
          this.pendingClears.push(new ClearCell(c, r, this.board[r * BOARD_COLS + c]));
        }
        this.board.splice(r * BOARD_COLS, BOARD_COLS);
        for (let k = 0; k < BOARD_COLS; k++) {
          this.board.unshift(0);
        }
        cleared++;
        r++;
      }
    }
    if (cleared <= 0) {
      return;
    }
    let pts = 0;
    if (cleared === 1) {
      pts = 100;
    } else if (cleared === 2) {
      pts = 300;
    } else if (cleared === 3) {
      pts = 500;
    } else {
      pts = 800;
    }
    this.score += pts * this.level;
    this.lines += cleared;
    const newLevel = Math.floor(this.lines / 10) + 1;
    if (newLevel > this.level) {
      this.level = newLevel;
    }
  }

  consumeClearCells(): ClearCell[] {
    const out: ClearCell[] = this.pendingClears;
    this.pendingClears = [];
    return out;
  }

  renderGrid(): number[] {
    const out: number[] = [];
    for (let i = 0; i < this.board.length; i++) {
      out.push(this.board[i]);
    }
    if (!this.over) {
      const base = shapeBase(this.curKind, this.curRot);
      const count = KIND_CELLS[this.curKind] * 2;
      for (let i = 0; i < count; i += 2) {
        const x = this.curX + SHAPES[base + i];
        const y = this.curY + SHAPES[base + i + 1];
        if (x >= 0 && x < BOARD_COLS && y >= 0 && y < BOARD_ROWS) {
          out[y * BOARD_COLS + x] = this.curKind;
        }
      }
    }
    return out;
  }
}
