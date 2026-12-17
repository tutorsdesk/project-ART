import { ReactNode } from 'react';
import { X } from 'lucide-react';

export function Modal({
  open,
  onClose,
  title,
  children,
  wide,
}: {
  open: boolean;
  onClose: () => void;
  title: string;
  children: ReactNode;
  wide?: boolean;
}) {
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-[80] flex items-end sm:items-center justify-center p-0 sm:p-4 no-print" onClick={onClose}>
      <div className="absolute inset-0 bg-[rgba(3,5,10,.72)] backdrop-blur-sm" />
      <div
        className={`glass-hi relative w-full ${wide ? 'max-w-3xl' : 'max-w-lg'} rounded-t-3xl sm:rounded-2xl max-h-[88vh] overflow-y-auto route-enter`}
        onClick={(e) => e.stopPropagation()}
      >
        <div className="sticky top-0 flex items-center justify-between px-5 py-4 border-b border-[rgba(139,151,184,.14)] bg-[rgba(14,21,38,.9)] backdrop-blur">
          <h3 className="font-[family-name:var(--font-display)] font-semibold tracking-tight">{title}</h3>
          <button onClick={onClose} className="p-1.5 rounded-lg hover:bg-[rgba(139,151,184,.12)] text-[var(--color-mute)]" aria-label="Close">
            <X size={17} />
          </button>
        </div>
        <div className="p-5">{children}</div>
      </div>
    </div>
  );
}

export function EmptyState({ icon, title, sub, action }: { icon: ReactNode; title: string; sub: string; action?: ReactNode }) {
  return (
    <div className="glass rounded-2xl py-14 px-6 flex flex-col items-center text-center gap-3">
      <div className="w-14 h-14 rounded-2xl grid place-items-center bg-[rgba(var(--accent-rgb),.1)] text-[var(--accent)]">{icon}</div>
      <div>
        <div className="font-[family-name:var(--font-display)] font-semibold text-lg">{title}</div>
        <div className="text-sm text-[var(--color-mute)] mt-1 max-w-sm">{sub}</div>
      </div>
      {action}
    </div>
  );
}

export function SectionTitle({ children, right }: { children: ReactNode; right?: ReactNode }) {
  return (
    <div className="flex items-end justify-between mb-4">
      <h2 className="font-[family-name:var(--font-display)] text-lg font-semibold tracking-tight">{children}</h2>
      {right}
    </div>
  );
}
