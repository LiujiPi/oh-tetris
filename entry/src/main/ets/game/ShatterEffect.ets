import { ClearCell, PIECE_COLORS } from './TetrisModel';

const GRAVITY: number = 0.45;
const MAX_PARTICLES: number = 240;
const FLASH_DECAY: number = 0.12;

export class ShatterParticle {
  x: number = 0;
  y: number = 0;
  vx: number = 0;
  vy: number = 0;
  size: number = 6;
  color: string = '#FFFFFF';
  life: number = 1;
  decay: number = 0.04;
}

export class ShatterSystem {
  particles: ShatterParticle[] = [];
  flashRows: number[] = [];
  flash: number = 0;

  private randomBetween(min: number, max: number): number {
    return min + Math.random() * (max - min);
  }

  spawn(cells: ClearCell[], cellSize: number): void {
    const rows: number[] = [];
    for (let i = 0; i < cells.length; i++) {
      const cell = cells[i];
      if (rows.indexOf(cell.y) < 0) {
        rows.push(cell.y);
      }
      for (let k = 0; k < 4; k++) {
        if (this.particles.length >= MAX_PARTICLES) {
          break;
        }
        const p = new ShatterParticle();
        p.size = cellSize / 3.2;
        p.x = cell.x * cellSize + this.randomBetween(2, cellSize - p.size - 2);
        p.y = cell.y * cellSize + this.randomBetween(2, cellSize - p.size - 2);
        p.vx = this.randomBetween(-2.4, 2.4);
        p.vy = this.randomBetween(-4.2, -1.6);
        p.life = 1;
        p.decay = this.randomBetween(0.03, 0.055);
        if (cell.kind > 0 && cell.kind < PIECE_COLORS.length) {
          p.color = PIECE_COLORS[cell.kind];
        }
        this.particles.push(p);
      }
    }
    this.flashRows = rows;
    this.flash = 1;
  }

  update(): void {
    for (let i = this.particles.length - 1; i >= 0; i--) {
      const p = this.particles[i];
      p.vy += GRAVITY;
      p.x += p.vx;
      p.y += p.vy;
      p.life -= p.decay;
      if (p.life <= 0) {
        this.particles.splice(i, 1);
      }
    }
    if (this.flash > 0) {
      this.flash -= FLASH_DECAY;
      if (this.flash < 0) {
        this.flash = 0;
      }
    }
  }

  isActive(): boolean {
    return this.particles.length > 0 || this.flash > 0;
  }

  clear(): void {
    this.particles = [];
    this.flashRows = [];
    this.flash = 0;
  }
}
