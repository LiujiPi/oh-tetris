import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export const SFX_MOVE: string = 'move';
export const SFX_ROTATE: string = 'rotate';
export const SFX_DROP: string = 'drop';
export const SFX_CLEAR: string = 'clear';
export const SFX_LEVEL: string = 'level';
export const SFX_PAUSE: string = 'pause';
export const SFX_OVER: string = 'over';
export const SFX_RECORD: string = 'record';
export const SFX_APPLAUSE: string = 'applause';

const BGM_FILE: string = 'bgm.wav';
const MOVE_INTERVAL: number = 70;
const LONG_KEYS: string[] = ['record', 'over', 'applause'];

export class AudioManager {
  private pool: media.SoundPool | null = null;
  private player: media.AVPlayer | null = null;
  private longPlayers: Map<string, media.AVPlayer> = new Map<string, media.AVPlayer>();
  private ids: Map<string, number> = new Map<string, number>();
  private files: Map<string, string> = new Map<string, string>();
  private enabled: boolean = true;
  private inited: boolean = false;
  private prepared: boolean = false;
  private bgmWanted: boolean = false;
  private lastMoveAt: number = 0;

  constructor() {
    this.files.set(SFX_MOVE, 'sfx_move.wav');
    this.files.set(SFX_ROTATE, 'sfx_rotate.wav');
    this.files.set(SFX_DROP, 'sfx_harddrop.wav');
    this.files.set(SFX_CLEAR, 'sfx_line_clear.wav');
    this.files.set(SFX_LEVEL, 'sfx_level_up.wav');
    this.files.set(SFX_PAUSE, 'sfx_pause.wav');
    this.files.set(SFX_OVER, 'sfx_gameover.wav');
    this.files.set(SFX_RECORD, 'sfx_record.wav');
    this.files.set(SFX_APPLAUSE, 'sfx_applause.wav');
  }

  init(ctx: common.Context): void {
    if (this.inited) {
      return;
    }
    this.inited = true;
    const info: audio.AudioRendererInfo = {
      usage: audio.StreamUsage.STREAM_USAGE_GAME,
      rendererFlags: 0
    };
    media.createSoundPool(8, info, (err: BusinessError, sp: media.SoundPool) => {
      if (err) {
        console.error('createSoundPool failed: ' + JSON.stringify(err));
        return;
      }
      this.pool = sp;
      this.loadAll(ctx);
    });
    for (let i = 0; i < LONG_KEYS.length; i++) {
      const key = LONG_KEYS[i];
      const file = this.files.get(key);
      if (file !== undefined) {
        this.createLongPlayer(ctx, key, file);
      }
    }
    this.createBgmPlayer(ctx);
  }

  private async createLongPlayer(ctx: common.Context, key: string, file: string): Promise<void> {
    try {
      const p = await media.createAVPlayer();
      this.longPlayers.set(key, p);
      p.on('stateChange', (state: media.AVPlayerState) => {
        console.info('long ' + key + ' state=' + state);
        if (state === 'initialized') {
          p.prepare().catch((e: BusinessError) => {
            console.error('long prepare failed: ' + key + ' ' + JSON.stringify(e));
          });
        }
      });
      p.on('error', (e: BusinessError) => {
        console.error('long player error: ' + key + ' ' + JSON.stringify(e));
      });
      const fd = await ctx.resourceManager.getRawFd(file);
      const desc: media.AVFileDescriptor = {
        fd: fd.fd,
        offset: fd.offset,
        length: fd.length
      };
      p.fdSrc = desc;
    } catch (error) {
      console.error('create long player failed: ' + key + ' ' + JSON.stringify(error));
    }
  }

  private playLong(key: string): void {
    const p = this.longPlayers.get(key);
    if (p === undefined) {
      return;
    }
    p.seek(0);
    setTimeout(() => {
      p.play().catch((e: BusinessError) => {
        console.error('long play failed: ' + key + ' ' + JSON.stringify(e));
      });
    }, 40);
  }

  private async loadAll(ctx: common.Context): Promise<void> {
    const pool = this.pool;
    if (pool === null) {
      return;
    }
    const keys: string[] = [SFX_MOVE, SFX_ROTATE, SFX_DROP, SFX_CLEAR,
      SFX_LEVEL, SFX_PAUSE];
    for (let i = 0; i < keys.length; i++) {
      const key = keys[i];
      const file = this.files.get(key);
      if (file === undefined) {
        continue;
      }
      try {
        const fd = await ctx.resourceManager.getRawFd(file);
        const id = await pool.load(fd.fd, fd.offset, fd.length);
        this.ids.set(key, id);
      } catch (error) {
        console.error('load sfx failed: ' + key + ' ' + JSON.stringify(error));
      }
    }
    console.info('sfx loaded: ' + this.ids.size + '/' + keys.length);
  }

  private async createBgmPlayer(ctx: common.Context): Promise<void> {
    try {
      const p = await media.createAVPlayer();
      this.player = p;
      p.on('stateChange', (state: media.AVPlayerState) => {
        this.onBgmState(state);
      });
      p.on('error', (e: BusinessError) => {
        console.error('bgm error: ' + JSON.stringify(e));
      });
      const fd = await ctx.resourceManager.getRawFd(BGM_FILE);
      const desc: media.AVFileDescriptor = {
        fd: fd.fd,
        offset: fd.offset,
        length: fd.length
      };
      p.fdSrc = desc;
    } catch (error) {
      console.error('create bgm player failed: ' + JSON.stringify(error));
    }
  }

  private onBgmState(state: media.AVPlayerState): void {
    const p = this.player;
    if (p === null) {
      return;
    }
    if (state === 'initialized') {
      p.prepare().catch((e: BusinessError) => {
        console.error('bgm prepare failed: ' + JSON.stringify(e));
      });
    } else if (state === 'prepared') {
      this.prepared = true;
      p.loop = true;
      if (this.bgmWanted && this.enabled) {
        p.play().catch((e: BusinessError) => {
          console.error('bgm play failed: ' + JSON.stringify(e));
        });
      }
    }
  }

  play(key: string): void {
    if (!this.enabled) {
      return;
    }
    if (LONG_KEYS.indexOf(key) >= 0) {
      this.playLong(key);
      return;
    }
    const pool = this.pool;
    if (pool === null) {
      return;
    }
    const id = this.ids.get(key);
    if (id === undefined) {
      console.error('sfx not loaded: ' + key);
      return;
    }
    if (key === SFX_MOVE) {
      const now = Date.now();
      if (now - this.lastMoveAt < MOVE_INTERVAL) {
        return;
      }
      this.lastMoveAt = now;
    }
    const params: media.PlayParameters = {
      loop: 0,
      rate: 1,
      leftVolume: 1,
      rightVolume: 1,
      priority: 0
    };
    pool.play(id, params).catch((e: BusinessError) => {
      console.error('sfx play failed: ' + key + ' ' + JSON.stringify(e));
    });
  }

  startBgm(): void {
    this.bgmWanted = true;
    if (!this.enabled) {
      return;
    }
    this.applyPlay();
  }

  resumeBgm(): void {
    this.startBgm();
  }

  pauseBgm(): void {
    this.bgmWanted = false;
    this.applyPause();
  }

  stopBgm(): void {
    this.bgmWanted = false;
    const p = this.player;
    if (p === null || !this.prepared) {
      return;
    }
    p.pause().catch((e: BusinessError) => {
      console.error('bgm pause failed: ' + JSON.stringify(e));
    });
    p.seek(0);
  }

  setEnabled(on: boolean): void {
    this.enabled = on;
    if (!on) {
      this.applyPause();
    } else if (this.bgmWanted) {
      this.applyPlay();
    }
  }

  isEnabled(): boolean {
    return this.enabled;
  }

  private applyPlay(): void {
    const p = this.player;
    if (p === null || !this.prepared) {
      return;
    }
    p.play().catch((e: BusinessError) => {
      console.error('bgm play failed: ' + JSON.stringify(e));
    });
  }

  private applyPause(): void {
    const p = this.player;
    if (p === null || !this.prepared) {
      return;
    }
    p.pause().catch((e: BusinessError) => {
      console.error('bgm pause failed: ' + JSON.stringify(e));
    });
  }

  release(): void {
    const pool = this.pool;
    if (pool !== null) {
      pool.release().catch((e: BusinessError) => {
        console.error('pool release failed: ' + JSON.stringify(e));
      });
      this.pool = null;
    }
    const p = this.player;
    if (p !== null) {
      p.release().catch((e: BusinessError) => {
        console.error('player release failed: ' + JSON.stringify(e));
      });
      this.player = null;
    }
    this.longPlayers.forEach((lp: media.AVPlayer) => {
      lp.release().catch((e: BusinessError) => {
        console.error('long player release failed: ' + JSON.stringify(e));
      });
    });
    this.longPlayers.clear();
    this.prepared = false;
    this.inited = false;
  }
}
