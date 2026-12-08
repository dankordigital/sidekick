import React from 'react';
import { AbsoluteFill, Audio, Img, Sequence, interpolate, spring, staticFile, useCurrentFrame, useVideoConfig, Easing } from 'remotion';

// Sidekick 4.0's social ad: 20 s, vertical (1080×1920), 30 fps.
// The app's real 4.0 screens (CI renders), its own sounds, the trailer's music.
// Story: AirDrop stops at Apple → send from a phone → the computer asks →
// Accept → sent → what else it does → Sidekick, everywhere.

export const FPS = 30;
export const DURATION = 20 * FPS;

const PAGE = '#121212', PANEL = '#1c1c1c', TEXT = '#f2f2f2', MUTED = '#a1a1a6', GREEN = '#4fcf86', AMBER = '#ffc56b', BLUE = '#5b9dff';
const ease = Easing.bezier(0.16, 1, 0.3, 1);
const DISPLAY = 'InterDisplay', BODY = 'Inter';

const t = (s: number) => Math.round(s * FPS);
/** Wide (16:9) or tall (9:16). */
const useWide = () => { const { width, height } = useVideoConfig(); return width > height; };

/** Lucide line icons, like the app's. */
export const ICON: Record<string, string> = {
  monitor: '<rect x="2" y="3" width="20" height="14" rx="2"/><path d="M8 21h8M12 17v4"/>',
  check: '<path d="M20 6 9 17l-5-5"/>',
  photo: '<rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="9" cy="9" r="2"/><path d="m21 15-3.1-3.1a2 2 0 0 0-2.8 0L6 21"/>',
  pointer: '<path d="M4 4l7.07 17 2.51-7.39L21 11.07z"/>',
  code: '<rect x="3" y="11" width="18" height="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>',
  bell: '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/>',
  wifi: '<path d="M12 20h.01"/><path d="M2 8.82a15 15 0 0 1 20 0"/><path d="M5 12.86a10 10 0 0 1 14 0"/><path d="M8.5 16.43a5 5 0 0 1 7 0"/>',
};
export const Icon: React.FC<{ name: string; size: number; color?: string }> = ({ name, size, color = TEXT }) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" dangerouslySetInnerHTML={{ __html: ICON[name] }} />
);


/** A line of words that fall into place out of a blur, one after another (the text-animations skill). */
const Words: React.FC<{ text: string; start: number; size: number; color?: string; weight?: number; accent?: string[]; gap?: number }> = ({ text, start, size, color = TEXT, weight = 900, accent = [], gap = 4 }) => {
  const f = useCurrentFrame();
  const words = text.split(' ');
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'center', columnGap: size * 0.26, fontFamily: DISPLAY, fontWeight: weight, fontSize: size, lineHeight: 1.02, letterSpacing: -size * 0.035, color }}>
      {words.map((w, i) => {
        const p = interpolate(f - start - i * gap, [0, 16], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: ease });
        const isAccent = accent.includes(w.replace(/[.,!?]/g, ''));
        return (
          <span key={i} style={{ display: 'inline-block', opacity: p, transform: `translateY(${(1 - p) * -60}px)`, filter: `blur(${(1 - p) * 14}px)`, color: isAccent ? BLUE : undefined }}>
            {w}
          </span>
        );
      })}
    </div>
  );
};

/** Fades a scene out over its last frames. */
const Out: React.FC<{ end: number; children: React.ReactNode }> = ({ end, children }) => {
  const f = useCurrentFrame();
  const o = interpolate(f, [end - 8, end], [1, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  return <AbsoluteFill style={{ opacity: o }}>{children}</AbsoluteFill>;
};

/** A phone around a screenshot (the 4.0 screens are 390–412 wide). */
export const Phone: React.FC<{ src: string; width: number; ratio?: number; style?: React.CSSProperties }> = ({ src, width, ratio = 844 / 390, style }) => (
  <div style={{ width, height: width * ratio, borderRadius: width * 0.14, padding: width * 0.03, background: '#2a2a2c', boxShadow: '0 0 0 2px #3a3a3c inset, 0 40px 100px #000c', ...style }}>
    <div style={{ width: '100%', height: '100%', borderRadius: width * 0.115, overflow: 'hidden', background: PAGE, position: 'relative' }}>
      <Img src={staticFile(src)} style={{ width: '100%', height: '100%', objectFit: 'cover', objectPosition: 'top' }} />
    </div>
  </div>
);

const Caption: React.FC<{ children: React.ReactNode; start: number; top: number; left?: number; right?: number }> = ({ children, start, top, left = 60, right = 60 }) => {
  const f = useCurrentFrame();
  const p = interpolate(f - start, [0, 14], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: ease });
  return (
    <div style={{ position: 'absolute', left, right, top, textAlign: 'center', fontFamily: DISPLAY, fontWeight: 800, fontSize: 70, lineHeight: 1.05, letterSpacing: -2.2, color: TEXT, opacity: p, transform: `translateY(${(1 - p) * 30}px)`, filter: `blur(${(1 - p) * 8}px)` }}>
      {children}
    </div>
  );
};

// ---------------------------------------------------------------- scenes

/** 0–3 s: the hook. */
const Hook: React.FC = () => (
  <Out end={t(3)}>
    <AbsoluteFill style={{ justifyContent: 'center', alignItems: 'center', padding: 70, gap: 40 }}>
      <Words text="AirDrop stops at Apple." start={4} size={104} color={MUTED} weight={800} />
      <Words text="Sidekick doesn't." start={30} size={150} accent={["doesn't"]} />
    </AbsoluteFill>
  </Out>
);

/** 3–8 s: send from a phone; the computer gets a request. */
const Send: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const { fps } = useVideoConfig();
  const ph = spring({ frame: f, fps, config: { damping: 18, mass: 0.9 } });
  const pc = spring({ frame: f - t(1.6), fps, config: { damping: 18 } });
  // a file flies from the phone to the computer
  const fly = interpolate(f, [t(1.2), t(2.2)], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: Easing.bezier(0.65, 0, 0.35, 1) });
  return (
    <Out end={t(5)}>
      <Caption start={0} top={w ? 60 : 120}>
        Send files from <span style={{ color: BLUE }}>any phone</span>…
      </Caption>
      <div style={{ position: 'absolute', left: w ? 300 : 90, top: w ? 190 : 400, transform: `translateY(${(1 - ph) * 500}px) rotate(${(1 - ph) * -8}deg)`, opacity: ph }}>
        <Phone src="ad40/send_sending.png" width={w ? 380 : 420} />
      </div>
      {/* the computer: Sidekick 4.0 on Windows/Mac, "Needs you" at the top */}
      <div style={{ position: 'absolute', right: w ? 140 : -170, top: w ? 260 : 1030, width: 900, transform: `translateX(${(1 - pc) * 700}px)`, opacity: pc, borderRadius: 26, overflow: 'hidden', boxShadow: '0 0 0 2px #333 inset, 0 40px 100px #000c', background: PANEL }}>
        <div style={{ height: 40, background: '#202020', display: 'flex', alignItems: 'center', gap: 10, paddingLeft: 18 }}>
          {['#ff5f57', '#febc2e', '#28c840'].map((c) => <i key={c} style={{ width: 14, height: 14, borderRadius: 7, background: c, display: 'block' }} />)}
        </div>
        <Img src={staticFile('ad40/1-devices.png')} style={{ width: '100%', display: 'block' }} />
      </div>
      {fly > 0 && fly < 1 && (
        <div style={{ position: 'absolute', left: interpolate(fly, [0, 1], w ? [560, 1050] : [300, 560]), top: interpolate(fly, [0, 1], w ? [560, 520] : [900, 1240]) - Math.sin(fly * Math.PI) * 220, width: 110, height: 130, borderRadius: 20, background: PANEL, border: '2px solid #ffffff30', display: 'grid', placeItems: 'center', fontSize: 58, transform: `scale(${1 - fly * 0.4}) rotate(${fly * 25}deg)`, boxShadow: '0 20px 50px #000a' }}>
          <Icon name="photo" size={58} color={BLUE} />
        </div>
      )}
      <Sequence from={t(2.3)}>
        <Audio src={staticFile('ad40/request.wav')} volume={0.9} />
      </Sequence>
    </Out>
  );
};

/** 8–11.5 s: the computer asks; Accept. */
const Accept: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const { fps } = useVideoConfig();
  const s = spring({ frame: f, fps, config: { damping: 16 } });
  const tapAt = t(2);
  const tap = interpolate(f - tapAt, [0, 14], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const press = f >= tapAt && f < tapAt + 6 ? 0.96 : 1;
  return (
    <Out end={t(3.5)}>
      <Caption start={0} top={w ? 400 : 170} left={w ? 80 : 60} right={w ? 1150 : 60}>
        …to <span style={{ color: AMBER }}>any computer</span>.<br />It asks first.
      </Caption>
      <div style={{ position: 'absolute', left: w ? 900 : 70, right: w ? 220 : 70, top: w ? 150 : 640, transform: `translateY(${(1 - s) * 400}px) scale(${press})`, opacity: s, borderRadius: 44, overflow: 'hidden', boxShadow: '0 40px 100px #000c, 0 0 0 2px #ffc56b40' }}>
        <Img src={staticFile('ad40/request-sheet.png')} style={{ width: '100%', display: 'block' }} />
      </div>
      {/* a finger taps Accept */}
      {f >= tapAt - 10 && (
        <div style={{ position: 'absolute', left: w ? 900 + 0.734 * 800 : 760, top: w ? 150 + 0.89 * 815 : 1492, width: 120, height: 120, marginLeft: -60, marginTop: -60, borderRadius: 60, border: '6px solid #fff', opacity: interpolate(f - tapAt, [-10, 0, 14], [0, 0.9, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }), transform: `scale(${0.5 + tap})` }} />
      )}
      <Sequence from={tapAt}>
        <Audio src={staticFile('ad40/accept.wav')} volume={0.9} />
      </Sequence>
    </Out>
  );
};

/** 11.5–14.5 s: sent. */
const Done: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const { fps } = useVideoConfig();
  const s = spring({ frame: f, fps, config: { damping: 15 } });
  return (
    <Out end={t(3)}>
      <Caption start={0} top={w ? 420 : 130} left={w ? 100 : 60} right={w ? 1000 : 60}>
        Sent. <span style={{ color: GREEN }}>Encrypted.</span>
      </Caption>
      <div style={{ position: 'absolute', left: w ? '68%' : '50%', top: w ? 80 : 330, marginLeft: -230, zoom: w ? 0.88 : 1, transform: `scale(${0.85 + 0.15 * s})`, opacity: s }}>
        <Phone src="ad40/send_done.png" width={460} />
      </div>
      <div style={{ position: 'absolute', left: w ? 100 : 0, right: w ? 1000 : 0, bottom: w ? 380 : 120, textAlign: 'center', fontFamily: BODY, fontWeight: 600, fontSize: 40, color: MUTED, opacity: interpolate(f, [t(0.8), t(1.3)], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }) }}>
        No account · No cloud · No cables
      </div>
    </Out>
  );
};

/** 14.5–17 s: and also. */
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
    <Out end={t(2.5)}>
      <AbsoluteFill style={{ justifyContent: 'center', alignContent: 'center', padding: w ? '0 130px' : '0 80px', gap: 26, ...(w ? { flexDirection: 'row', flexWrap: 'wrap' } : {}) }}>
        <div style={{ fontFamily: BODY, fontWeight: 600, fontSize: 34, letterSpacing: 4, color: MUTED, textTransform: 'uppercase', marginBottom: 14, width: w ? '100%' : undefined, opacity: interpolate(f, [0, 8], [0, 1], { extrapolateRight: 'clamp' }) }}>And also</div>
        {items.map(([icon, label, color], i) => {
          const p = interpolate(f - 6 - i * 7, [0, 14], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: ease });
          return (
            <div key={label} style={{ display: 'flex', alignItems: 'center', gap: 28, padding: '30px 34px', borderRadius: 34, background: PANEL, opacity: p, width: w ? 'calc(50% - 13px)' : undefined, transform: `translateX(${(1 - p) * 120}px)`, filter: `blur(${(1 - p) * 8}px)` }}>
              <span style={{ width: 84, height: 84, borderRadius: 24, display: 'grid', placeItems: 'center', background: color + '22' }}><Icon name={icon} size={46} color={color} /></span>
              <span style={{ fontFamily: DISPLAY, fontWeight: 700, fontSize: 52, letterSpacing: -1.2, color: TEXT }}>{label}</span>
            </div>
          );
        })}
      </AbsoluteFill>
    </Out>
  );
};

/** 17–20 s: the end card. */
const End: React.FC = () => {
  const f = useCurrentFrame();
  const w = useWide();
  const { fps } = useVideoConfig();
  const s = spring({ frame: f, fps, config: { damping: 13, mass: 0.8 } });
  const late = (d: number) => interpolate(f, [d, d + 12], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp', easing: ease });
  return (
    <AbsoluteFill style={{ justifyContent: 'center', alignItems: 'center', gap: w ? 20 : 34, transform: w ? 'scale(0.82)' : undefined }}>
      <Img src={staticFile('ad40/icon.png')} style={{ width: 300, height: 300, borderRadius: 68, transform: `scale(${s})`, boxShadow: '0 30px 90px #000' }} />
      <div style={{ fontFamily: DISPLAY, fontWeight: 900, fontSize: 150, letterSpacing: -5, color: TEXT, opacity: late(8), transform: `translateY(${(1 - late(8)) * 30}px)` }}>Sidekick</div>
      <div style={{ fontFamily: BODY, fontWeight: 600, fontSize: 40, color: MUTED, opacity: late(16) }}>Windows · Mac · Linux · Android · iPhone</div>
      <div style={{ marginTop: 30, padding: '26px 54px', borderRadius: 60, background: '#f0f0f0', color: '#141414', fontFamily: DISPLAY, fontWeight: 800, fontSize: 56, letterSpacing: -1, opacity: late(26), transform: `scale(${0.9 + 0.1 * late(26)})` }}>
        getsidekick.app
      </div>
      <Sequence from={0}>
        <Audio src={staticFile('ad40/startup.wav')} volume={0.8} />
      </Sequence>
    </AbsoluteFill>
  );
};

export const Ad40: React.FC = () => {
  const f = useCurrentFrame();
  // the music, quietly under the app's own sounds, fading out at the end
  const vol = (fr: number) => interpolate(fr, [0, t(0.6), DURATION - t(1.5), DURATION], [0, 0.45, 0.45, 0], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  return (
    <AbsoluteFill style={{ background: PAGE }}>
      {/* a slow, soft light behind everything so the black isn't flat */}
      <AbsoluteFill style={{ background: `radial-gradient(70% 45% at ${50 + Math.sin(f / 50) * 12}% ${30 + Math.cos(f / 70) * 8}%, #5b9dff14, transparent 70%)` }} />
      <Audio src={staticFile('music.mp3')} volume={vol} />
      <Sequence from={0} durationInFrames={t(3)}><Hook /></Sequence>
      <Sequence from={t(3)} durationInFrames={t(5)}><Send /></Sequence>
      <Sequence from={t(8)} durationInFrames={t(3.5)}><Accept /></Sequence>
      <Sequence from={t(11.5)} durationInFrames={t(3)}><Done /></Sequence>
      <Sequence from={t(14.5)} durationInFrames={t(2.5)}><AndAlso /></Sequence>
      <Sequence from={t(17)} durationInFrames={t(3)}><End /></Sequence>
    </AbsoluteFill>
  );
};
