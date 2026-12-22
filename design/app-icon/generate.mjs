import {Resvg} from '@resvg/resvg-js'; import fs from 'fs'; import path from 'path'; import {execFileSync} from 'child_process';
import {full, foreground, art, placed, svg, INK} from './art.mjs';
const root = process.argv[2];
const png = (s, w) => new Resvg(s, {fitTo:{mode:'width', value:w}}).render().asPng();
const out = (rel, buf) => { const f = path.join(root, rel); fs.mkdirSync(path.dirname(f), {recursive:true}); fs.writeFileSync(f, buf); };
const opaque = (buf, f) => { // strip alpha channel (App Store rejects it)
  const tmp = f + '.tmp.png'; fs.writeFileSync(tmp, buf);
  execFileSync('ffmpeg', ['-v','error','-y','-i',tmp,'-pix_fmt','rgb24',f]); fs.unlinkSync(tmp); };

const K_FULL = 1.7, K_FG = 1.2, K_MASK = 1.3;
const iconRounded = full(K_FULL, 230), iconSquare = full(K_FULL, 0), maskable = full(K_MASK, 0);
// monochrome (themed icons): solid silhouette with windows/hubs knocked out
const mono = svg(`<defs><mask id="m"><rect width="1024" height="1024" fill="#fff"/>
  <g transform="translate(512 512) scale(${K_FG}) translate(-261 -280)" fill="#000">
  <rect x="92" y="172" width="70" height="52" rx="10"/><rect x="178" y="172" width="70" height="52" rx="10"/><rect x="264" y="172" width="70" height="52" rx="10"/>
  <path d="M350 172H352Q358 172 363 178L392 214Q397 222 388 222H350Z"/><circle cx="146" cy="326" r="15"/><circle cx="372" cy="326" r="15"/>
  <circle cx="104" cy="410" r="9"/></g></mask></defs>
  <g mask="url(#m)" fill="#000" stroke="none">${placed(K_FG).replace(/#[0-9A-Fa-f]{3,6}\b/g,'#000000').replace(/stroke="#000000"/g,'stroke="#000000"')}</g>`);

// Android
const res = 'mobile/android/app/src/main/res';
const dens = {mdpi:1, hdpi:1.5, xhdpi:2, xxhdpi:3, xxxhdpi:4};
for (const [d, m] of Object.entries(dens)) {
  out(`${res}/mipmap-${d}/ic_launcher.png`, png(iconRounded, 48*m));
  out(`${res}/mipmap-${d}/ic_launcher_foreground.png`, png(foreground(K_FG), 108*m));
  out(`${res}/mipmap-${d}/ic_launcher_monochrome.png`, png(mono, 108*m));
}
out(`${res}/mipmap-anydpi-v26/ic_launcher.xml`, `<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
`);
out(`${res}/values/ic_launcher_background.xml`, `<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#EE9500</color>
</resources>
`);
// iOS (opaque, square: iOS rounds the corners itself)
const ios = path.join(root, 'mobile/ios/Runner/Assets.xcassets/AppIcon.appiconset');
for (const f of fs.readdirSync(ios).filter(n => n.endsWith('.png'))) {
  const [, s, sc] = f.match(/Icon-App-([\d.]+)x[\d.]+@(\d)x\.png/);
  opaque(png(iconSquare, Math.round(parseFloat(s) * parseInt(sc))), path.join(ios, f));
}
// Web (Flutter) + React PWA
out('mobile/web/icons/Icon-192.png', png(iconRounded, 192));
out('mobile/web/icons/Icon-512.png', png(iconRounded, 512));
out('mobile/web/icons/Icon-maskable-192.png', png(maskable, 192));
out('mobile/web/icons/Icon-maskable-512.png', png(maskable, 512));
out('mobile/web/favicon.png', png(iconRounded, 32));
out('public/pwa-192x192.svg', iconRounded.replace('width="1024" height="1024"', 'width="192" height="192"'));
out('public/pwa-512x512.svg', iconRounded.replace('width="1024" height="1024"', 'width="512" height="512"'));
// Masters
out('design/app-icon/icon.svg', iconRounded);
out('design/app-icon/icon-foreground.svg', foreground(K_FG));
console.log('done');
