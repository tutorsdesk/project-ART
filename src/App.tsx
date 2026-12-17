import { Routes, Route, Navigate, useLocation } from 'react-router-dom';
import { AppShell } from './layout/AppShell';
import { Dashboard } from './pages/Dashboard';
import { BankPage } from './pages/BankPage';
import { PracticePage } from './pages/PracticePage';
import { StudioPage } from './pages/StudioPage';
import { PapersPage } from './pages/PapersPage';
import { PaperViewPage } from './pages/PaperViewPage';
import { PrintPage } from './pages/PrintPage';
import { OmrPage } from './pages/OmrPage';
import { MimiPage } from './pages/MimiPage';
import { SettingsPage } from './pages/SettingsPage';

export default function App() {
  const loc = useLocation();
  // Print view renders bare (no shell) so only the sheet hits the paper.
  const bare = loc.pathname.endsWith('/print');

  if (bare) {
    return (
      <Routes>
        <Route path="/papers/:id/print" element={<PrintPage />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    );
  }

  return (
    <AppShell>
      <div className="aurora" aria-hidden />
      <div className="grid-veil" aria-hidden />
      <Routes location={loc}>
        <Route path="/" element={<Dashboard />} />
        <Route path="/bank" element={<BankPage />} />
        <Route path="/practice" element={<PracticePage />} />
        <Route path="/studio" element={<StudioPage />} />
        <Route path="/papers" element={<PapersPage />} />
        <Route path="/papers/:id" element={<PaperViewPage />} />
        <Route path="/omr" element={<OmrPage />} />
        <Route path="/mimi" element={<MimiPage />} />
        <Route path="/settings" element={<SettingsPage />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </AppShell>
  );
}
