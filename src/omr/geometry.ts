// ─── OMR sheet geometry — single source of truth ─────────────────────────────
// The sheet renderer draws from these numbers and the photo scanner samples
// at these same numbers, so a printed sheet and its photo always line up.
// Units: millimetres on A4 portrait (210 × 297).

export const SHEET_W = 210;
export const SHEET_H = 297;

/** Corner registration marks (solid squares the scanner locks onto). */
export const MARK_SIZE = 7;
export const MARK_INSET = 8;

/** Corners in clockwise order: TL, TR, BR, BL (x, y = top-left of square). */
export const MARK_POS: [number, number][] = [
  [MARK_INSET, MARK_INSET],
  [SHEET_W - MARK_INSET - MARK_SIZE, MARK_INSET],
  [SHEET_W - MARK_INSET - MARK_SIZE, SHEET_H - MARK_INSET - MARK_SIZE],
  [MARK_INSET, SHEET_H - MARK_INSET - MARK_SIZE],
];

/** Centres of the four marks — the scanner's registration points. */
export const MARK_CENTER: [number, number][] = MARK_POS.map(([x, y]) => [x + MARK_SIZE / 2, y + MARK_SIZE / 2]);

// Header band & grid -----------------------------------------------------------
export const GRID_TOP = 48;
export const GRID_BOTTOM = 268;
export const GRID_LEFT = 14;
export const GRID_RIGHT = 196;
export const MAX_PER_COLUMN = 25;
export const COL_GAP = 6;

export const BUBBLE_D = 3.4; // bubble diameter (mm)
export const BUBBLE_R = BUBBLE_D / 2;
export const ROW_LABEL_W = 9; // width reserved for the question number
export const BUBBLE_STEP = 7.2; // centre-to-centre spacing (mm)

export interface OmrLayout {
  total: number;
  columns: number;
  perColumn: number;
  colWidth: number;
  rowH: number;
}

export function layout(total: number): OmrLayout {
  const t = Math.max(1, Math.min(100, Math.floor(total)));
  const columns = Math.max(1, Math.min(4, Math.ceil(t / MAX_PER_COLUMN)));
  const perColumn = Math.ceil(t / columns);
  const colWidth = (GRID_RIGHT - GRID_LEFT - COL_GAP * (columns - 1)) / columns;
  const rowH = (GRID_BOTTOM - GRID_TOP) / perColumn;
  return { total: t, columns, perColumn, colWidth, rowH };
}

/** Centre of the bubble for question `no` (1-based) and option `opt` (0-3). */
export function bubbleCenter(no: number, opt: number, lay: OmrLayout): [number, number] {
  const i = no - 1;
  const col = Math.min(lay.columns - 1, Math.floor(i / lay.perColumn));
  const row = i % lay.perColumn;
  const x0 = GRID_LEFT + col * (lay.colWidth + COL_GAP);
  const y0 = GRID_TOP + row * lay.rowH + lay.rowH / 2;
  // number | bubbles, centred as a group inside the column
  const groupW = ROW_LABEL_W + BUBBLE_STEP * 3;
  const startX = x0 + (lay.colWidth - groupW) / 2 + ROW_LABEL_W;
  return [startX + opt * BUBBLE_STEP, y0];
}

export const OPTION_LETTERS = ['ক', 'খ', 'গ', 'ঘ'];

/** Small dark square inside the header for sheet-type detection (optional). */
export const PREFILL_BAND_Y = 30;
