// Icon artwork in a 512x512 box; bbox ~ x66..456, y136..424. Dark service van + route line.
export const AMBER = '#E69B00', INK = '#1B1B1F', GLASS = '#FFF3D1';
export const art = `
  <g>
    <!-- road / route -->
    <line x1="104" y1="410" x2="420" y2="410" stroke="#fff" stroke-width="12" stroke-linecap="round" opacity=".95"/>
    <circle cx="104" cy="410" r="19" fill="${AMBER}" stroke="#fff" stroke-width="12"/>
    <circle cx="420" cy="410" r="19" fill="#fff"/>
    <circle cx="209" cy="410" r="6" fill="${AMBER}"/><circle cx="262" cy="410" r="6" fill="${AMBER}"/><circle cx="315" cy="410" r="6" fill="${AMBER}"/>
    <!-- roof sign -->
    <rect x="168" y="124" width="72" height="24" rx="9" fill="#fff"/>
    <!-- body -->
    <path d="M66 300V175Q66 148 93 148H318Q338 148 351 164L400 226H430Q452 226 452 250V300Q452 326 426 326H92Q66 326 66 300Z" fill="${INK}"/>
    <!-- windows -->
    <rect x="92" y="172" width="70" height="52" rx="10" fill="${GLASS}"/>
    <rect x="178" y="172" width="70" height="52" rx="10" fill="${GLASS}"/>
    <rect x="264" y="172" width="70" height="52" rx="10" fill="${GLASS}"/>
    <path d="M350 172H352Q358 172 363 178L392 214Q397 222 388 222H350Z" fill="${GLASS}"/>
    <!-- stripe + headlight -->
    <rect x="66" y="256" width="372" height="10" fill="${AMBER}" opacity=".9"/>
    <rect x="436" y="238" width="16" height="22" rx="6" fill="#FFD966"/>
    <!-- wheels -->
    <circle cx="146" cy="326" r="42" fill="${INK}" stroke="${AMBER}" stroke-width="12"/>
    <circle cx="146" cy="326" r="15" fill="${GLASS}"/>
    <circle cx="372" cy="326" r="42" fill="${INK}" stroke="${AMBER}" stroke-width="12"/>
    <circle cx="372" cy="326" r="15" fill="${GLASS}"/>
  </g>`;
// Place art centered in a 1024 canvas at scale k (bbox center in art space = 261,280).
export const placed = (k) => `<g transform="translate(512 512) scale(${k}) translate(-261 -280)">${art}</g>`;
export const bg = `<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F7A800"/><stop offset="1" stop-color="#E08A00"/></linearGradient></defs>`;
export const svg = (inner, rx = 0) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">${bg}${inner}</svg>`;
export const full = (k, rx = 0) => svg(`<rect width="1024" height="1024" rx="${rx}" fill="url(#g)"/>${placed(k)}`);
export const foreground = (k) => svg(placed(k)); // transparent
