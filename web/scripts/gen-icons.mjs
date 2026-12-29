// Generates Swipe&Chill PWA icons (white star on brand-pink) as PNGs, using only
// Node built-ins. Run: node scripts/gen-icons.mjs
import { deflateSync } from 'node:zlib';
import { writeFileSync, mkdirSync } from 'node:fs';

const BRAND = [0xff, 0x3d, 0x71];
const WHITE = [0xff, 0xff, 0xff];

// 5-point star polygon (unit circle, centered at 0,0), outer R=1, inner r=0.5.
function starPolygon(cx, cy, R) {
  const pts = [];
  const inner = R * 0.42;
  for (let i = 0; i < 10; i++) {
    const ang = -Math.PI / 2 + (i * Math.PI) / 5;
    const rad = i % 2 === 0 ? R : inner;
    pts.push([cx + Math.cos(ang) * rad, cy + Math.sin(ang) * rad]);
  }
  return pts;
}

function pointInPoly(x, y, poly) {
  let inside = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const [xi, yi] = poly[i];
    const [xj, yj] = poly[j];
    if (yi > y !== yj > y && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) inside = !inside;
  }
  return inside;
}

function crc32(buf) {
  let c = ~0;
  for (let i = 0; i < buf.length; i++) {
    c ^= buf[i];
    for (let k = 0; k < 8; k++) c = c & 1 ? (c >>> 1) ^ 0xedb88320 : c >>> 1;
  }
  return ~c >>> 0;
}

function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const typeBuf = Buffer.from(type, 'ascii');
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([typeBuf, data])));
  return Buffer.concat([len, typeBuf, data, crc]);
}

function png(size, { maskable }) {
  const star = starPolygon(size / 2, size / 2, (size / 2) * (maskable ? 0.62 : 0.74));
  // raw image: each row prefixed with filter byte 0
  const raw = Buffer.alloc((size * 4 + 1) * size);
  let p = 0;
  for (let y = 0; y < size; y++) {
    raw[p++] = 0; // filter: none
    for (let x = 0; x < size; x++) {
      const inStar = pointInPoly(x + 0.5, y + 0.5, star);
      const [r, g, b] = inStar ? WHITE : BRAND;
      raw[p++] = r;
      raw[p++] = g;
      raw[p++] = b;
      raw[p++] = 0xff;
    }
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(size, 0);
  ihdr.writeUInt32BE(size, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  const sig = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  return Buffer.concat([
    sig,
    chunk('IHDR', ihdr),
    chunk('IDAT', deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0))
  ]);
}

mkdirSync('static/icons', { recursive: true });
writeFileSync('static/icons/icon-192.png', png(192, { maskable: false }));
writeFileSync('static/icons/icon-512.png', png(512, { maskable: false }));
writeFileSync('static/icons/icon-512-maskable.png', png(512, { maskable: true }));
writeFileSync('static/icons/apple-touch-icon.png', png(180, { maskable: false }));
console.log('icons written to static/icons/');
