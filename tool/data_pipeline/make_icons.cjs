// Usage (from tool/data_pipeline): CHROME=<chrome> node make_icons.cjs ../../docs/brand/geotopia-logo.png
//
// Every platform's app icon from the Geotopia logo. Only the white G-globe
// is taken from the image; the blue tile around it is drawn fresh at each
// size, so edges stay sharp however small the source. GLOBE is where the
// globe's circle sits in the logo image; change it with the image.
const { chromium } = require('playwright-core');
const fs = require('fs'), os = require('os'), path = require('path');

const APP = path.resolve(__dirname, '../..');
const GLOBE = { cx: 304.5, cy: 430, r: 155 }; // the white ring's outer edge, in logo pixels
const BLUE = 'rgb(6,44,104)'; // the logo's blue, #062C68

(async () => {
  const TMP = fs.mkdtempSync(path.join(os.tmpdir(), 'icons-'));
  const b = await chromium.launch({ executablePath: process.env.CHROME });
  const p = await b.newPage();
  const src = 'data:image/png;base64,' + fs.readFileSync(process.argv[2]).toString('base64');
  const ios = fs.readdirSync(`${APP}/ios/Runner/Assets.xcassets/AppIcon.appiconset`).filter((f) => f.endsWith('.png'))
    .map((f) => { const m = f.match(/(\d+(?:\.\d+)?)x[\d.]+@(\d)x/); return [f, Math.round(+m[1] * +m[2])]; });
  const jobs = [
    ...ios.map(([f, s]) => ({ out: `ios/Runner/Assets.xcassets/AppIcon.appiconset/${f}`, size: s, style: 'full' })),
    ...[16, 32, 64, 128, 256, 512, 1024].map((s) => ({ out: `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_${s}.png`, size: s, style: 'mac' })),
    { out: 'web/icons/Icon-192.png', size: 192, style: 'full' },
    { out: 'web/icons/Icon-512.png', size: 512, style: 'full' },
    { out: 'web/icons/Icon-maskable-192.png', size: 192, style: 'maskable' },
    { out: 'web/icons/Icon-maskable-512.png', size: 512, style: 'maskable' },
    { out: 'web/favicon.png', size: 32, style: 'tile' },
    ...[16, 24, 32, 48, 64, 128, 256].map((s) => ({ out: `ico/${s}.png`, size: s, style: 'tile' })),
  ];
  const results = await p.evaluate(async ({ src, jobs, GLOBE, BLUE }) => {
    const img = new Image(); img.src = src; await img.decode();
    // The globe centred at (x, y) with an outer diameter of d, on blue.
    const globe = (g, x, y, d) => {
      const s = d / (2 * GLOBE.r);
      g.save();
      g.beginPath(); g.arc(x, y, GLOBE.r * 1.08 * s, 0, Math.PI * 2); g.clip();
      g.imageSmoothingEnabled = true; g.imageSmoothingQuality = 'high';
      g.drawImage(img, x - GLOBE.cx * s, y - GLOBE.cy * s, img.width * s, img.height * s);
      g.restore();
    };
    const paints = {
      // iOS and web: full bleed; the system rounds the corners.
      full: (g, n) => { g.fillStyle = BLUE; g.fillRect(0, 0, n, n); globe(g, n / 2, n / 2, n * 0.66); },
      // Android-style installs crop to a circle: keep the globe in the safe zone.
      maskable: (g, n) => { g.fillStyle = BLUE; g.fillRect(0, 0, n, n); globe(g, n / 2, n / 2, n * 0.52); },
      // macOS: an 824 rounded square inset 100 in 1024, with a soft shadow.
      mac: (g, n) => {
        const k = n / 1024, x = 100 * k, w = 824 * k, r = 185 * k;
        g.save(); g.shadowColor = 'rgba(0,0,0,0.3)'; g.shadowBlur = 24 * k; g.shadowOffsetY = 10 * k;
        g.beginPath(); g.roundRect(x, x, w, w, r); g.fillStyle = BLUE; g.fill(); g.restore();
        globe(g, n / 2, n / 2, w * 0.66);
      },
      // Windows and the browser tab: the logo's own rounded tile, edge to edge.
      tile: (g, n) => {
        g.beginPath(); g.roundRect(0, 0, n, n, n * 0.22); g.fillStyle = BLUE; g.fill();
        globe(g, n / 2, n / 2, n * 0.74);
      },
    };
    // Draw at 1024 and halve down: sharper small sizes than one big step.
    const render = (size, paint) => {
      let n = 1024, c = new OffscreenCanvas(n, n); paint(c.getContext('2d'), n);
      while (n / 2 >= size) { const h = new OffscreenCanvas(n / 2, n / 2), g = h.getContext('2d'); g.imageSmoothingQuality = 'high'; g.drawImage(c, 0, 0, n / 2, n / 2); c = h; n /= 2; }
      if (n !== size) { const h = new OffscreenCanvas(size, size), g = h.getContext('2d'); g.imageSmoothingQuality = 'high'; g.drawImage(c, 0, 0, size, size); c = h; }
      return c;
    };
    const out = [];
    for (const j of jobs) {
      const blob = await render(j.size, paints[j.style]).convertToBlob({ type: 'image/png' });
      const bytes = new Uint8Array(await blob.arrayBuffer());
      let s = ''; for (let i = 0; i < bytes.length; i += 0x8000) s += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
      out.push(btoa(s));
    }
    return out;
  }, { src, jobs, GLOBE, BLUE });
  jobs.forEach((j, i) => {
    const dest = j.out.startsWith('ico/') ? path.join(TMP, j.out) : path.join(APP, j.out);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, Buffer.from(results[i], 'base64'));
  });
  // Windows .ico: every size, each stored as PNG.
  const sizes = [16, 24, 32, 48, 64, 128, 256], pngs = sizes.map((s) => fs.readFileSync(path.join(TMP, `ico/${s}.png`)));
  const head = Buffer.alloc(6 + 16 * sizes.length); head.writeUInt16LE(1, 2); head.writeUInt16LE(sizes.length, 4);
  let off = head.length;
  sizes.forEach((s, i) => {
    const e = 6 + 16 * i; head[e] = s % 256; head[e + 1] = s % 256; head.writeUInt16LE(1, e + 4); head.writeUInt16LE(32, e + 6);
    head.writeUInt32LE(pngs[i].length, e + 8); head.writeUInt32LE(off, e + 12); off += pngs[i].length;
  });
  fs.writeFileSync(`${APP}/windows/runner/resources/app_icon.ico`, Buffer.concat([head, ...pngs]));
  console.log('wrote', jobs.length, 'pngs + ico');
  await b.close();
})();
