const FW_COLORS: string[] = ['#FFD166', '#EF476F', '#06D6A0', '#4CC9F0', '#F72585', '#FFB703', '#F9C74F'];

export class FwParticle {
  x: number = 0;
  y: number = 0;
  vx: number = 0;
  vy: number = 0;
  life: number = 1;
  size: number = 2;
  color: string = '#FFD166';
}

export class FireworksSystem {
  particles: FwParticle[] = [];
  private width: number = 200;
  private height: number = 400;
  private frame: number = 0;
  private burstFrames: number = 340;
  private running: boolean = false;

  start(w: number, h: number): void {
    this.width = w;
    this.height = h;
    this.particles = [];
    this.frame = 0;
    this.running = true;
    this.burst();
    this.burst();
  }

  stop(): void {
    this.running = false;
    this.particles = [];
  }

  isActive(): boolean {
    return this.running || this.particles.length > 0;
  }

  private burst(): void {
    const cx = this.width * (0.15 + Math.random() * 0.7);
    const cy = this.height * (0.12 + Math.random() * 0.4);
    const color = FW_COLORS[Math.floor(Math.random() * FW_COLORS.length)];
    const count = 32;
    for (let i = 0; i < count; i++) {
      const ang = (Math.PI * 2 * i) / count + Math.random() * 0.25;
      const speed = 1.1 + Math.random() * 2.0;
      const p = new FwParticle();
      p.x = cx;
      p.y = cy;
      p.vx = Math.cos(ang) * speed;
      p.vy = Math.sin(ang) * speed;
      p.life = 1;
      p.size = 2.5 + Math.random() * 2.5;
      p.color = color;
      this.particles.push(p);
    }
  }

  update(): void {
    if (this.running) {
      this.frame++;
      if (this.frame % 20 === 0 && this.frame <= this.burstFrames) {
        this.burst();
      }
      if (this.frame > this.burstFrames) {
        this.running = false;
      }
    }
    for (let i = this.particles.length - 1; i >= 0; i--) {
      const p = this.particles[i];
      p.x += p.vx;
      p.y += p.vy;
      p.vy += 0.055;
      p.vx *= 0.985;
      p.vy *= 0.985;
      p.life -= 0.010;
      if (p.life <= 0 || p.y > this.height) {
        this.particles.splice(i, 1);
      }
    }
  }
}
