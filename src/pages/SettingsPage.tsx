import { useRef, useState } from 'react';
import { Cog, User, Sparkles, Palette, Database, Check, Download, Upload, Trash2, KeyRound } from 'lucide-react';
import { useApp } from '../lib/store';
import type { SavedPaper, PracticeResult, ScanRecord } from '../lib/types';
import { bn } from '../lib/subjects';
import { downloadJson } from '../lib/util';
import { SectionTitle } from '../components/Modal';

const ACCENTS = [
  { id: 'teal', label: 'Aurora Teal', color: '#7fe7dc' },
  { id: 'violet', label: 'Nebula Violet', color: '#a78bfa' },
  { id: 'amber', label: 'Solar Amber', color: '#ffc93c' },
] as const;

export function SettingsPage() {
  const { settings, setSettings, papers, results, scans, clearAll } = useApp();
  const [savedFlash, setSavedFlash] = useState('');
  const fileRef = useRef<HTMLInputElement>(null);

  const flash = (m: string) => {
    setSavedFlash(m);
    setTimeout(() => setSavedFlash(''), 1800);
  };

  const exportData = () => {
    downloadJson(
      { v: 1, at: Date.now(), papers, results, scans, settings },
      `tutors-desk-backup-${new Date().toISOString().slice(0, 10)}.json`,
    );
  };

  const importData = (f: File) => {
    const r = new FileReader();
    r.onload = () => {
      try {
        const d = JSON.parse(String(r.result));
        if (!Array.isArray(d.papers)) throw new Error('bad file');
        const store = useApp.getState();
        (d.papers as SavedPaper[]).forEach((p) => store.savePaper(p));
        ((d.results ?? []) as PracticeResult[]).forEach((x) => store.addResult(x));
        ((d.scans ?? []) as ScanRecord[]).forEach((x) => store.addScan(x));
        if (d.settings) store.setSettings(d.settings);
        flash('Backup restored');
      } catch {
        alert('Invalid backup file');
      }
    };
    r.readAsText(f);
  };

  return (
    <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-10 py-8 space-y-8">
      <header className="flex items-center gap-3">
        <div className="w-11 h-11 rounded-2xl grid place-items-center bg-[rgba(var(--accent-rgb),.1)] text-[var(--accent)]">
          <Cog size={22} />
        </div>
        <div>
          <h1 className="font-[family-name:var(--font-display)] text-2xl font-bold tracking-tight">Settings</h1>
          <p className="text-[13px] text-[var(--color-mute)]">Everything stays on this device.</p>
        </div>
        {savedFlash && (
          <span className="ml-auto chip border border-[rgba(74,222,128,.4)] bg-[rgba(74,222,128,.08)] text-[var(--color-lime)]">
            <Check size={12} /> {savedFlash}
          </span>
        )}
      </header>

      {/* Profile */}
      <section className="glass rounded-2xl p-5 space-y-4">
        <SectionTitle>
          <span className="flex items-center gap-2">
            <User size={16} className="text-[var(--accent)]" /> Profile
          </span>
        </SectionTitle>
        <div className="grid sm:grid-cols-2 gap-4">
          <div>
            <Label>তোমার নাম</Label>
            <input
              className="field mt-2"
              placeholder="Tutor name (prints on papers)"
              value={settings.studentName}
              onChange={(e) => setSettings({ studentName: e.target.value })}
            />
          </div>
          <div>
            <Label>প্রতিষ্ঠান</Label>
            <input
              className="field mt-2"
              placeholder="School / coaching centre"
              value={settings.schoolName}
              onChange={(e) => setSettings({ schoolName: e.target.value })}
            />
          </div>
          <div className="sm:col-span-2">
            <Label>ডিফল্ট পেপার টাইটেল</Label>
            <input
              className="field mt-2"
              placeholder="e.g. মডেল টেস্ট ০১"
              value={settings.defaultPaperTitle}
              onChange={(e) => setSettings({ defaultPaperTitle: e.target.value })}
            />
          </div>
        </div>
        <Toggle
          on={settings.omrPrefill}
          onChange={(v) => setSettings({ omrPrefill: v })}
          label="OMR শিটে সেট ও সাবজেক্ট কোড prefill"
          hint="Blank identity fields when off"
        />
        <Toggle
          on={settings.pro}
          onChange={(v) => setSettings({ pro: v })}
          label="Pro (local)"
          hint="Keeps watermarks off printed papers — this build needs no server."
        />
      </section>

      {/* Appearance */}
      <section className="glass rounded-2xl p-5 space-y-4">
        <SectionTitle>
          <span className="flex items-center gap-2">
            <Palette size={16} className="text-[var(--accent)]" /> Appearance
          </span>
        </SectionTitle>
        <div className="grid grid-cols-3 gap-3">
          {ACCENTS.map((a) => (
            <button
              key={a.id}
              onClick={() => setSettings({ accent: a.id })}
              className={`rounded-xl border p-3.5 text-center transition-all ${
                settings.accent === a.id ? 'border-[rgba(var(--accent-rgb),.6)] bg-[rgba(var(--accent-rgb),.08)]' : 'border-[rgba(139,151,184,.18)] hover:border-[rgba(139,151,184,.35)]'
              }`}
            >
              <span className="w-7 h-7 rounded-full mx-auto block mb-2" style={{ background: a.color, boxShadow: `0 0 14px ${a.color}88` }} />
              <span className="text-[12px] font-semibold">{a.label}</span>
            </button>
          ))}
        </div>
      </section>

      {/* MiMi / AI */}
      <section className="glass rounded-2xl p-5 space-y-4">
        <SectionTitle>
          <span className="flex items-center gap-2">
            <Sparkles size={16} className="text-[var(--color-violet)]" /> MiMi AI
          </span>
        </SectionTitle>
        <div className="rounded-xl border border-[rgba(139,151,184,.16)] bg-[rgba(5,7,14,.4)] px-4 py-3 text-[13px] text-[var(--color-mute)] leading-relaxed">
          MiMi uses Google Gemini. Your key is stored only in this browser and sent only to Google.
          Get a free key at <span className="text-[var(--accent)]">aistudio.google.com/apikey</span>.
        </div>
        <div>
          <Label>API key</Label>
          <div className="flex gap-2 mt-2">
            <input
              type="password"
              className="field"
              placeholder="AIza…"
              value={settings.geminiKey}
              onChange={(e) => setSettings({ geminiKey: e.target.value.trim() })}
            />
            <button className="btn btn-ghost shrink-0" onClick={() => flash('Key saved')}>
              <KeyRound size={15} />
            </button>
          </div>
        </div>
        <div>
          <Label>Model</Label>
          <select className="field mt-2" value={settings.geminiModel} onChange={(e) => setSettings({ geminiModel: e.target.value })}>
            <option value="gemini-2.5-flash">gemini-2.5-flash (fast)</option>
            <option value="gemini-2.5-pro">gemini-2.5-pro (strongest)</option>
            <option value="gemini-2.0-flash">gemini-2.0-flash</option>
          </select>
        </div>
      </section>

      {/* Data */}
      <section className="glass rounded-2xl p-5 space-y-4">
        <SectionTitle>
          <span className="flex items-center gap-2">
            <Database size={16} className="text-[var(--color-amber)]" /> Data
          </span>
        </SectionTitle>
        <div className="grid sm:grid-cols-3 gap-3 text-center">
          <Stat v={bn(papers.length)} l="পেপার" />
          <Stat v={bn(results.length)} l="প্র্যাকটিস" />
          <Stat v={bn(scans.length)} l="স্ক্যান" />
        </div>
        <div className="flex flex-wrap gap-2.5">
          <button className="btn btn-ghost" onClick={exportData}>
            <Download size={15} /> Export backup
          </button>
          <button className="btn btn-ghost" onClick={() => fileRef.current?.click()}>
            <Upload size={15} /> Import
          </button>
          <input ref={fileRef} type="file" accept="application/json" className="hidden" onChange={(e) => e.target.files?.[0] && importData(e.target.files[0])} />
          <button
            className="btn btn-danger ml-auto"
            onClick={() => {
              if (confirm('Erase all local data (papers, results, scans, settings)?')) clearAll();
            }}
          >
            <Trash2 size={15} /> Erase everything
          </button>
        </div>
      </section>

      <footer className="text-center text-[11.5px] text-[var(--color-faint)] pb-4">
        Tutor's Desk Nova · rebuild of tutorsdesk/SSC · v2.0
      </footer>
    </div>
  );
}

function Label({ children }: { children: React.ReactNode }) {
  return <div className="text-[12px] font-semibold uppercase tracking-wider text-[var(--color-faint)]">{children}</div>;
}

function Toggle({ on, onChange, label, hint }: { on: boolean; onChange: (v: boolean) => void; label: string; hint?: string }) {
  return (
    <button className="w-full flex items-center gap-3.5 rounded-xl border border-[rgba(139,151,184,.16)] bg-[rgba(5,7,14,.4)] px-4 py-3 text-left hover:border-[rgba(var(--accent-rgb),.35)] transition-all" onClick={() => onChange(!on)}>
      <span className="flex-1">
        <span className="block text-[13.5px] font-semibold bn">{label}</span>
        {hint && <span className="block text-[11.5px] text-[var(--color-faint)] mt-0.5">{hint}</span>}
      </span>
      <span
        className={`w-11 h-6 rounded-full p-0.5 transition-all shrink-0 ${on ? 'bg-[var(--accent)]' : 'bg-[rgba(139,151,184,.25)]'}`}
      >
        <span className={`block w-5 h-5 rounded-full bg-white transition-transform ${on ? 'translate-x-5' : ''}`} />
      </span>
    </button>
  );
}

function Stat({ v, l }: { v: string; l: string }) {
  return (
    <div className="rounded-xl border border-[rgba(139,151,184,.16)] py-3">
      <div className="font-[family-name:var(--font-display)] font-bold text-xl">{v}</div>
      <div className="text-[11px] text-[var(--color-faint)]">{l}</div>
    </div>
  );
}
