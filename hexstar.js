// HexStar — Psychedelic Islamic-Jewish Geometric Art
// Hue-cycling hexagonal tessellation with Stars of David,
// Islamic interlace, rosettes, wave interference, and trails.

const canvas = document.getElementById('c');
const ctx = canvas.getContext('2d');

let W, H;
function resize() {
  W = canvas.width = window.innerWidth * devicePixelRatio;
  H = canvas.height = window.innerHeight * devicePixelRatio;
  ctx.scale(devicePixelRatio, devicePixelRatio);
}
resize();
window.addEventListener('resize', resize);

// Actual CSS pixels for geometry
function cssW() { return window.innerWidth; }
function cssH() { return window.innerHeight; }

const HEX_SIZE = 60;
const TAU = Math.PI * 2;
const DEG = Math.PI / 180;

// ── Color ───────────────────────────────────────────────────────────

function hsvToRgb(h, s, v) {
  h = ((h % 1) + 1) % 1;
  const i = (h * 6) | 0;
  const f = h * 6 - i;
  const p = v * (1 - s);
  const q = v * (1 - f * s);
  const u = v * (1 - (1 - f) * s);
  let r, g, b;
  switch (i % 6) {
    case 0: r = v; g = u; b = p; break;
    case 1: r = q; g = v; b = p; break;
    case 2: r = p; g = v; b = u; break;
    case 3: r = p; g = q; b = v; break;
    case 4: r = u; g = p; b = v; break;
    default: r = v; g = p; b = q;
  }
  return `rgb(${r * 255 | 0},${g * 255 | 0},${b * 255 | 0})`;
}

function hsvToRgba(h, s, v, a) {
  h = ((h % 1) + 1) % 1;
  const i = (h * 6) | 0;
  const f = h * 6 - i;
  const p = v * (1 - s);
  const q = v * (1 - f * s);
  const u = v * (1 - (1 - f) * s);
  let r, g, b;
  switch (i % 6) {
    case 0: r = v; g = u; b = p; break;
    case 1: r = q; g = v; b = p; break;
    case 2: r = p; g = v; b = u; break;
    case 3: r = p; g = q; b = v; break;
    case 4: r = u; g = p; b = v; break;
    default: r = v; g = p; b = q;
  }
  return `rgba(${r * 255 | 0},${g * 255 | 0},${b * 255 | 0},${a})`;
}

// ── Geometry ────────────────────────────────────────────────────────

function hexCorners(cx, cy, size, offsetDeg) {
  const pts = [];
  for (let i = 0; i < 6; i++) {
    const a = (60 * i + offsetDeg) * DEG;
    pts.push([cx + size * Math.cos(a), cy + size * Math.sin(a)]);
  }
  return pts;
}

function starOfDavidLines(cx, cy, size) {
  const c = hexCorners(cx, cy, size, 30);
  return [
    [c[0], c[2]], [c[2], c[4]], [c[4], c[0]], // triangle 1
    [c[1], c[3]], [c[3], c[5]], [c[5], c[1]], // triangle 2
  ];
}

function interlaceLines(cx, cy, size, morph) {
  const outer = hexCorners(cx, cy, size, 30);
  const innerR = 0.35 + 0.3 * morph;
  const inner = hexCorners(cx, cy, size * innerR, 30);
  const mid = [];
  for (let i = 0; i < 6; i++) {
    mid.push([
      (outer[i][0] + outer[(i + 1) % 6][0]) / 2,
      (outer[i][1] + outer[(i + 1) % 6][1]) / 2,
    ]);
  }
  const lines = [];
  for (let i = 0; i < 6; i++) {
    lines.push([mid[i], inner[i]]);
    lines.push([mid[i], outer[i]]);
    lines.push([mid[i], outer[(i + 1) % 6]]);
    lines.push([inner[i], inner[(i + 3) % 6]]);
  }
  for (let i = 0; i < 6; i++) {
    lines.push([inner[i], inner[(i + 1) % 6]]);
  }
  return lines;
}

function rosetteLines(cx, cy, size, petals, phase) {
  const lines = [];
  for (let i = 0; i < petals; i++) {
    const a1 = (360 * i / petals + phase) * DEG;
    const a2 = (360 * ((i + 2) % petals) / petals + phase) * DEG;
    lines.push([
      [cx + size * Math.cos(a1), cy + size * Math.sin(a1)],
      [cx + size * Math.cos(a2), cy + size * Math.sin(a2)],
    ]);
  }
  return lines;
}

function rotate(pt, cx, cy, deg) {
  const a = deg * DEG;
  const dx = pt[0] - cx;
  const dy = pt[1] - cy;
  const cos = Math.cos(a);
  const sin = Math.sin(a);
  return [cx + dx * cos - dy * sin, cy + dx * sin + dy * cos];
}

// ── Grid ────────────────────────────────────────────────────────────

function* hexGrid(w, h, size) {
  const horiz = size * 2;
  const vert = size * Math.sqrt(3);
  const cols = (w / (horiz * 0.75) | 0) + 3;
  const rows = (h / vert | 0) + 3;
  for (let col = -1; col < cols; col++) {
    for (let row = -1; row < rows; row++) {
      const cx = col * horiz * 0.75;
      const cy = row * vert + (col % 2) * vert / 2;
      yield [col, row, cx, cy];
    }
  }
}

// ── Draw helpers ────────────────────────────────────────────────────

function drawLines(lines, cx, cy, angle) {
  for (const [p1, p2] of lines) {
    const r1 = rotate(p1, cx, cy, angle);
    const r2 = rotate(p2, cx, cy, angle);
    ctx.moveTo(r1[0], r1[1]);
    ctx.lineTo(r2[0], r2[1]);
  }
}

function drawPolygon(pts, cx, cy, angle) {
  const r0 = rotate(pts[0], cx, cy, angle);
  ctx.moveTo(r0[0], r0[1]);
  for (let i = 1; i < pts.length; i++) {
    const r = rotate(pts[i], cx, cy, angle);
    ctx.lineTo(r[0], r[1]);
  }
  ctx.closePath();
}

// ── Main loop ───────────────────────────────────────────────────────

let t = 0;

function frame() {
  const w = cssW();
  const h = cssH();

  // Trail: semi-transparent overlay
  ctx.fillStyle = 'rgba(10, 12, 28, 0.15)';
  ctx.fillRect(0, 0, w, h);

  const baseHue = (t * 0.04) % 1;
  const cxS = w / 2;
  const cyS = h / 2;
  const maxDim = Math.sqrt(w * w + h * h);

  // Three wave sources
  const wave1r = (t * 120) % maxDim;
  const wave2r = (t * 80 + 300) % maxDim;
  const wave3r = (t * 50 + 600) % maxDim;

  // Breathing hex size
  const breath = Math.sin(t * 0.25) * 0.1;
  const hSize = HEX_SIZE * (1 + breath);

  for (const [col, row, cx, cy] of hexGrid(w, h, hSize)) {
    const dx = cx - cxS;
    const dy = cy - cyS;
    const dist = Math.sqrt(dx * dx + dy * dy);
    const angToCtr = Math.atan2(dy, dx);

    // Wave interference
    const w1 = Math.exp(-(dist - wave1r) ** 2 / 15000);
    const w2 = Math.exp(-(dist - wave2r) ** 2 / 20000);
    const w3 = Math.exp(-(dist - wave3r) ** 2 / 25000);
    const wave = Math.min(1, w1 + w2 + w3);

    // Per-cell hue
    const cellHue = baseHue + dist * 0.001 + angToCtr / TAU * 0.3 + wave * 0.15;

    // Rotation
    const spiral = angToCtr * 0.5 / DEG;
    const wobble = Math.sin(dist * 0.008 + t * 0.7) * 25;
    const pulseRot = Math.sin(t * 0.4 + dist * 0.005) * 10;
    const cellAngle = t * 8 + spiral + wobble + pulseRot;

    // Morph & size pulse
    const morph = (Math.sin(t * 0.6 + dist * 0.01) + 1) / 2;
    const sizePulse = 1 + 0.15 * Math.sin(t * 0.8 + dist * 0.007);

    // ── Interlace ───────────────────────────────────────────
    ctx.beginPath();
    ctx.strokeStyle = hsvToRgb(cellHue + 0.15, 0.7, 0.5 + 0.5 * wave);
    ctx.lineWidth = 1;
    drawLines(interlaceLines(cx, cy, hSize * 0.95 * sizePulse, morph), cx, cy, cellAngle);
    ctx.stroke();

    // ── Rosette ─────────────────────────────────────────────
    ctx.beginPath();
    ctx.strokeStyle = hsvToRgb(cellHue + 0.5, 0.6, 0.3 + 0.4 * wave);
    const rosettePhase = t * 20 + dist * 0.1;
    drawLines(rosetteLines(cx, cy, hSize * 0.4 * sizePulse, 6, rosettePhase), cx, cy, cellAngle * 0.5);
    ctx.stroke();

    // ── Star of David ───────────────────────────────────────
    ctx.beginPath();
    ctx.strokeStyle = hsvToRgb(cellHue, 0.9, 0.6 + 0.4 * wave);
    ctx.lineWidth = 1.2;
    const starSize = hSize * (0.45 + 0.2 * Math.sin(t * 0.5 + dist * 0.005)) * sizePulse;
    drawLines(starOfDavidLines(cx, cy, starSize), cx, cy, cellAngle);
    ctx.stroke();

    // ── Hex border ──────────────────────────────────────────
    ctx.beginPath();
    ctx.strokeStyle = hsvToRgb(cellHue + 0.33, 0.4, 0.25 + 0.2 * wave);
    ctx.lineWidth = 0.8;
    drawPolygon(hexCorners(cx, cy, hSize * sizePulse, 30), cx, cy, cellAngle);
    ctx.stroke();
  }

  t += 1 / 60;
  requestAnimationFrame(frame);
}

// First frame: full clear
ctx.fillStyle = '#0a0c1c';
ctx.fillRect(0, 0, cssW(), cssH());
requestAnimationFrame(frame);
