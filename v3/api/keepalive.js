// Täglicher Aufruf durch Vercel Cron (siehe vercel.json): hält das Supabase-Free-Projekt aktiv,
// damit es nicht nach 7 Tagen ohne Aktivität pausiert wird.
// Nutzt nur den öffentlichen anon-Schlüssel und die Funktion public.keepalive() (setzt nur einen Zeitstempel).
const URL = 'https://pyhmdbswbzidoxkczxng.supabase.co';
const KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InB5aG1kYnN3YnppZG94a2N6eG5nIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc0NTIzNTAsImV4cCI6MjExMzAyODM1MH0.eWBQmw8w-1NUABlffe_6ms-TLvu5MbxCQD8L5U2r9cQ';

export default async function handler(req, res) {
  try {
    const r = await fetch(`${URL}/rest/v1/rpc/keepalive`, {
      method: 'POST',
      headers: { apikey: KEY, Authorization: `Bearer ${KEY}`, 'Content-Type': 'application/json' },
      body: '{}',
    });
    const body = await r.text();
    res.status(r.ok ? 200 : 502).json({ ok: r.ok, status: r.status, last_ping: body });
  } catch (e) {
    res.status(500).json({ ok: false, error: String(e) });
  }
}
