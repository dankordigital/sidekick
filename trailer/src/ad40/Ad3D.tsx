import React from 'react';
import { AbsoluteFill, Audio, Img, Sequence, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig, Easing } from 'remotion';
import { Icon } from './Ad40';

// Sidekick 4.0's social ad, the 3D cut: 25 s, vertical (1080×1920), 30 fps.
// The website's motion in a video: chrome headings with a sheen, words that
// fall in out of a blur, a variable-weight keyword (Fraunces), devices that
// float and turn in 3D, and numbers that roll like an odometer.

export const FPS3D = 30;
export const DURATION3D = 25 * FPS3D;
const t = (s: number) => Math.round(s * FPS3D);
/** Wide (16:9) or tall (9:16): each scene lays itself out for the frame it's in. */
const useWide = () => { const { width, height } = useVideoConfig(); return width > height; };

const PAGE = '#121212', PANEL = '#1c1c1c', RAISED = '#262626', TEXT = '#f2f2f2', MUTED = '#a1a1a6', GREEN = '#4fcf86', AMBER = '#ffc56b', BLUE = '#5b9dff';
const DISPLAY = 'InterDisplay', BODY = 'Inter';
const out = Easing.bezier(0.16, 1, 0.3, 1), inout = Easing.bezier(0.65, 0, 0.35, 1);
const clamp = { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' } as const;

// ---------------------------------------------------------------- type

/** Glossy chrome text with a sheen passing through (the website's .gl). */
const chrome = (f: number, color = '#ffffff'): React.CSSProperties => ({
  backgroundImage: `linear-gradient(105deg, transparent 42%, #ffffffaa 50%, transparent 58%), linear-gradient(180deg, ${color} 0%, ${color === '#ffffff' ? '#ececec' : color} 48%, ${color === '#ffffff' ? '#9d9da2' : color + 'aa'} 100%)`,
  backgroundSize: '300% 100%, 100% 100%',
  backgroundPosition: `${interpolate((f % 120) / 120, [0, 0.55, 0.85, 1], [160, 160, -60, -60])}% 0, 0 0`,
  WebkitBackgroundClip: 'text',
  backgroundClip: 'text',
  color: 'transparent',
});

/** Words falling into place out of a blur, 140 ms apart (the text-animations skill). */
const Fall: React.FC<{ text: string; start: number; size: number; muted?: boolean; style?: React.CSSProperties }> = ({ text, start, size, muted, style }) => {
  const f = useCurrentFrame();
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'center', columnGap: size * 0.25, fontFamily: DISPLAY, fontWeight: 900, fontSize: size, lineHeight: 1.04, letterSpacing: -size * 0.035, ...style }}>
      {text.split(' ').map((w, i) => {
        const p = interpolate(f - start - i * 4, [0, 16], [0, 1], { ...clamp, easing: out });
        return (
          <span key={i} style={{ display: 'inline-block', paddingBottom: size * 0.08, opacity: p, transform: `translateY(${(1 - p) * -70}px)`, filter: `blur(${(1 - p) * 16}px)`, ...(muted ? { color: MUTED } : chrome(f + i * 6)) }}>
            {w}
          </span>
        );
      })}
    </div>
  );
};

/** A word in Fraunces whose letters sweep thin to heavy once, then rest heavy (the website's variable weight). */
const Weight: React.FC<{ text: string; start: number; size: number; color: string }> = ({ text, start, size, color }) => {
  const f = useCurrentFrame();
  const letters = [...text];
  const p = interpolate(f - start, [0, 42], [0, 1], { ...clamp, easing: inout });
  const pos = p * (letters.length + 3) - 1.5;
  const appear = interpolate(f - start, [0, 12], [0, 1], { ...clamp, easing: out });
  return (
    <span style={{ display: 'inline-flex', opacity: appear, filter: `blur(${(1 - appear) * 12}px)`, transform: `translateY(${(1 - appear) * 30}px)` }}>
      {letters.map((ch, i) => {
        const thin = f < start ? 1 : Math.exp(-((i - pos) ** 2) / 1.6) * (p < 1 ? 1 : 0);
        const w = 860 - 760 * thin;
        return (
          <span key={i} style={{ fontFamily: 'Fraunces', fontSize: size, lineHeight: 1, fontVariationSettings: `'opsz' 144, 'wght' ${w.toFixed(0)}`, color, whiteSpace: 'pre' }}>
            {ch}
          </span>
        );
      })}
    </span>
  );
};

// ---------------------------------------------------------------- numbers that roll

/** A counter whose digits roll like an odometer, blurred while they move. [value] can be fractional while counting. */
const Odo: React.FC<{ value: number; digits: number; size: number; color?: string; weight?: number; family?: string }> = ({ value, digits, size, color = TEXT, weight = 800, family = DISPLAY }) => {
  const f = useCurrentFrame();
  const h = size * 1.1;
  const cols: number[] = [];
  // mechanical odometer: a column turns while the one to its right goes from 9 to 10
  for (let k = 0; k < digits; k++) {
    const place = 10 ** k;
    const whole = Math.floor(value / place);
    const below = (value / place) % 1;
    const rightTurning = k === 0 ? below : Math.max(0, ((value / (place / 10)) % 10) - 9);
    cols.unshift(k === 0 ? value % 10 : (whole % 10) + rightTurning);
  }
  void f;
  return (
    <span style={{ display: 'inline-flex', fontFamily: family, fontWeight: weight, fontSize: size, color, fontVariantNumeric: 'tabular-nums', letterSpacing: -size * 0.02 }}>
      {cols.map((pos, i) => {
        const hide = i < digits - 1 && value < 10 ** (digits - 1 - i) && pos < 0.5; // no leading zeros
        const frac = pos % 1;
        const moving = frac > 0.02 && frac < 0.98;
        return (
          <span key={i} style={{ display: 'inline-block', height: h, overflow: 'hidden', width: hide ? 0 : '0.62em', textAlign: 'center',
            WebkitMaskImage: 'linear-gradient(transparent, #000 22%, #000 78%, transparent)', maskImage: 'linear-gradient(transparent, #000 22%, #000 78%, transparent)' }}>
            <span style={{ display: 'block', transform: `translateY(${-pos * h}px)`, filter: moving ? `blur(${Math.min(6, Math.sin(frac * Math.PI) * 5)}px)` : 'none' }}>
              {[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0].map((d, j) => <span key={j} style={{ display: 'block', height: h, lineHeight: `${h}px` }}>{d}</span>)}
            </span>
          </span>
        );
      })}
    </span>
  );
};

/** Counts up from 0 to [to] once (rolling), starting at [start], over [len] frames. */
const CountUp: React.FC<{ to: number; start: number; len?: number; size: number; color?: string }> = ({ to, start, len = 28, size, color }) => {
  const f = useCurrentFrame();
  const p = interpolate(f - start, [0, len], [0, 1], { ...clamp, easing: out });
  const digits = Math.max(1, String(to).length);
  // a lone 0 still rolls a full turn, so it doesn't just sit there
  const v = to === 0 ? (p < 1 ? (p * 10) % 10 : 0) : p * to;
  return <Odo value={v} digits={digits} size={size} color={color} />;
};

// ---------------------------------------------------------------- devices

/** A phone in 3D: a body with depth, the screen inside. */
const Phone3D: React.FC<{ width: number; children: React.ReactNode; rx: number; ry: number; rz?: number }> = ({ width, children, rx, ry, rz = 0 }) => {
  const h = width * 2.16;
  return (
    <div style={{ width, height: h, transformStyle: 'preserve-3d', transform: `rotateX(${rx}deg) rotateY(${ry}deg) rotateZ(${rz}deg)` }}>
      {/* the side: a few layers behind the front give it thickness */}
      {[1, 2, 3, 4, 5, 6].map((d) => (
        <div key={d} style={{ position: 'absolute', inset: 0, borderRadius: width * 0.15, background: d === 6 ? '#0c0c0d' : '#3a3a3e', transform: `translateZ(${-d * 3}px)` }} />
      ))}
      <div style={{ position: 'absolute', inset: 0, borderRadius: width * 0.15, padding: width * 0.03, background: 'linear-gradient(145deg,#4a4a4e,#1f1f22 40%,#2e2e31)', boxShadow: '0 0 0 2px #5a5a5e inset' }}>
        <div style={{ width: '100%', height: '100%', borderRadius: width * 0.12, overflow: 'hidden', background: PAGE, position: 'relative' }}>{children}</div>
      </div>
      {/* glass reflection */}
      <div style={{ position: 'absolute', inset: 0, borderRadius: width * 0.15, background: `linear-gradient(${110 + ry * 2}deg, transparent 35%, #ffffff12 48%, transparent 60%)`, pointerEvents: 'none' }} />
    </div>
  );
};

/** The phone's Sending screen, built live: the ring fills and the numbers count up. */
const SendingScreen: React.FC<{ p: number; scale: number }> = ({ p, scale }) => {
  const s = (n: number) => n * scale;
  const done = p >= 1;
  const r = s(110), c = 2 * Math.PI * r;
  const mb = p * 47;
  const ring = done ? GREEN : '#f0f0f0';
  return (
    <div style={{ position: 'absolute', inset: 0, padding: `${s(26)}px ${s(20)}px`, fontFamily: BODY, color: TEXT }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: s(12) }}>
        <div style={{ width: s(38), height: s(38), borderRadius: s(19), background: RAISED, display: 'grid', placeItems: 'center', fontSize: s(18), color: MUTED }}>‹</div>
        <div style={{ fontFamily: DISPLAY, fontWeight: 800, fontSize: s(30), letterSpacing: -s(0.6) }}>{done ? 'Sent' : 'Sending'}</div>
      </div>
      <div style={{ display: 'flex', alignItems: 'center', gap: s(12), marginTop: s(18) }}>
        <div style={{ width: s(48), height: s(48), borderRadius: s(14), background: RAISED, display: 'grid', placeItems: 'center' }}><Icon name="monitor" size={s(24)} color={BLUE} /></div>
        <div>
          <div style={{ fontWeight: 600, fontSize: s(19) }}>Gaming PC</div>
          <div style={{ fontSize: s(14), color: GREEN }}>Same Wi-Fi · encrypted</div>
        </div>
      </div>
      <div style={{ position: 'relative', width: r * 2 + s(20), height: r * 2 + s(20), margin: `${s(34)}px auto 0` }}>
        <svg width={r * 2 + s(20)} height={r * 2 + s(20)} style={{ position: 'absolute', inset: 0, transform: 'rotate(-90deg)' }}>
          <circle cx={r + s(10)} cy={r + s(10)} r={r} fill="none" stroke="#ffffff1f" strokeWidth={s(12)} />
          <circle cx={r + s(10)} cy={r + s(10)} r={r} fill="none" stroke={ring} strokeWidth={s(12)} strokeLinecap="round" strokeDasharray={`${c * p} ${c}`} />
        </svg>
        <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>
          {done ? (
            <Icon name="check" size={s(86)} color={GREEN} />
          ) : (
            <span style={{ display: 'flex', alignItems: 'baseline' }}>
              <Odo value={p * 100} digits={3} size={s(64)} />
              <span style={{ fontFamily: DISPLAY, fontWeight: 800, fontSize: s(38), marginLeft: s(2) }}>%</span>
            </span>
          )}
          <div style={{ fontSize: s(15), color: MUTED, marginTop: s(4) }}>{done ? 'On Gaming PC' : 'Sending…'}</div>
        </div>
      </div>
      <div style={{ textAlign: 'center', marginTop: s(18), fontSize: s(19), fontWeight: 600, display: 'flex', justifyContent: 'center', alignItems: 'baseline', gap: s(6) }}>
        <Odo value={mb} digits={2} size={s(19)} weight={600} family={BODY} /> <span>MB of 47 MB</span>
      </div>
      <div style={{ marginTop: s(18), borderRadius: s(20), background: PANEL, padding: s(16), display: 'flex', flexDirection: 'column', gap: s(16) }}>
        {[['Beach day.jpg', 4.8, 0.1], ['Coast walk.mov', 38.4, 0.35], ['Notes.pdf', 3.8, 0.75]].map(([n, size, from]) => {
          const fp = interpolate(p, [from as number, Math.min(1, (from as number) + 0.45)], [0, 1], clamp);
          return (
            <div key={n as string}>
              <div style={{ display: 'flex', alignItems: 'center', gap: s(10) }}>
                <Icon name="photo" size={s(20)} color={MUTED} />
                <div style={{ flex: 1, fontSize: s(16), fontWeight: 600 }}>{n}</div>
                <div style={{ fontSize: s(13), color: fp >= 1 ? GREEN : MUTED }}>{fp >= 1 ? 'sent ✓' : `${size} MB`}</div>
              </div>
              <div style={{ height: s(4), borderRadius: s(2), background: '#ffffff1f', marginTop: s(8), overflow: 'hidden' }}>
                <div style={{ height: '100%', width: `${fp * 100}%`, background: fp >= 1 ? GREEN : '#f0f0f0', borderRadius: s(2) }} />
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
};

/** The computer: Sidekick 4.0's window, floating in 3D. */
const Window3D: React.FC<{ width: number; rx: number; ry: number; glow: number }> = ({ width, rx, ry, glow }) => (
  <div style={{ width, transformStyle: 'preserve-3d', transform: `rotateX(${rx}deg) rotateY(${ry}deg)` }}>
    <div style={{ position: 'absolute', inset: 0, borderRadius: width * 0.03, background: '#0a0a0b', transform: 'translateZ(-14px)' }} />
    <div style={{ borderRadius: width * 0.03, overflow: 'hidden', background: PANEL, boxShadow: `0 0 0 2px #333 inset, 0 0 ${80 * glow}px ${16 * glow}px #ffc56b55` }}>
      <div style={{ height: width * 0.045, background: '#202020', display: 'flex', alignItems: 'center', gap: width * 0.011, paddingLeft: width * 0.02 }}>
        {['#ff5f57', '#febc2e', '#28c840'].map((c) => <i key={c} style={{ width: width * 0.015, height: width * 0.015, borderRadius: 99, background: c, display: 'block' }} />)}
      </div>
      <Img src={staticFile('ad40/1-devices.png')} style={{ width: '100%', display: 'block' }} />
    </div>
  </div>
);

// ---------------------------------------------------------------- scenes

const Fade: React.FC<{ len: number; children: React.ReactNode }> = ({ len, children }) => {
  const f = useCurrentFrame();
  const o = interpolate(f, [len - 9, len], [1, 0], clamp);
  const z = interpolate(f, [len - 9, len], [0, -160], { ...clamp, easing: Easing.in(Easing.cubic) });
  return <AbsoluteFill style={{ opacity: o, transform: `perspective(1400px) translateZ(${z}px)` }}>{children}</AbsoluteFill>;
};

const Hook: React.FC = () => (
  <Fade len={t(3.2)}>
    <AbsoluteFill style={{ justifyContent: 'center', alignItems: 'center', padding: 60, gap: 28 }}>
      <Fall text="AirDrop stops at Apple." start={4} size={100} muted />
      <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 6 }}>
        <Fall text="Sidekick" start={30} size={170} />
        <Weight text="doesn't." start={40} size={190} color={BLUE} />
      </div>
    </AbsoluteFill>
  </Fade>
);

const Send: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const { fps } = useVideoConfig();
  const inP = spring({ frame: f, fps, config: { damping: 20, mass: 1 } });
  const inW = spring({ frame: f - 10, fps, config: { damping: 20 } });
  const p = interpolate(f, [t(0.9), t(4)], [0, 1], { ...clamp, easing: inout });
  const glow = interpolate(f, [t(4), t(4.3), t(5.2)], [0, 1, 0.6], clamp);
  // the camera drifts, so it feels like a room
  const drift = Math.sin(f / 40);
  return (
    <Fade len={t(5.6)}>
      <div style={{ position: 'absolute', left: 60, right: 60, top: w ? 60 : 110, textAlign: 'center' }}>
        <Fall text="Send files from any phone…" start={2} size={w ? 76 : 84} />
      </div>
      <AbsoluteFill style={{ perspective: 1600, perspectiveOrigin: '50% 45%' }}>
        <div style={{ position: 'absolute', left: w ? 880 : 520, top: w ? 250 : 760, transformStyle: 'preserve-3d', transform: `translateX(${(1 - inW) * 600}px) translateZ(-260px)`, opacity: inW }}>
          <Window3D width={w ? 900 : 820} rx={6 + drift * 2} ry={-24 + drift * 3} glow={glow} />
        </div>
        <div style={{ position: 'absolute', left: w ? 360 : 90, top: w ? 200 : 470, transformStyle: 'preserve-3d', transform: `translateY(${(1 - inP) * 900}px)` }}>
          <Phone3D width={w ? 370 : 440} rx={8 - drift * 2} ry={22 + drift * 4} rz={-2}>
            <SendingScreen p={p} scale={w ? 0.91 : 1.08} />
          </Phone3D>
        </div>
        {/* files flying across in an arc */}
        {[0, 1, 2].map((k) => {
          const fl = interpolate(f, [t(1.2 + k * 0.8), t(2.2 + k * 0.8)], [0, 1], { ...clamp, easing: inout });
          if (fl <= 0 || fl >= 1) return null;
          return (
            <div key={k} style={{ position: 'absolute', left: interpolate(fl, [0, 1], w ? [640, 1120] : [380, 820]), top: interpolate(fl, [0, 1], w ? [560, 520] : [930, 1080]) - Math.sin(fl * Math.PI) * (w ? 200 : 260),
              width: 96, height: 112, borderRadius: 20, background: PANEL, border: '2px solid #ffffff30', display: 'grid', placeItems: 'center', boxShadow: '0 20px 50px #000a',
              transform: `scale(${1 - fl * 0.35}) rotate(${fl * 30 - 10}deg) translateZ(${Math.sin(fl * Math.PI) * 200}px)` }}>
              <Icon name="photo" size={50} color={[BLUE, GREEN, AMBER][k]} />
            </div>
          );
        })}
      </AbsoluteFill>
      <Sequence from={t(4)}>
        <Audio src={staticFile('ad40/request.wav')} volume={0.9} />
      </Sequence>
    </Fade>
  );
};

const Accept: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const { fps } = useVideoConfig();
  const s = spring({ frame: f, fps, config: { damping: 18 } });
  const tapAt = t(1.9);
  const tilt = interpolate(f, [0, t(3.5)], [14, -4], clamp);
  const press = interpolate(f - tapAt, [0, 3, 8], [1, 0.95, 1], clamp);
  const ring = interpolate(f - tapAt, [0, 16], [0, 1], clamp);
  const accepted = f >= tapAt + 4;
  return (
    <Fade len={t(3.4)}>
      <div style={{ position: 'absolute', left: w ? 90 : 60, right: w ? 1160 : 60, top: w ? 380 : 150, textAlign: 'center' }}>
        <Fall text="…to any computer." start={0} size={88} />
        <div style={{ marginTop: 14 }}><Fall text="It asks first." start={10} size={64} muted /></div>
      </div>
      <AbsoluteFill style={{ perspective: 1500 }}>
        <div style={{ position: 'absolute', left: w ? 900 : 70, right: w ? 220 : 70, top: w ? 150 : 640, transform: `translateY(${(1 - s) * 500}px) rotateX(${tilt}deg) scale(${press})`, opacity: s, borderRadius: 44, overflow: 'hidden',
          boxShadow: `0 50px 120px #000d, 0 0 0 2px #ffc56b55, 0 0 ${accepted ? 120 : 60}px ${accepted ? 10 : 0}px ${accepted ? '#4fcf8644' : '#ffc56b22'}` }}>
          <Img src={staticFile('ad40/request-sheet.png')} style={{ width: '100%', display: 'block' }} />
        </div>
        {f >= tapAt - 8 && (
          <div style={{ position: 'absolute', left: w ? 900 + 0.734 * 800 : 760, top: w ? 150 + 0.89 * 815 : 1492, width: 130, height: 130, marginLeft: -65, marginTop: -65, borderRadius: 65, border: '6px solid #fff',
            opacity: interpolate(f - tapAt, [-8, 0, 16], [0, 0.95, 0], clamp), transform: `scale(${0.5 + ring})` }} />
        )}
      </AbsoluteFill>
      <Sequence from={tapAt}>
        <Audio src={staticFile('ad40/accept.wav')} volume={0.9} />
      </Sequence>
    </Fade>
  );
};

const Done: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const { fps } = useVideoConfig();
  const s = spring({ frame: f, fps, config: { damping: 14 } });
  const spin = interpolate(f, [0, t(0.9)], [-160, 0], { ...clamp, easing: out });
  const burst = interpolate(f, [t(0.6), t(1.4)], [0, 1], clamp);
  return (
    <Fade len={t(3)}>
      <div style={{ position: 'absolute', left: w ? 120 : 60, right: w ? 1000 : 60, top: w ? 340 : 120, textAlign: 'center' }}>
        <Fall text="Sent." start={0} size={120} />
        <div style={{ marginTop: 4 }}><Weight text="Encrypted." start={10} size={120} color={GREEN} /></div>
      </div>
      <AbsoluteFill style={{ perspective: 1600 }}>
        <div style={{ position: 'absolute', left: w ? 1150 : 300, top: w ? 70 : 520, width: w ? 420 : 480, height: w ? 910 : 1040, borderRadius: 240, border: `4px solid ${GREEN}`, opacity: (1 - burst) * 0.6, transform: `scale(${0.8 + burst * 0.5})` }} />
        <div style={{ position: 'absolute', left: w ? 1180 : 320, top: w ? 110 : 560, transformStyle: 'preserve-3d', transform: `scale(${0.8 + 0.2 * s})`, opacity: s }}>
          <Phone3D width={w ? 370 : 440} rx={6} ry={spin + Math.sin(f / 30) * 6}>
            <SendingScreen p={1} scale={w ? 0.91 : 1.08} />
          </Phone3D>
        </div>
      </AbsoluteFill>
    </Fade>
  );
};

const Numbers: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const stats: [number, string, string][] = [
    [5, 'platforms', 'Windows, Mac, Linux, Android, iPhone'],
    [256, 'bit encryption', 'end to end, AES-256-GCM'],
    [6, 'digits to pair', 'type a code once, done'],
    [0, 'accounts', 'and 0 servers in between'],
  ];
  return (
    <Fade len={t(3.6)}>
      <AbsoluteFill style={{ perspective: 1400, justifyContent: 'center', alignContent: 'center', padding: w ? '0 110px' : '0 70px', gap: 22, ...(w ? { flexDirection: 'row', flexWrap: 'wrap' } : {}) }}>
        {stats.map(([n, what, more], i) => {
          const start = 4 + i * 8;
          const p = interpolate(f - start, [0, 16], [0, 1], { ...clamp, easing: out });
          return (
            <div key={what} style={{ display: 'flex', alignItems: 'center', gap: 34, padding: '26px 36px', borderRadius: 34, background: PANEL, opacity: p, width: w ? 'calc(50% - 11px)' : undefined,
              transform: `translateX(${(1 - p) * 160}px) rotateY(${(1 - p) * -30}deg)`, filter: `blur(${(1 - p) * 8}px)` }}>
              <div style={{ width: 250, display: 'flex', justifyContent: 'flex-end' }}><CountUp to={n} start={start + 4} len={30} size={120} /></div>
              <div>
                <div style={{ fontFamily: DISPLAY, fontWeight: 800, fontSize: 50, letterSpacing: -1.2, color: TEXT }}>{what}</div>
                <div style={{ fontFamily: BODY, fontWeight: 500, fontSize: 28, color: MUTED, marginTop: 4 }}>{more}</div>
              </div>
            </div>
          );
        })}
      </AbsoluteFill>
    </Fade>
  );
};

const AndAlso: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const items: [string, string, string][] = [
    ['pointer', 'Your phone is a touchpad', BLUE],
    ['code', 'Sign-in codes on your computer', GREEN],
    ['bell', 'Ring your lost phone', AMBER],
    ['wifi', 'No Wi-Fi? Still works', '#d6adf2'],
  ];
  return (
    <Fade len={t(2.8)}>
      <AbsoluteFill style={{ perspective: 1400, justifyContent: 'center', alignContent: 'center', padding: w ? '0 130px' : '0 80px', gap: 24, ...(w ? { flexDirection: 'row', flexWrap: 'wrap' } : {}) }}>
        <div style={{ textAlign: 'center', marginBottom: 20, width: '100%' }}><Fall text="And also" start={0} size={80} /></div>
        {items.map(([icon, label, color], i) => {
          const p = interpolate(f - 6 - i * 6, [0, 16], [0, 1], { ...clamp, easing: out });
          return (
            <div key={label} style={{ display: 'flex', alignItems: 'center', gap: 28, padding: '28px 32px', borderRadius: 34, background: PANEL, opacity: p, width: w ? 'calc(50% - 12px)' : undefined,
              transform: `translateY(${(1 - p) * 80}px) rotateX(${(1 - p) * 50}deg)`, filter: `blur(${(1 - p) * 8}px)` }}>
              <span style={{ width: 84, height: 84, borderRadius: 24, display: 'grid', placeItems: 'center', background: color + '22' }}><Icon name={icon} size={46} color={color} /></span>
              <span style={{ fontFamily: DISPLAY, fontWeight: 700, fontSize: 50, letterSpacing: -1.2, color: TEXT }}>{label}</span>
            </div>
          );
        })}
      </AbsoluteFill>
    </Fade>
  );
};

const End: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const { fps } = useVideoConfig();
  const s = spring({ frame: f, fps, config: { damping: 12, mass: 0.9 } });
  const late = (d: number) => interpolate(f, [d, d + 14], [0, 1], { ...clamp, easing: out });
  const shine = interpolate(f, [t(1.6), t(2.4)], [-30, 130], clamp);
  return (
    <AbsoluteFill style={{ perspective: 1400, justifyContent: 'center', alignItems: 'center', gap: w ? 18 : 30, transform: w ? 'scale(0.82)' : undefined }}>
      <div style={{ transformStyle: 'preserve-3d', transform: `rotateY(${(1 - s) * 200}deg) rotateX(${Math.sin(f / 25) * 6}deg) scale(${0.5 + 0.5 * s})` }}>
        <Img src={staticFile('ad40/icon.png')} style={{ width: 310, height: 310, borderRadius: 70, display: 'block', boxShadow: '0 40px 100px #000, 0 0 80px #5b9dff33' }} />
      </div>
      <div style={{ fontFamily: DISPLAY, fontWeight: 900, fontSize: 160, letterSpacing: -6, lineHeight: 1.05, paddingBottom: 10, opacity: late(8), filter: `blur(${(1 - late(8)) * 14}px)`, transform: `translateY(${(1 - late(8)) * 40}px)`, ...chrome(f) }}>Sidekick</div>
      <div style={{ fontFamily: BODY, fontWeight: 600, fontSize: 40, color: MUTED, opacity: late(18) }}>Windows · Mac · Linux · Android · iPhone</div>
      <div style={{ position: 'relative', overflow: 'hidden', marginTop: 28, padding: '28px 58px', borderRadius: 60, background: '#f0f0f0', color: '#141414', fontFamily: DISPLAY, fontWeight: 800, fontSize: 58, letterSpacing: -1,
        opacity: late(28), transform: `scale(${0.85 + 0.15 * spring({ frame: f - 28, fps, config: { damping: 10 } })})` }}>
        getsidekick.app
        <div style={{ position: 'absolute', top: 0, bottom: 0, left: `${shine}%`, width: 90, background: 'linear-gradient(90deg, transparent, #ffffffcc, transparent)', transform: 'skewX(-20deg)' }} />
      </div>
      <Audio src={staticFile('ad40/startup.wav')} volume={0.8} />
    </AbsoluteFill>
  );
};

export const Ad3D: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const vol = (fr: number) => interpolate(fr, [0, t(0.6), DURATION3D - t(1.5), DURATION3D], [0, 0.45, 0.45, 0], clamp);
  return (
    <AbsoluteFill style={{ background: PAGE, overflow: 'hidden' }}>
      {/* moving light, like the website's glow */}
      <AbsoluteFill style={{ background: `radial-gradient(70% 45% at ${50 + Math.sin(f / 45) * 18}% ${32 + Math.cos(f / 60) * 10}%, #5b9dff1e, transparent 70%), radial-gradient(50% 40% at ${30 + Math.cos(f / 55) * 15}% 85%, #4fcf8612, transparent 70%)` }} />
      {/* a faint floor grid in perspective: depth under everything */}
      <AbsoluteFill style={{ perspective: 900, perspectiveOrigin: '50% 30%' }}>
        <div style={{ position: 'absolute', left: -800, right: -800, top: w ? 640 : 1150, height: 1800, transform: `rotateX(72deg) translateY(${(f * 2) % 120}px)`, opacity: 0.18,
          backgroundImage: 'linear-gradient(#ffffff22 2px, transparent 2px), linear-gradient(90deg, #ffffff22 2px, transparent 2px)', backgroundSize: '120px 120px',
          WebkitMaskImage: 'linear-gradient(transparent, #000 30%, #000 60%, transparent)', maskImage: 'linear-gradient(transparent, #000 30%, #000 60%, transparent)' }} />
      </AbsoluteFill>
      <Audio src={staticFile('music.mp3')} volume={vol} />
      <Sequence from={0} durationInFrames={t(3.2)}><Hook /></Sequence>
      <Sequence from={t(3.2)} durationInFrames={t(5.6)}><Send /></Sequence>
      <Sequence from={t(8.8)} durationInFrames={t(3.4)}><Accept /></Sequence>
      <Sequence from={t(12.2)} durationInFrames={t(3)}><Done /></Sequence>
      <Sequence from={t(15.2)} durationInFrames={t(3.6)}><Numbers /></Sequence>
      <Sequence from={t(18.8)} durationInFrames={t(2.8)}><AndAlso /></Sequence>
      <Sequence from={t(21.6)} durationInFrames={t(3.4)}><End /></Sequence>
    </AbsoluteFill>
  );
};
