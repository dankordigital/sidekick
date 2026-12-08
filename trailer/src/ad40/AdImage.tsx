import React from 'react';
import { AbsoluteFill, Img, staticFile } from 'remotion';
import { Icon, Phone } from './Ad40';

// Still images for X (and anywhere else): the video ad's message in one frame.
// 16:9 (1600×900, X's in-feed size) and square (1080×1080).

const PAGE = '#121212', PANEL = '#1c1c1c', TEXT = '#f2f2f2', MUTED = '#a1a1a6', BLUE = '#5b9dff', AMBER = '#ffc56b', GREEN = '#4fcf86';
const DISPLAY = 'InterDisplay', BODY = 'Inter';

const Window: React.FC<{ width: number }> = ({ width }) => (
  <div style={{ width, borderRadius: width * 0.03, overflow: 'hidden', boxShadow: '0 0 0 2px #333 inset, 0 40px 100px #000c', background: PANEL }}>
    <div style={{ height: width * 0.045, background: '#202020', display: 'flex', alignItems: 'center', gap: width * 0.011, paddingLeft: width * 0.02 }}>
      {['#ff5f57', '#febc2e', '#28c840'].map((c) => <i key={c} style={{ width: width * 0.015, height: width * 0.015, borderRadius: 99, background: c, display: 'block' }} />)}
    </div>
    <Img src={staticFile('ad40/1-devices.png')} style={{ width: '100%', display: 'block' }} />
  </div>
);

const Platforms: React.FC<{ size: number }> = ({ size }) => (
  <div style={{ fontFamily: BODY, fontWeight: 600, fontSize: size, color: MUTED }}>Windows · Mac · Linux · Android · iPhone</div>
);

const Url: React.FC<{ size: number }> = ({ size }) => (
  <div style={{ display: 'flex', alignItems: 'center', gap: size * 0.5 }}>
    <Img src={staticFile('ad40/icon.png')} style={{ width: size * 2.2, height: size * 2.2, borderRadius: size * 0.5 }} />
    <div style={{ padding: `${size * 0.45}px ${size * 0.95}px`, borderRadius: 999, background: '#f0f0f0', color: '#141414', fontFamily: DISPLAY, fontWeight: 800, fontSize: size, letterSpacing: -0.5 }}>getsidekick.app</div>
  </div>
);

const Glow: React.FC = () => <AbsoluteFill style={{ background: 'radial-gradient(60% 55% at 72% 45%, #5b9dff1c, transparent 70%), radial-gradient(40% 40% at 20% 85%, #4fcf8612, transparent 70%)' }} />;

/** 1600×900 */
export const AdWide: React.FC = () => (
  <AbsoluteFill style={{ background: PAGE }}>
    <Glow />
    <div style={{ position: 'absolute', left: 90, top: 110, width: 760 }}>
      <div style={{ fontFamily: DISPLAY, fontWeight: 800, fontSize: 66, lineHeight: 1.02, letterSpacing: -2, color: MUTED }}>AirDrop stops at Apple.</div>
      <div style={{ fontFamily: DISPLAY, fontWeight: 900, fontSize: 104, lineHeight: 1, letterSpacing: -4, color: TEXT, marginTop: 14 }}>Sidekick <span style={{ color: BLUE }}>doesn't.</span></div>
      <div style={{ fontFamily: BODY, fontWeight: 500, fontSize: 30, lineHeight: 1.4, color: '#d6d6d9', marginTop: 30, maxWidth: 640 }}>
        Send files between your phone and computer, any brand, both ways. Encrypted, no account, no cloud.
      </div>
      <div style={{ marginTop: 34 }}><Platforms size={26} /></div>
      <div style={{ marginTop: 40 }}><Url size={34} /></div>
    </div>
    <div style={{ position: 'absolute', right: -120, top: 210, transform: 'rotate(-2deg)' }}><Window width={760} /></div>
    <div style={{ position: 'absolute', right: 470, top: 120, transform: 'rotate(4deg)' }}><Phone src="ad40/send_done.png" width={300} /></div>
    {/* the Accept card, floating between them */}
    <div style={{ position: 'absolute', right: 160, bottom: 40, width: 470, borderRadius: 28, overflow: 'hidden', boxShadow: '0 30px 80px #000d, 0 0 0 2px #ffc56b40', transform: 'rotate(-1deg)' }}>
      <Img src={staticFile('ad40/request-sheet.png')} style={{ width: '100%', display: 'block' }} />
    </div>
  </AbsoluteFill>
);

/** 1080×1080 */
export const AdSquare: React.FC = () => {
  const chips: [string, string, string][] = [['pointer', 'Phone as a touchpad', BLUE], ['code', 'Codes on your computer', GREEN], ['bell', 'Ring your lost phone', AMBER]];
  return (
    <AbsoluteFill style={{ background: PAGE }}>
      <Glow />
      <div style={{ position: 'absolute', left: 70, right: 70, top: 70 }}>
        <div style={{ fontFamily: DISPLAY, fontWeight: 800, fontSize: 56, lineHeight: 1.02, letterSpacing: -1.8, color: MUTED }}>AirDrop stops at Apple.</div>
        <div style={{ fontFamily: DISPLAY, fontWeight: 900, fontSize: 92, lineHeight: 1, letterSpacing: -3.5, color: TEXT, marginTop: 10 }}>Sidekick <span style={{ color: BLUE }}>doesn't.</span></div>
        <div style={{ marginTop: 22 }}><Platforms size={26} /></div>
      </div>
      <div style={{ position: 'absolute', left: 70, top: 350, display: 'flex', flexDirection: 'column', gap: 14, width: 520 }}>
        <div style={{ fontFamily: BODY, fontWeight: 500, fontSize: 30, lineHeight: 1.38, color: '#d6d6d9', marginBottom: 10 }}>
          Send files between your phone and computer, both ways. Encrypted, no account, no cloud.
        </div>
        {chips.map(([i, t, c]) => (
          <div key={t} style={{ display: 'flex', alignItems: 'center', gap: 16, padding: '16px 18px', borderRadius: 22, background: PANEL }}>
            <span style={{ width: 52, height: 52, borderRadius: 16, display: 'grid', placeItems: 'center', background: c + '22' }}><Icon name={i} size={28} color={c} /></span>
            <span style={{ fontFamily: DISPLAY, fontWeight: 700, fontSize: 28, color: TEXT }}>{t}</span>
          </div>
        ))}
      </div>
      <div style={{ position: 'absolute', right: 60, top: 330, transform: 'rotate(4deg)' }}><Phone src="ad40/send_done.png" width={330} /></div>
      <div style={{ position: 'absolute', left: 70, bottom: 64 }}><Url size={36} /></div>
    </AbsoluteFill>
  );
};

/** Channel banner. X header: 1500×500 (profile picture covers bottom-left). */
export const BannerX: React.FC = () => (
  <AbsoluteFill style={{ background: PAGE }}>
    <Glow />
    <div style={{ position: 'absolute', left: 520, top: 130, width: 720 }}>
      <div style={{ fontFamily: DISPLAY, fontWeight: 800, fontSize: 44, letterSpacing: -1.4, color: MUTED }}>AirDrop stops at Apple.</div>
      <div style={{ fontFamily: DISPLAY, fontWeight: 900, fontSize: 76, lineHeight: 1, letterSpacing: -3, color: TEXT, marginTop: 6 }}>Sidekick <span style={{ color: BLUE }}>doesn't.</span></div>
      <div style={{ marginTop: 22 }}><Platforms size={22} /></div>
      <div style={{ marginTop: 26 }}><Url size={26} /></div>
    </div>
    <div style={{ position: 'absolute', right: 40, top: 60, transform: 'rotate(5deg)' }}><Phone src="ad40/send_done.png" width={200} /></div>
  </AbsoluteFill>
);

/** YouTube banner: 2560×1440. Everything that matters inside the 1235×338 middle ("All devices" in YouTube's cropper). */
export const BannerYouTube: React.FC = () => (
  <AbsoluteFill style={{ background: PAGE }}>
    <Glow />
    <div style={{ position: 'absolute', left: 662, top: 551, width: 1235, height: 338, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', textAlign: 'center' }}>
      <div style={{ fontFamily: DISPLAY, fontWeight: 800, fontSize: 40, letterSpacing: -1.2, color: MUTED }}>AirDrop stops at Apple.</div>
      <div style={{ fontFamily: DISPLAY, fontWeight: 900, fontSize: 96, lineHeight: 1.05, letterSpacing: -4, color: TEXT }}>Sidekick <span style={{ color: BLUE }}>doesn't.</span></div>
      <div style={{ marginTop: 16, display: 'flex', alignItems: 'center', gap: 28 }}><Platforms size={24} /><Url size={26} /></div>
    </div>
    <div style={{ position: 'absolute', right: 40, top: 260, transform: 'rotate(5deg)', opacity: 0.85 }}><Phone src="ad40/send_done.png" width={380} /></div>
    <div style={{ position: 'absolute', left: -60, top: 420, transform: 'rotate(-4deg)', opacity: 0.5 }}><Window width={560} /></div>
  </AbsoluteFill>
);

/** YouTube thumbnail 1280×720: big words, readable small. */
export const ThumbWide: React.FC = () => (
  <AbsoluteFill style={{ background: PAGE }}>
    <Glow />
    <div style={{ position: 'absolute', left: 60, top: 90, width: 700 }}>
      <div style={{ fontFamily: DISPLAY, fontWeight: 900, fontSize: 120, lineHeight: 0.95, letterSpacing: -5, color: TEXT }}>AirDrop<br />for <span style={{ color: BLUE }}>every</span><br />device.</div>
      <div style={{ marginTop: 34, display: 'inline-block', padding: '12px 26px', borderRadius: 999, background: GREEN, color: '#08130c', fontFamily: DISPLAY, fontWeight: 900, fontSize: 40 }}>Phone ⇄ PC</div>
    </div>
    <div style={{ position: 'absolute', right: -40, top: 150, transform: 'rotate(-3deg)', opacity: 0.95 }}><Window width={520} /></div>
    <div style={{ position: 'absolute', right: 300, top: 60, transform: 'rotate(6deg)' }}><Phone src="ad40/send_done.png" width={250} /></div>
  </AbsoluteFill>
);

/** Shorts thumbnail 1080×1920 (the middle shows in the grid). */
export const ThumbTall: React.FC = () => (
  <AbsoluteFill style={{ background: PAGE }}>
    <Glow />
    <div style={{ position: 'absolute', left: 70, right: 70, top: 330, textAlign: 'center' }}>
      <div style={{ fontFamily: DISPLAY, fontWeight: 900, fontSize: 150, lineHeight: 0.95, letterSpacing: -6, color: TEXT }}>AirDrop<br />for <span style={{ color: BLUE }}>every</span><br />device.</div>
      <div style={{ marginTop: 40, display: 'inline-block', padding: '16px 36px', borderRadius: 999, background: GREEN, color: '#08130c', fontFamily: DISPLAY, fontWeight: 900, fontSize: 54 }}>Phone ⇄ PC</div>
    </div>
    <div style={{ position: 'absolute', left: 0, right: 0, top: 1000, display: 'flex', justifyContent: 'center', transform: 'rotate(4deg)' }}><Phone src="ad40/send_done.png" width={420} /></div>
  </AbsoluteFill>
);
