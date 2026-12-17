import { ReactNode, useEffect, useState } from 'react';
import { NavLink, useNavigate } from 'react-router-dom';
import {
  LayoutDashboard,
  LibraryBig,
  Dumbbell,
  Wand2,
  Files,
  ScanLine,
  Sparkles,
  Settings as Cog,
  Command,
  Wifi,
  WifiOff,
} from 'lucide-react';
import { CommandPalette } from '../components/CommandPalette';
import { useApp } from '../lib/store';

const NAV = [
  { to: '/', label: 'Dashboard', icon: LayoutDashboard, end: true },
  { to: '/studio', label: 'Studio', icon: Wand2 },
  { to: '/bank', label: 'Question Bank', icon: LibraryBig },
  { to: '/practice', label: 'Practice', icon: Dumbbell },
  { to: '/papers', label: 'Papers', icon: Files },
  { to: '/omr', label: 'OMR Lab', icon: ScanLine },
  { to: '/mimi', label: 'MiMi AI', icon: Sparkles },
  { to: '/settings', label: 'Settings', icon: Cog },
];

export function AppShell({ children }: { children: ReactNode }) {
  const [paletteOpen, setPaletteOpen] = useState(false);
  const [online, setOnline] = useState(navigator.onLine);
  const accent = useApp((s) => s.settings.accent);
  const nav = useNavigate();

  useEffect(() => {
    document.documentElement.dataset.accent = accent;
  }, [accent]);

  useEffect(() => {
    const on = () => setOnline(true);
    const off = () => setOnline(false);
    window.addEventListener('online', on);
    window.addEventListener('offline', off);
    const key = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setPaletteOpen((v) => !v);
      }
    };
    window.addEventListener('keydown', key);
    return () => {
      window.removeEventListener('online', on);
      window.removeEventListener('offline', off);
      window.removeEventListener('keydown', key);
    };
  }, []);

  return (
    <div className="min-h-full flex">
      {/* ── Sidebar (desktop) ─────────────────────────────────────────── */}
      <aside className="hidden lg:flex w-[230px] shrink-0 flex-col border-r border-[rgba(139,151,184,.12)] bg-[rgba(7,10,20,.55)] backdrop-blur-xl sticky top-0 h-screen no-print">
        <div className="px-5 pt-6 pb-5">
          <div className="flex items-center gap-2.5">
            <div className="w-9 h-9 rounded-xl grid place-items-center text-[#06101a] font-bold text-lg glow-accent" style={{ background: 'linear-gradient(130deg,var(--accent),var(--accent-2))' }}>
              T
            </div>
            <div className="leading-tight">
              <div className="font-[family-name:var(--font-display)] font-semibold tracking-tight text-[15px]">
                Tutor's Desk
              </div>
              <div className="text-[11px] text-[var(--color-faint)] font-semibold tracking-[0.14em] uppercase">
                Nova · SSC 2027
              </div>
            </div>
          </div>
        </div>

        <nav className="flex-1 px-3 space-y-1 overflow-y-auto">
          {NAV.map(({ to, label, icon: Icon, end }) => (
            <NavLink
              key={to}
              to={to}
              end={end}
              className={({ isActive }) =>
                `group flex items-center gap-3 px-3 py-2.5 rounded-xl text-[13.5px] font-medium transition-all ${
                  isActive
                    ? 'text-[var(--color-ink)] bg-[rgba(var(--accent-rgb),.12)] border border-[rgba(var(--accent-rgb),.3)]'
                    : 'text-[var(--color-mute)] border border-transparent hover:text-[var(--color-ink)] hover:bg-[rgba(139,151,184,.08)]'
                }`
              }
            >
              {({ isActive }) => (
                <>
                  <Icon size={17} className={isActive ? 'text-[var(--accent)]' : 'opacity-70 group-hover:opacity-100'} />
                  {label}
                </>
              )}
            </NavLink>
          ))}
        </nav>

        <div className="p-3 space-y-2">
          <button className="btn btn-ghost w-full justify-between text-[13px]" onClick={() => setPaletteOpen(true)}>
            <span className="flex items-center gap-2 text-[var(--color-mute)]">
              <Command size={14} /> Quick search
            </span>
            <kbd className="text-[10px] px-1.5 py-0.5 rounded border border-[rgba(139,151,184,.25)] text-[var(--color-faint)]">
              ⌘K
            </kbd>
          </button>
          <div className={`flex items-center gap-2 px-3 py-2 text-[11.5px] font-medium ${online ? 'text-[var(--color-lime)]' : 'text-[var(--color-amber)]'}`}>
            {online ? <Wifi size={13} /> : <WifiOff size={13} />}
            {online ? 'Bank synced · offline-ready' : 'Offline — cached data only'}
          </div>
        </div>
      </aside>

      {/* ── Main column ───────────────────────────────────────────────── */}
      <div className="flex-1 min-w-0 flex flex-col">
        {/* Top bar (all sizes) */}
        <header className="lg:hidden sticky top-0 z-40 flex items-center justify-between px-4 py-3 border-b border-[rgba(139,151,184,.12)] bg-[rgba(7,10,20,.72)] backdrop-blur-xl no-print">
          <div className="flex items-center gap-2.5">
            <div className="w-8 h-8 rounded-lg grid place-items-center text-[#06101a] font-bold glow-accent" style={{ background: 'linear-gradient(130deg,var(--accent),var(--accent-2))' }}>
              T
            </div>
            <span className="font-[family-name:var(--font-display)] font-semibold tracking-tight text-sm">
              Tutor's Desk <span className="text-[var(--color-faint)] font-normal">Nova</span>
            </span>
          </div>
          <button className="btn btn-ghost !px-2.5 !py-2" onClick={() => setPaletteOpen(true)} aria-label="Search">
            <Command size={16} />
          </button>
        </header>

        <main className="flex-1 route-enter pb-24 lg:pb-0">{children}</main>

        {/* ── Bottom nav (mobile) ─────────────────────────────────────── */}
        <nav className="lg:hidden fixed bottom-0 inset-x-0 z-40 grid grid-cols-5 gap-1 px-2 pt-1.5 pb-[max(6px,env(safe-area-inset-bottom))] border-t border-[rgba(139,151,184,.14)] bg-[rgba(7,10,20,.88)] backdrop-blur-xl no-print">
          {NAV.filter((n) => ['/', '/studio', '/papers', '/practice'].includes(n.to)).map(({ to, label, icon: Icon, end }) => (
            <NavLink
              key={to}
              to={to}
              end={end}
              className={({ isActive }) =>
                `flex flex-col items-center gap-0.5 py-1.5 rounded-lg text-[10px] font-semibold transition-colors ${
                  isActive ? 'text-[var(--accent)]' : 'text-[var(--color-faint)]'
                }`
              }
            >
              <Icon size={19} />
              {label.split(' ')[0]}
            </NavLink>
          ))}
          <button
            onClick={() => nav('/settings')}
            className="flex flex-col items-center gap-0.5 py-1.5 rounded-lg text-[10px] font-semibold text-[var(--color-faint)]"
          >
            <Cog size={19} />
            More
          </button>
        </nav>
      </div>

      <CommandPalette open={paletteOpen} onClose={() => setPaletteOpen(false)} />
    </div>
  );
}
