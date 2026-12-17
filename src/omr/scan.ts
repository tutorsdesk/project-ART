// ─── OMR photo scanner ───────────────────────────────────────────────────────
// Pipeline: grayscale → Otsu → connected components → corner-mark detection
// → homography to sheet mm-space → bubble sampling → answer decode.
// If auto-detection fails, the caller supplies 4 manual corners instead.

import { MARK_CENTER, SHEET_W, SHEET_H, layout, bubbleCenter, BUBBLE_R } from './geometry';

export interface Corners {
  /** image px, order TL, TR, BR, BL */
  tl: [number, number];
  tr: [number, number];
  br: [number, number];
  bl: [number, number];
}

export interface BubbleSample {
  mean: number; // 0..1 luminance of the bubble centre disc
  filled: boolean;
  confidence: number; // 0..1
}

export interface ScanResult {
  answers: number[]; // option index per question, -1 = blank
  ambiguous: number[]; // questions with more than one dark bubble
  samples: BubbleSample[][]; // [question][option]
  background: number;
  corners: Corners;
  auto: boolean;
}

export interface Gray {
  data: Uint8ClampedArray; // luminance 0..255
  w: number;
  h: number;
}

/** Draw an image element into a working canvas, capped at `maxDim`. */
export function toGray(img: HTMLImageElement, maxDim = 1400): Gray {
  const scale = Math.min(1, maxDim / Math.max(img.naturalWidth, img.naturalHeight));
  const w = Math.max(1, Math.round(img.naturalWidth * scale));
  const h = Math.max(1, Math.round(img.naturalHeight * scale));
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  const ctx = c.getContext('2d', { willReadFrequently: true })!;
  ctx.drawImage(img, 0, 0, w, h);
  const rgba = ctx.getImageData(0, 0, w, h).data;
  const lum = new Uint8ClampedArray(w * h);
  for (let i = 0, p = 0; i < lum.length; i++, p += 4) {
    lum[i] = (rgba[p] * 299 + rgba[p + 1] * 587 + rgba[p + 2] * 114) / 1000;
  }
  return { data: lum, w, h };
}

/** Otsu's threshold on a grayscale image. */
export function otsu(g: Gray): number {
  const hist = new Uint32Array(256);
  for (let i = 0; i < g.data.length; i++) hist[g.data[i]]++;
  const total = g.data.length;
  let sum = 0;
  for (let t = 0; t < 256; t++) sum += t * hist[t];
  let sumB = 0;
  let wB = 0;
  let best = 0;
  let bestVar = -1;
  for (let t = 0; t < 256; t++) {
    wB += hist[t];
    if (wB === 0) continue;
    const wF = total - wB;
    if (wF === 0) break;
    sumB += t * hist[t];
    const mB = sumB / wB;
    const mF = (sum - sumB) / wF;
    const between = wB * wF * (mB - mF) * (mB - mF);
    if (between > bestVar) {
      bestVar = between;
      best = t;
    }
  }
  return best;
}

interface Component {
  cx: number;
  cy: number;
  x0: number;
  y0: number;
  x1: number;
  y1: number;
  n: number;
}

/** Dark connected components (8-connectivity) with size/shape filtering. */
function components(g: Gray, thresh: number): Component[] {
  const { w, h, data } = g;
  const labels = new Int32Array(w * h).fill(0);
  const out: Component[] = [];
  const stack: number[] = [];
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const idx = y * w + x;
      if (data[idx] > thresh || labels[idx]) continue;
      // BFS flood
      labels[idx] = 1;
      stack.length = 0;
      stack.push(idx);
      let n = 0;
      let sx = 0;
      let sy = 0;
      let x0 = x;
      let y0 = y;
      let x1 = x;
      let y1 = y;
      while (stack.length) {
        const p = stack.pop()!;
        const px = p % w;
        const py = (p / w) | 0;
        n++;
        sx += px;
        sy += py;
        if (px < x0) x0 = px;
        if (px > x1) x1 = px;
        if (py < y0) y0 = py;
        if (py > y1) y1 = py;
        for (let dy = -1; dy <= 1; dy++) {
          for (let dx = -1; dx <= 1; dx++) {
            const nx = px + dx;
            const ny = py + dy;
            if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
            const ni = ny * w + nx;
            if (labels[ni] || data[ni] > thresh) continue;
            labels[ni] = 1;
            stack.push(ni);
          }
        }
      }
      if (n < 16) continue;
      out.push({ cx: sx / n, cy: sy / n, x0, y0, x1, y1, n });
    }
  }
  return out;
}

/**
 * Find the 4 corner registration marks. Returns their centres ordered
 * TL, TR, BR, BL — or null when the sheet cannot be locked.
 */
export function detectCorners(g: Gray): Corners | null {
  const imgArea = g.w * g.h;
  const thresh = otsu(g);
  // Registration marks are solid dark squares: high fill ratio, mid size.
  const cands = components(g, thresh).filter((c) => {
    const bw = c.x1 - c.x0 + 1;
    const bh = c.y1 - c.y0 + 1;
    const area = bw * bh;
    const fill = c.n / area;
    const aspect = bw / bh;
    const rel = area / imgArea;
    return fill > 0.55 && aspect > 0.5 && aspect < 2 && rel > 0.00015 && rel < 0.012;
  });
  if (cands.length < 4) return null;

  // Pick the quadrilateral spanning the image: extremes of the diagonals.
  // `pick` returns the MAXIMUM of each score, so signs are set accordingly:
  // TL minimises (x+y), BR maximises (x+y), TR maximises (x−y), BL minimises.
  const scoreTL = (c: Component) => -(c.cx + c.cy);
  const scoreBR = (c: Component) => c.cx + c.cy;
  const scoreTR = (c: Component) => c.cx - c.cy;
  const scoreBL = (c: Component) => -(c.cx - c.cy);
  const pick = (s: (c: Component) => number) => cands.reduce((a, b) => (s(a) > s(b) ? a : b));
  const tl = pick(scoreTL);
  const br = pick(scoreBR);
  const tr = pick(scoreTR);
  const bl = pick(scoreBL);
  const uniq = new Set([tl, tr, br, bl]);
  if (uniq.size < 4) return null;

  // Reject degenerate geometry (sheet must be roughly rectangular on screen).
  const widthTop = dist(tl.cx, tl.cy, tr.cx, tr.cy);
  const widthBot = dist(bl.cx, bl.cy, br.cx, br.cy);
  const heightL = dist(tl.cx, tl.cy, bl.cx, bl.cy);
  const heightR = dist(tr.cx, tr.cy, br.cx, br.cy);
  const minW = Math.min(g.w, g.h) * 0.25;
  if (widthTop < minW || widthBot < minW || heightL < minW || heightR < minW) return null;
  if (Math.abs(widthTop - widthBot) / Math.max(widthTop, widthBot) > 0.45) return null;
  if (Math.abs(heightL - heightR) / Math.max(heightL, heightR) > 0.45) return null;

  return {
    tl: [tl.cx, tl.cy],
    tr: [tr.cx, tr.cy],
    br: [br.cx, br.cy],
    bl: [bl.cx, bl.cy],
  };
}

function dist(ax: number, ay: number, bx: number, by: number) {
  return Math.hypot(ax - bx, ay - by);
}

// ─── Homography ──────────────────────────────────────────────────────────────
// Solve 8×8 linear system mapping canonical mm-points → image px-points.

export function solveHomography(src: [number, number][], dst: [number, number][]): number[] {
  // src: canonical (4), dst: image px (4) → h (8)
  const A: number[][] = [];
  const b: number[] = [];
  for (let i = 0; i < 4; i++) {
    const [x, y] = src[i];
    const [u, v] = dst[i];
    A.push([x, y, 1, 0, 0, 0, -x * u, -y * u]);
    b.push(u);
    A.push([0, 0, 0, x, y, 1, -x * v, -y * v]);
    b.push(v);
  }
  return gauss(A, b);
}

function gauss(A: number[][], b: number[]): number[] {
  const n = b.length;
  for (let i = 0; i < n; i++) {
    // pivot
    let max = i;
    for (let r = i + 1; r < n; r++) if (Math.abs(A[r][i]) > Math.abs(A[max][i])) max = r;
    if (max !== i) {
      [A[i], A[max]] = [A[max], A[i]];
      [b[i], b[max]] = [b[max], b[i]];
    }
    const piv = A[i][i];
    if (Math.abs(piv) < 1e-12) throw new Error('singular homography');
    for (let c = i; c < n; c++) A[i][c] /= piv;
    b[i] /= piv;
    for (let r = 0; r < n; r++) {
      if (r === i) continue;
      const f = A[r][i];
      if (f === 0) continue;
      for (let c = i; c < n; c++) A[r][c] -= f * A[i][c];
      b[r] -= f * b[i];
    }
  }
  return b;
}

export function applyH(h: number[], x: number, y: number): [number, number] {
  const w = h[6] * x + h[7] * y + 1;
  return [(h[0] * x + h[1] * y + h[2]) / w, (h[3] * x + h[4] * y + h[5]) / w];
}

// ─── Bubble sampling ─────────────────────────────────────────────────────────

function discMean(g: Gray, cx: number, cy: number, r: number): number {
  const r2 = r * r;
  let sum = 0;
  let n = 0;
  const x0 = Math.max(0, Math.floor(cx - r));
  const x1 = Math.min(g.w - 1, Math.ceil(cx + r));
  const y0 = Math.max(0, Math.floor(cy - r));
  const y1 = Math.min(g.h - 1, Math.ceil(cy + r));
  for (let y = y0; y <= y1; y++) {
    for (let x = x0; x <= x1; x++) {
      const dx = x - cx;
      const dy = y - cy;
      if (dx * dx + dy * dy > r2) continue;
      sum += g.data[y * g.w + x];
      n++;
    }
  }
  return n ? sum / n / 255 : 1;
}

/**
 * Sample every bubble of an OMR sheet and decode the answers.
 * `total` = number of questions on the sheet; corners = registration points.
 */
export function scanSheet(g: Gray, corners: Corners, total: number): ScanResult {
  // Canonical mm-space: homography from sheet mark centres → image px.
  const src = MARK_CENTER as unknown as [number, number][];
  const dst: [number, number][] = [corners.tl, corners.tr, corners.br, corners.bl];
  const h = solveHomography(src, dst);

  const lay = layout(total);
  const samples: BubbleSample[][] = [];
  const answers: number[] = [];
  const ambiguous: number[] = [];

  // Local pixel scale: how many px does 1 mm occupy near the sheet centre?
  const [ax, ay] = applyH(h, SHEET_W / 2, SHEET_H / 2);
  const [bx] = applyH(h, SHEET_W / 2 + 5, SHEET_H / 2);
  const pxPerMm = Math.max(0.5, dist(ax, ay, bx, ay) / 5);
  const rPx = Math.max(1.5, BUBBLE_R * 0.62 * pxPerMm);

  // Paper background estimate from the brightest quartile of all centres.
  const all: number[] = [];
  const centers: [number, number][][] = [];
  for (let no = 1; no <= lay.total; no++) {
    const row: [number, number][] = [];
    for (let opt = 0; opt < 4; opt++) {
      const [mx, my] = bubbleCenter(no, opt, lay);
      const [ix, iy] = applyH(h, mx, my);
      row.push([ix, iy]);
      all.push(discMean(g, ix, iy, rPx));
    }
    centers.push(row);
  }
  const sorted = [...all].sort((a, b) => b - a);
  const background = sorted[Math.floor(sorted.length * 0.25)] || 0.9;
  // Template outlines are light; graphite is dark. Threshold sits well below
  // the paper level with a margin for shadows and scanner noise.
  const threshold = Math.min(0.58, background * 0.72);

  for (let i = 0; i < centers.length; i++) {
    const means = centers[i].map(([x, y]) => discMean(g, x, y, rPx));
    const marks = means.map((m) => m < threshold);
    const darkIdx: number[] = [];
    means.forEach((m, k) => {
      if (marks[k]) darkIdx.push(k);
    });
    let chosen = -1;
    if (darkIdx.length > 0) {
      // Darkest bubble wins; multiple darks → ambiguity flag.
      chosen = darkIdx.reduce((a, b) => (means[a] <= means[b] ? a : b));
      if (darkIdx.length > 1) ambiguous.push(i + 1);
    }
    answers.push(chosen);
    samples.push(
      means.map((m) => ({
        mean: m,
        filled: m < threshold,
        confidence: Math.min(1, Math.abs(m - threshold) / Math.max(0.08, threshold * 0.5)),
      })),
    );
  }

  return { answers, ambiguous, samples, background, corners, auto: true };
}

/** Load a File/Blob into an HTMLImageElement. */
export function loadImage(file: Blob): Promise<HTMLImageElement> {
  return new Promise((resolve, reject) => {
    const url = URL.createObjectURL(file);
    const img = new Image();
    img.onload = () => {
      URL.revokeObjectURL(url);
      resolve(img);
    };
    img.onerror = () => {
      URL.revokeObjectURL(url);
      reject(new Error('Image failed to load'));
    };
    img.src = url;
  });
}
