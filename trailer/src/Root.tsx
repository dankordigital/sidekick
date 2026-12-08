import React from 'react';
import { Composition, staticFile } from 'remotion';
import { loadFont } from '@remotion/fonts';
import { Trailer } from './Composition';
import { END, FPS } from './beat';
import { NothingAd } from './nothing/Ad';
import * as N from './nothing/beat';
import { Ad40, DURATION as AD40_LEN, FPS as AD40_FPS } from './ad40/Ad40';
import { AdWide, AdSquare, BannerX, BannerYouTube, ThumbWide, ThumbTall } from './ad40/AdImage';
import { Ad3D, DURATION3D, FPS3D } from './ad40/Ad3D';

for (const [family, file, weight] of [
  ['InterDisplay', 'InterDisplay-Black.ttf', '900'],
  ['InterDisplay', 'InterDisplay-ExtraBold.ttf', '800'],
  ['InterDisplay', 'InterDisplay-Bold.ttf', '700'],
  ['Inter', 'Inter-SemiBold.ttf', '600'],
  ['Inter', 'Inter-Medium.ttf', '500'],
  ['MaterialIcons', 'MaterialIcons-Regular.otf', '400'],
  ['JetBrainsMono', '../nothing/fonts/JetBrainsMono-400.ttf', '400'],
  ['JetBrainsMono', '../nothing/fonts/JetBrainsMono-500.ttf', '500'],
  ['JetBrainsMono', '../nothing/fonts/JetBrainsMono-700.ttf', '700'],
] as const) {
  loadFont({ family, url: staticFile(`fonts/${file}`), weight });
}
// Fraunces, variable (opsz, wght): the website's variable-weight words.
loadFont({ family: 'Fraunces', url: staticFile('fonts/Fraunces-variable.woff2'), weight: '100 900', format: 'woff2' });

// One trailer, two shapes: every scene lays itself out for the frame it's in
// (useO / useVertical in ui.tsx).
export const Root: React.FC = () => (
  <>
    <Composition id="Horizontal" component={Trailer} durationInFrames={Math.round(END * FPS)} fps={FPS} width={1920} height={1080} />
    <Composition id="Vertical" component={Trailer} durationInFrames={Math.round(END * FPS)} fps={FPS} width={1080} height={1920} />
    <Composition id="Ad40Vertical" component={Ad3D} durationInFrames={DURATION3D} fps={FPS3D} width={1080} height={1920} />
    <Composition id="Ad40Horizontal" component={Ad3D} durationInFrames={DURATION3D} fps={FPS3D} width={1920} height={1080} />
    <Composition id="Ad40Classic" component={Ad40} durationInFrames={AD40_LEN} fps={AD40_FPS} width={1080} height={1920} />
    <Composition id="Ad40ClassicHorizontal" component={Ad40} durationInFrames={AD40_LEN} fps={AD40_FPS} width={1920} height={1080} />
    <Composition id="AdImageWide" component={AdWide} durationInFrames={1} fps={30} width={1600} height={900} />
    <Composition id="AdImageSquare" component={AdSquare} durationInFrames={1} fps={30} width={1080} height={1080} />
    <Composition id="BannerX" component={BannerX} durationInFrames={1} fps={30} width={1500} height={500} />
    <Composition id="BannerYouTube" component={BannerYouTube} durationInFrames={1} fps={30} width={2560} height={1440} />
    <Composition id="ThumbWide" component={ThumbWide} durationInFrames={1} fps={30} width={1280} height={720} />
    <Composition id="ThumbTall" component={ThumbTall} durationInFrames={1} fps={30} width={1080} height={1920} />
    <Composition id="NothingVertical" component={NothingAd} durationInFrames={Math.round(N.END * N.FPS)} fps={N.FPS} width={1080} height={1920} />
    <Composition id="NothingHorizontal" component={NothingAd} durationInFrames={Math.round(N.END * N.FPS)} fps={N.FPS} width={1920} height={1080} />
  </>
);
