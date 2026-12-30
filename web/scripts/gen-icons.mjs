// Generates every icon of both apps from static/logo.svg. Needs an installed Chrome:
// CHROME=/path/to/chrome node scripts/gen-icons.mjs
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const CHROME = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const VOID = '#07070b';
const IOS_ASSETS = '../ios/SwipeAndChill/Resources/AppIcon.icon/Assets';

const logo = readFileSync('static/logo.svg', 'utf8');
writeFileSync('../ios/SwipeAndChill/Resources/Assets.xcassets/Logo.imageset/Logo.svg', logo);
const layers = Object.fromEntries(
  [...logo.matchAll(/^  <g id="(\w+)">(.*?)<\/g>$/gms)].map(([, id, shapes]) => [id, shapes])
);

const svg = (shapes, attributes = '') =>
  `<svg xmlns="http://www.w3.org/2000/svg" ${attributes}viewBox="0 0 1024 1024">${shapes}</svg>\n`;

/** The logo centered on the app's background. */
function tile({ scale = 1.12, radius = 0 } = {}) {
  const place = `translate(512 512) scale(${scale}) translate(-507 -525)`;
  return svg(
    `<rect width="1024" height="1024" rx="${radius}" fill="${VOID}"/><g transform="${place}">${Object.values(layers).join('')}</g>`
  );
}

const temp = mkdtempSync(join(tmpdir(), 'icons-'));

function png(name, size, content) {
  const page = join(temp, 'icon.html');
  const image = `data:image/svg+xml;base64,${Buffer.from(content).toString('base64')}`;
  writeFileSync(page, `<body style="margin:0"><img src="${image}" width="${size}" height="${size}" style="display:block">`);
  const shot = join(temp, name);
  execFileSync(CHROME, ['--headless', '--hide-scrollbars', '--force-device-scale-factor=1', `--window-size=${size},${size}`, `--screenshot=${shot}`, pathToFileURL(page).href], { stdio: 'ignore' });
  writeFileSync(`static/icons/${name}`, readFileSync(shot));
}

writeFileSync('static/favicon.svg', tile({ scale: 1.2, radius: 230 }));
png('icon-192.png', 192, tile());
png('icon-512.png', 512, tile());
png('icon-512-maskable.png', 512, tile({ scale: 1 }));
png('apple-touch-icon.png', 180, tile());

// Icon Composer adds the background and the rounded corners itself.
for (const [id, shapes] of Object.entries(layers)) {
  writeFileSync(join(IOS_ASSETS, `${id}.svg`), svg(`<g transform="translate(512 512) scale(1.12) translate(-507 -525)">${shapes}</g>`, 'width="1024" height="1024" '));
}
rmSync(temp, { recursive: true });
