const { chromium } = require('playwright-core');
const fs = require('fs'), path = require('path');
// Usage (from tool/data_pipeline): CHROME=<chrome> node make_icons.cjs ../../docs/brand/geoniac-logo.png
// Every platform's app icon from the logo: the globe above the wordmark.
// The MARK box below is where the globe sits in that image; change it with
// the image.
const APP = path.resolve(__dirname, '../..');
const TMP = fs.mkdtempSync(path.join(require('os').tmpdir(), 'icons-'));
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME });
  const p = await b.newPage();
  const src = 'data:image/png;base64,' + fs.readFileSync(process.argv[2]).toString('base64');
  const ios = fs.readdirSync(`${APP}/ios/Runner/Assets.xcassets/AppIcon.appiconset`).filter(f => f.endsWith('.png'))
    .map(f => { const m = f.match(/(\d+(?:\.\d+)?)x[\d.]+@(\d)x/); return [f, Math.round(+m[1] * +m[2])]; });
  const jobs = [
    ...ios.map(([f, s]) => ({ out: `ios/Runner/Assets.xcassets/AppIcon.appiconset/${f}`, size: s, style: 'full' })),
    ...[16, 32, 64, 128, 256, 512, 1024].map(s => ({ out: `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_${s}.png`, size: s, style: 'mac' })),
    { out: 'web/icons/Icon-192.png', size: 192, style: 'full' },
    { out: 'web/icons/Icon-512.png', size: 512, style: 'full' },
    { out: 'web/icons/Icon-maskable-192.png', size: 192, style: 'maskable' },
    { out: 'web/icons/Icon-maskable-512.png', size: 512, style: 'maskable' },
    { out: 'web/favicon.png', size: 32, style: 'cut' },
    ...[16, 24, 32, 48, 64, 128, 256].map(s => ({ out: `ico/${s}.png`, size: s, style: 'cut' })),
  ];
  const results = await p.evaluate(async ({ src, jobs }) => {
    const img = new Image(); img.src = src; await img.decode();
    const W = img.width, H = img.height, BG = [252, 247, 237];
    // The globe alone: the wordmark below it painted out.
    const mark = new OffscreenCanvas(W, H);
    { const g = mark.getContext('2d'); g.drawImage(img, 0, 0); g.fillStyle = 'rgb(252,247,237)'; g.fillRect(0, 540, W, H - 540); }
    const MARK = { x0: 71, y0: 80, x1: 495, y1: 532 };
    const cx = (MARK.x0 + MARK.x1) / 2, cy = (MARK.y0 + MARK.y1) / 2, side = Math.max(MARK.x1 - MARK.x0, MARK.y1 - MARK.y0);
    // The mark with the cream around it made transparent: flood from the
    // edges through cream, so the cream eyes inside the outline stay.
    const cut = (() => {
      const c = new OffscreenCanvas(W, H), g = c.getContext('2d'); g.drawImage(mark, 0, 0);
      const im = g.getImageData(0, 0, W, H), d = im.data;
      const dist = i => Math.abs(d[i] - BG[0]) + Math.abs(d[i + 1] - BG[1]) + Math.abs(d[i + 2] - BG[2]);
      const out = new Uint8Array(W * H), stack = [];
      for (let x = 0; x < W; x++) stack.push(x, (H - 1) * W + x);
      for (let y = 0; y < H; y++) stack.push(y * W, y * W + W - 1);
      while (stack.length) {
        const k = stack.pop(); if (out[k] || dist(k * 4) > 60) continue;
        out[k] = 1; const x = k % W, y = (k / W) | 0;
        if (x > 0) stack.push(k - 1); if (x < W - 1) stack.push(k + 1); if (y > 0) stack.push(k - W); if (y < H - 1) stack.push(k + W);
      }
      for (let k = 0; k < W * H; k++) {
        const i = k * 4;
        if (out[k]) { d[i + 3] = 0; continue; }
        const x = k % W, y = (k / W) | 0;
        let near = false;
        for (let dy = -2; dy <= 2 && !near; dy++) for (let dx = -2; dx <= 2; dx++) { const xx = x + dx, yy = y + dy; if (xx >= 0 && yy >= 0 && xx < W && yy < H && out[yy * W + xx]) { near = true; break; } }
        if (!near) continue;
        // Edge pixel: a blend of the mark and the cream; unblend it.
        const a = Math.min(1, dist(i) / 150);
        if (a <= 0) { d[i + 3] = 0; continue; }
        for (let j = 0; j < 3; j++) d[i + j] = Math.max(0, Math.min(255, (d[i + j] - (1 - a) * BG[j]) / a));
        d[i + 3] = Math.round(a * 255);
      }
      g.putImageData(im, 0, 0); return c;
    })();
    const draw = (g, source, size, scale) => {
      const s = size * scale / side;
      g.imageSmoothingEnabled = true; g.imageSmoothingQuality = 'high';
      g.drawImage(source, size / 2 - cx * s, size / 2 - cy * s, W * s, H * s);
    };
    // Downscale big renders in halving steps: sharper small icons.
    const render = (size, paint) => {
      let n = 1024, c = new OffscreenCanvas(n, n); paint(c.getContext('2d'), n);
      while (n / 2 >= size) { const h = new OffscreenCanvas(n / 2, n / 2), g = h.getContext('2d'); g.imageSmoothingQuality = 'high'; g.drawImage(c, 0, 0, n / 2, n / 2); c = h; n /= 2; }
      if (n !== size) { const h = new OffscreenCanvas(size, size), g = h.getContext('2d'); g.imageSmoothingQuality = 'high'; g.drawImage(c, 0, 0, size, size); c = h; }
      return c;
    };
    const cream = 'rgb(252,247,237)';
    const paints = {
      full: (g, n) => { g.fillStyle = cream; g.fillRect(0, 0, n, n); draw(g, mark, n, 0.80); },
      maskable: (g, n) => { g.fillStyle = cream; g.fillRect(0, 0, n, n); draw(g, mark, n, 0.62); },
      cut: (g, n) => draw(g, cut, n, 0.98),
      // macOS: an 824 rounded square inset 100 in 1024, with a soft shadow.
      mac: (g, n) => {
        const k = n / 1024, r = 185 * k, x = 100 * k, w = 824 * k;
        g.save(); g.shadowColor = 'rgba(0,0,0,0.28)'; g.shadowBlur = 24 * k; g.shadowOffsetY = 10 * k;
        g.beginPath(); g.roundRect(x, x, w, w, r); g.fillStyle = cream; g.fill(); g.restore();
        g.save(); g.beginPath(); g.roundRect(x, x, w, w, r); g.clip(); draw(g, mark, n, 0.80 * 824 / 1024); g.restore();
      },
    };
    const out = [];
    for (const j of jobs) {
      const c = render(j.size, paints[j.style]);
      const blob = await c.convertToBlob({ type: 'image/png' });
      const bytes = new Uint8Array(await blob.arrayBuffer());
      let s = ''; for (let i = 0; i < bytes.length; i += 0x8000) s += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
      out.push(btoa(s));
    }
    return out;
  }, { src, jobs });
  jobs.forEach((j, i) => {
    const dest = j.out.startsWith('ico/') ? path.join(TMP, j.out) : path.join(APP, j.out);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, Buffer.from(results[i], 'base64'));
  });
  // Windows .ico: every size, each stored as PNG.
  const sizes = [16, 24, 32, 48, 64, 128, 256], pngs = sizes.map(s => fs.readFileSync(path.join(TMP, `ico/${s}.png`)));
  const head = Buffer.alloc(6 + 16 * sizes.length); head.writeUInt16LE(0, 0); head.writeUInt16LE(1, 2); head.writeUInt16LE(sizes.length, 4);
  let off = head.length;
  sizes.forEach((s, i) => { const e = 6 + 16 * i; head[e] = s % 256; head[e + 1] = s % 256; head.writeUInt16LE(1, e + 4); head.writeUInt16LE(32, e + 6); head.writeUInt32LE(pngs[i].length, e + 8); head.writeUInt32LE(off, e + 12); off += pngs[i].length; });
  fs.writeFileSync(`${APP}/windows/runner/resources/app_icon.ico`, Buffer.concat([head, ...pngs]));
  console.log('wrote', jobs.length, 'pngs + ico');
  await b.close();
})();
