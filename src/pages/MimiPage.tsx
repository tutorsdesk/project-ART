import { useEffect, useRef, useState } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { Sparkles, Send, KeyRound, ImagePlus, X, Settings as Cog, Bot } from 'lucide-react';
import { useApp } from '../lib/store';
import { Link } from 'react-router-dom';

interface Msg {
  role: 'user' | 'model';
  text: string;
  img?: boolean;
}

const SYSTEM = `তুমি MiMi — Tutor's Desk Nova অ্যাপের বন্ধুত্বপূর্ণ সহকারী। তুমি বাংলাদেশের SSC পরীক্ষার্থী ও টিউটরদের সাহায্য করো: অধ্যায়, অধ্যয়ন পরিকল্পনা, প্রশ্নের সমাধান ব্যাখ্যা, ও MR/OMR ও পেপার বিল্ডার ব্যবহার। ছোট, স্পষ্ট, উৎসাহব্যঞ্জক উত্তর দাও; প্রয়োজনে ধাপে ধাপে ব্যাখ্যা করো। ইংরেজি শব্দ ফাঁকি দিতে পারো।`;

const DEMO_REPLIES: { match: RegExp; reply: string }[] = [
  {
    match: /omr|ওসিআর|শিট/i,
    reply:
      'OMR ল্যাবে যান → একটি MCQ+OMR পেপার বানান → শিট প্রিন্ট করুন → ছাত্রছাত্রী কালো পেন দিয়ে গোল পূরণ করবে → ফটো তুলে Upload করুন। নোভা চার কোণার মার্ক লক করে প্রতিটি বাবল পড়ে উত্তরকী সহ গ্রেড দেবে।',
  },
  {
    match: /পেপার|পেপার|builder|মডেল টেস্ট/i,
    reply:
      'Paper Studio-তে ৪টি বিল্ডার আছে: Chapter Model Test (এক অধ্যায়), Full Model Test (বোর্ড প্যাটার্ন অনুযায়ী ৩০ MCQ + ১৫ SAQ + ৮ CQ), MCQ+OMR (চ্যাপ্টার-কোটা, সর্বোচ্চ ১০০), আর Customised (মিক্স চ্যাপ্টার)। প্রতিটি পেপার PDF/প্রিন্টে যায়।',
  },
  {
    match: /practice|অনুশীলন|কুইজ/i,
    reply:
      'Practice Arena-তে বিষয় + অধ্যায় বেছে নিয়ে ৫–৫০টি MCQ একসাথে করা যায়। প্রতিটি উত্তরে সাথে সাথে ব্যাখ্যা পাবেন, শেষে নিখুঁত স্কোরকার্ড আর নিজের অগ্রগতি দেখা যাবে।',
  },
  {
    match: /pro|পেমেন্ট|কিনুন/i,
    reply: 'এই সংস্করণে সবকিছু লোকালি খোলা — কোনো সার্ভার লাগবে না। Settings থেকে Pro টগল আর API কী সেট করা যায়।',
  },
];

export function MimiPage() {
  const settings = useApp((s) => s.settings);
  const setSettings = useApp((s) => s.setSettings);
  const [msgs, setMsgs] = useState<Msg[]>([
    {
      role: 'model',
      text: 'হ্যালো! আমি MiMi 🌟 তোমার SSC প্রস্তুতির সঙ্গী। অধ্যায়, প্রশ্ন বা পেপার বানানোর যেকোনো প্রশ্ন করো — সাহায্য করব।',
    },
  ]);
  const [input, setInput] = useState('');
  const [busy, setBusy] = useState(false);
  const [imgData, setImgData] = useState<string | null>(null);
  const [imgMime, setImgMime] = useState('image/png');
  const endRef = useRef<HTMLDivElement>(null);
  const fileRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    endRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [msgs, busy]);

  const pickImage = (f: File) => {
    if (f.size > 4 * 1024 * 1024) return;
    setImgMime(f.type);
    const r = new FileReader();
    r.onload = () => setImgData(String(r.result).split(',')[1]);
    r.readAsDataURL(f);
  };

  const send = async () => {
    const text = input.trim();
    if ((!text && !imgData) || busy) return;
    const userMsg: Msg = { role: 'user', text: text || 'এই ছবিটি দেখো', img: !!imgData };
    const nextMsgs = [...msgs, userMsg];
    setMsgs(nextMsgs);
    setInput('');
    setBusy(true);

    try {
      if (!settings.geminiKey) {
        await new Promise((r) => setTimeout(r, 500));
        const hit = DEMO_REPLIES.find((d) => d.match.test(text));
        setMsgs((m) => [
          ...m,
          {
            role: 'model',
            text:
              (hit ? hit.reply : 'এটি ডেমো উত্তর। সম্পূর্ণ AI চালু করতে Settings → MiMi API Key-এ নিজের Gemini কী বসান — তাহলে আমি প্রশ্নের সমাধান, অধ্যয়ন পরিকল্পনা সবকিছু বাংলায় ব্যাখ্যা করব।') +
            '',
          },
        ]);
        setBusy(false);
        return;
      }

      const parts: unknown[] = [];
      if (imgData) parts.push({ inline_data: { mime_type: imgMime, data: imgData } });
      if (text) parts.push({ text });
      setImgData(null);

      const res = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${settings.geminiModel}:generateContent?key=${encodeURIComponent(settings.geminiKey)}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            systemInstruction: { parts: [{ text: SYSTEM }] },
            contents: [
              ...nextMsgs.map((m) => ({
                role: m.role === 'user' ? 'user' : 'model',
                parts: [{ text: m.text }],
              })),
              { role: 'user', parts },
            ],
          }),
        },
      );
      if (!res.ok) {
        const err = await res.text();
        throw new Error(err.slice(0, 200));
      }
      const data = await res.json();
      const out: string = data?.candidates?.[0]?.content?.parts?.map((p: { text?: string }) => p.text ?? '').join('') || '…';
      setMsgs((m) => [...m, { role: 'model', text: out }]);
    } catch (e) {
      setMsgs((m) => [
        ...m,
        { role: 'model', text: `দুঃখিত, সংযোগে সমস্যা হলো (${e instanceof Error ? e.message.slice(0, 120) : 'error'})। কীটি Settings-এ সঠিক আছে কিনা দেখে আবার চেষ্টা করো।` },
      ]);
    } finally {
      setBusy(false);
    }
  };

  const demo = !settings.geminiKey;

  return (
    <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-10 py-8 flex flex-col min-h-[calc(100vh-8rem)]">
      <header className="flex items-start justify-between gap-4 mb-5">
        <div className="flex items-center gap-3.5">
          <div className="w-12 h-12 rounded-2xl grid place-items-center glow-accent" style={{ background: 'linear-gradient(140deg,var(--accent),var(--accent-2))' }}>
            <Sparkles size={24} className="text-[#06101a]" />
          </div>
          <div>
            <h1 className="font-[family-name:var(--font-display)] text-xl font-bold tracking-tight">
              MiMi <span className="text-grad">AI Assistant</span>
            </h1>
            <div className="text-[12px] text-[var(--color-faint)] flex items-center gap-1.5">
              <span className={`w-1.5 h-1.5 rounded-full ${demo ? 'bg-[var(--color-amber)]' : 'bg-[var(--color-lime)]'}`} />
              {demo ? 'Demo mode — add API key for full AI' : settings.geminiModel}
            </div>
          </div>
        </div>
        <Link to="/settings" className="btn btn-ghost !py-2 text-[12.5px]">
          <Cog size={14} /> Key
        </Link>
      </header>

      {demo && (
        <div className="rounded-xl border border-[rgba(255,201,60,.3)] bg-[rgba(255,201,60,.06)] px-4 py-3 text-[13px] text-[var(--color-amber)] flex gap-2.5 mb-4">
          <KeyRound size={15} className="shrink-0 mt-0.5" />
          <span>
            Demo mode — answers are canned. Add a free Gemini API key in{' '}
            <Link to="/settings" className="underline font-semibold">
              Settings → MiMi
            </Link>{' '}
            to unlock real AI tutoring (photos included).
          </span>
        </div>
      )}

      {/* Messages */}
      <div className="flex-1 space-y-4 pb-2">
        <AnimatePresence initial={false}>
          {msgs.map((m, i) => (
            <motion.div
              key={i}
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              className={`flex gap-3 ${m.role === 'user' ? 'flex-row-reverse' : ''}`}
            >
              <span
                className={`shrink-0 w-8 h-8 rounded-xl grid place-items-center text-[11px] font-bold ${
                  m.role === 'model' ? 'text-[#06101a]' : 'bg-[rgba(139,151,184,.14)] text-[var(--color-mute)]'
                }`}
                style={m.role === 'model' ? { background: 'linear-gradient(140deg,var(--accent),var(--accent-2))' } : undefined}
              >
                {m.role === 'model' ? <Sparkles size={14} /> : 'You'}
              </span>
              <div
                className={`max-w-[82%] rounded-2xl px-4 py-3 text-[14.5px] leading-relaxed whitespace-pre-wrap ${
                  m.role === 'model'
                    ? 'glass rounded-tl-md bn'
                    : 'rounded-tr-md text-[#06101a] font-medium'
                }`}
                style={m.role === 'user' ? { background: 'linear-gradient(120deg,var(--accent),var(--accent-2))' } : undefined}
              >
                {m.text}
              </div>
            </motion.div>
          ))}
        </AnimatePresence>

        {busy && (
          <div className="flex gap-3 items-center">
            <span className="w-8 h-8 rounded-xl grid place-items-center text-[#06101a]" style={{ background: 'linear-gradient(140deg,var(--accent),var(--accent-2))' }}>
              <Bot size={14} />
            </span>
            <div className="glass rounded-2xl rounded-tl-md px-4 py-3.5 flex gap-1.5">
              {[0, 1, 2].map((i) => (
                <span key={i} className="w-2 h-2 rounded-full bg-[var(--accent)] animate-bounce" style={{ animationDelay: `${i * 0.15}s` }} />
              ))}
            </div>
          </div>
        )}
        <div ref={endRef} />
      </div>

      {/* Composer */}
      <div className="glass rounded-2xl p-2.5 mt-2">
        {imgData && (
          <div className="flex items-center gap-2 px-2 pb-2">
            <img src={`data:${imgMime};base64,${imgData}`} alt="attach" className="w-10 h-10 rounded-lg object-cover border border-[rgba(139,151,184,.25)]" />
            <span className="text-[12px] text-[var(--color-faint)] flex-1">ছবি যুক্ত</span>
            <button onClick={() => setImgData(null)} className="p-1 text-[var(--color-faint)] hover:text-[var(--color-rose)]">
              <X size={15} />
            </button>
          </div>
        )}
        <div className="flex items-end gap-2">
          <input ref={fileRef} type="file" accept="image/*" className="hidden" onChange={(e) => e.target.files?.[0] && pickImage(e.target.files[0])} />
          <button className="btn btn-ghost !px-2.5 !py-2.5" onClick={() => fileRef.current?.click()} aria-label="Attach image">
            <ImagePlus size={17} />
          </button>
          <textarea
            className="flex-1 bg-transparent resize-none outline-none text-[14.5px] py-2.5 px-1 max-h-32 placeholder:text-[var(--color-faint)] bn"
            rows={1}
            placeholder="প্রশ্ন লিখো… যেমন: ভেক্টরের সমতল প্রশ্নগুলো ব্যাখ্যা করো"
            value={input}
            onChange={(e) => setInput(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter' && !e.shiftKey) {
                e.preventDefault();
                send();
              }
            }}
          />
          <button
            className="btn btn-primary !px-3.5 !py-2.5 disabled:opacity-40"
            onClick={send}
            disabled={busy || (!input.trim() && !imgData)}
            aria-label="Send"
          >
            <Send size={16} />
          </button>
        </div>
      </div>
      <div className="text-[10.5px] text-[var(--color-faint)] text-center mt-2">
        MiMi ভুল বলতে পারে — গুরুত্বপূর্ণ উত্তর বই/শিক্ষক দিয়ে যাচাই করো।
      </div>
    </div>
  );
}
