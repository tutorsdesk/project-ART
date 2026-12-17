// A4 OMR answer sheet — every bubble is absolutely positioned at the exact
// mm coordinates from omr/geometry.ts, the same numbers the photo scanner
// samples, so print and scan always agree.

import {
  SHEET_W,
  SHEET_H,
  MARK_POS,
  MARK_SIZE,
  GRID_LEFT,
  GRID_TOP,
  ROW_LABEL_W,
  BUBBLE_STEP,
  BUBBLE_D,
  layout,
  bubbleCenter,
  OPTION_LETTERS,
} from '../omr/geometry';
import { bn } from '../lib/subjects';

export interface OmrSheetProps {
  total: number;
  title: string;
  subjectCode?: string;
  prefill?: { set?: string; code?: string };
  /** overlay of detected answers (scan review) */
  detected?: number[];
}

export function OmrSheet({ total, title, subjectCode, prefill, detected }: OmrSheetProps) {
  const lay = layout(total);
  const questions = Array.from({ length: lay.total }, (_, i) => i + 1);
  const groupW = ROW_LABEL_W + BUBBLE_STEP * 3;

  return (
    <div
      className="omr-sheet relative bg-white text-black"
      style={{
        width: `${SHEET_W}mm`,
        height: `${SHEET_H}mm`,
        boxSizing: 'border-box',
        fontFamily: "'Hind Siliguri', sans-serif",
        color: '#111',
        overflow: 'hidden',
      }}
    >
      {/* Registration marks — scanner lock points */}
      {MARK_POS.map(([x, y], i) => (
        <div
          key={i}
          data-mark={i}
          style={{
            position: 'absolute',
            left: `${x}mm`,
            top: `${y}mm`,
            width: `${MARK_SIZE}mm`,
            height: `${MARK_SIZE}mm`,
            background: '#111',
          }}
        />
      ))}

      {/* Header */}
      <div style={{ position: 'absolute', left: '14mm', right: '14mm', top: '17mm', textAlign: 'center' }}>
        <div style={{ fontSize: '6pt', letterSpacing: '0.3em', color: '#666', textTransform: 'uppercase' }}>
          Tutor's Desk · OMR Answer Sheet
        </div>
        <div style={{ fontSize: '13pt', fontWeight: 700, marginTop: '1mm', lineHeight: 1.2 }}>{title}</div>
        <div style={{ fontSize: '8.5pt', color: '#333', marginTop: '0.5mm' }}>
          {subjectCode ? `${subjectCode} · ` : ''}
          {bn(total)}টি প্রশ্ন · ক, খ, গ, ঘ-এর যেকোনো একটি গোল পূরণ করুন
        </div>
      </div>

      {/* Identity band */}
      <div
        style={{
          position: 'absolute',
          left: '14mm',
          right: '14mm',
          top: '34mm',
          display: 'flex',
          gap: '4mm',
          fontSize: '8.5pt',
          padding: '1.6mm 3mm',
          border: '0.3mm solid #333',
          alignItems: 'baseline',
        }}
      >
        <span style={{ flex: 1 }}>
          নাম: <span style={{ borderBottom: '0.25mm solid #777', display: 'inline-block', width: '50mm' }}>&nbsp;</span>
        </span>
        <span>
          রোল: <span style={{ borderBottom: '0.25mm solid #777', display: 'inline-block', width: '24mm' }}>&nbsp;</span>
        </span>
        {prefill?.set !== undefined && (
          <span>
            সেট: <b>{prefill.set}</b>
          </span>
        )}
        {prefill?.code !== undefined && (
          <span>
            কোড: <b>{prefill.code}</b>
          </span>
        )}
      </div>

      {/* Question grid — absolute, geometry-locked */}
      <div style={{ position: 'absolute', inset: 0 }}>
        {questions.map((no) => {
          const i = no - 1;
          const col = Math.min(lay.columns - 1, Math.floor(i / lay.perColumn));
          const row = i % lay.perColumn;
          const x0 = GRID_LEFT + col * (lay.colWidth + 6);
          const y0 = GRID_TOP + row * lay.rowH + lay.rowH / 2;
          const numCx = x0 + (lay.colWidth - groupW) / 2 + ROW_LABEL_W / 2;
          return (
            <div key={no}>
              {/* question number */}
              <span
                style={{
                  position: 'absolute',
                  left: `${numCx - 4}mm`,
                  top: `${y0 - 1.5}mm`,
                  width: '8mm',
                  textAlign: 'right',
                  fontSize: '8pt',
                  fontWeight: 600,
                  lineHeight: '3mm',
                }}
              >
                {no}
              </span>
              {/* bubbles */}
              {OPTION_LETTERS.map((letter, opt) => {
                const [cx, cy] = bubbleCenter(no, opt, lay);
                const isDetected = detected && detected[no - 1] === opt;
                return (
                  <span
                    key={opt}
                    data-q={no}
                    data-opt={opt}
                    style={{
                      position: 'absolute',
                      left: `${cx - BUBBLE_D / 2}mm`,
                      top: `${cy - BUBBLE_D / 2}mm`,
                      width: `${BUBBLE_D}mm`,
                      height: `${BUBBLE_D}mm`,
                      borderRadius: '50%',
                      border: '0.35mm solid #b03060',
                      display: 'grid',
                      placeItems: 'center',
                      fontSize: '6pt',
                      lineHeight: 1,
                      color: '#b03060',
                      background: isDetected ? '#111' : 'transparent',
                    }}
                  >
                    <span style={{ color: isDetected ? '#fff' : undefined }}>{letter}</span>
                  </span>
                );
              })}
            </div>
          );
        })}
      </div>

      {/* Footer */}
      <div
        style={{
          position: 'absolute',
          left: '14mm',
          right: '14mm',
          bottom: '9mm',
          display: 'flex',
          justifyContent: 'space-between',
          fontSize: '7pt',
          color: '#555',
        }}
      >
        <span>একাধিক গোল পূরণ সঠিক ধরা হবে না</span>
        <span>
          প্রশ্ন {bn(1)}–{bn(lay.total)}
        </span>
        <span>tutors desk · nova</span>
      </div>
    </div>
  );
}
