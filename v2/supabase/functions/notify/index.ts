// Urlaubsplaner v2 – E-Mail-Benachrichtigungen
// Aufgerufen vom Datenbank-Trigger public.notify_request_change() (pg_net) bei neuen Anträgen und Statuswechseln.
// Versand über Resend (Secret RESEND_API_KEY) oder alternativ Brevo (Secret BREVO_API_KEY).
// Optionale Secrets: MAIL_FROM ("Urlaubsplaner <urlaub@deine-firma.de>"), APP_URL.
import { createClient } from "npm:@supabase/supabase-js@2";

const TYPES: Record<string, string> = {
  urlaub: "Urlaub", sonder: "Sonderurlaub", gleit: "Überstundenabbau",
  home: "Homeoffice", schule: "Berufsschule", krank: "Krankheit",
};
const APP_URL = Deno.env.get("APP_URL") ?? "https://dennisbuckconsulting.github.io/UrlaubsplanerSagu/v2/";
const MAIL_FROM = Deno.env.get("MAIL_FROM") ?? "Urlaubsplaner <onboarding@resend.dev>";

type Req = {
  id: string; emp: string; type: string; start_date: string; end_date: string;
  half_start: boolean; half_end: boolean; sub: string; note: string; status: string; reply: string;
};

const esc = (s: unknown) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]!));
const fmt = (d: string) => d.split("-").reverse().join(".");
const range = (r: Req) =>
  r.start_date === r.end_date
    ? fmt(r.start_date) + (r.half_start || r.half_end ? " (½ Tag)" : "")
    : `${fmt(r.start_date)} – ${fmt(r.end_date)}${r.half_start ? " (1. Tag halb)" : ""}${r.half_end ? " (letzter Tag halb)" : ""}`;

function mail(title: string, intro: string, rows: [string, string][], color: string) {
  const tr = rows.filter(([, v]) => v).map(([k, v]) =>
    `<tr><td style="padding:6px 12px 6px 0;color:#5b6785;white-space:nowrap;vertical-align:top">${esc(k)}</td><td style="padding:6px 0;color:#0b1f4b">${esc(v)}</td></tr>`).join("");
  const html = `<div style="font-family:Segoe UI,Arial,sans-serif;background:#eef1f7;padding:24px">
  <div style="max-width:560px;margin:0 auto;background:#fff;border-radius:12px;overflow:hidden;border:1px solid #dde2ee">
   <div style="background:#0b1f4b;color:#fff;padding:16px 24px;font-size:18px;font-weight:700">Urlaubsplaner</div>
   <div style="padding:24px"><div style="display:inline-block;background:${color};color:#fff;border-radius:99px;padding:3px 12px;font-size:13px;font-weight:600">${esc(title)}</div>
    <p style="color:#0b1f4b;font-size:16px;line-height:1.5">${esc(intro)}</p>
    <table style="border-collapse:collapse;font-size:15px">${tr}</table>
    <p style="margin-top:24px"><a href="${esc(APP_URL)}" style="background:#0b1f4b;color:#fff;text-decoration:none;padding:10px 18px;border-radius:8px;font-weight:600">Urlaubsplaner öffnen</a></p>
   </div></div><p style="text-align:center;color:#5b6785;font-size:12px">Automatische Nachricht des Urlaubsplaners.</p></div>`;
  const text = `${title}\n\n${intro}\n\n${rows.filter(([, v]) => v).map(([k, v]) => `${k}: ${v}`).join("\n")}\n\n${APP_URL}`;
  return { html, text };
}

async function send(to: string[], subject: string, body: { html: string; text: string }) {
  to = [...new Set(to.filter(Boolean))];
  if (!to.length) return "keine Empfänger";
  const resend = Deno.env.get("RESEND_API_KEY"), brevo = Deno.env.get("BREVO_API_KEY");
  // Brevo hat Vorrang, wenn beide Schlüssel eingetragen sind
  if (brevo) {
    const m = MAIL_FROM.match(/^(.*)<(.+)>$/);
    const sender = m ? { name: m[1].trim(), email: m[2].trim() } : { email: MAIL_FROM };
    const r = await fetch("https://api.brevo.com/v3/smtp/email", {
      method: "POST", headers: { "api-key": brevo, "Content-Type": "application/json" },
      body: JSON.stringify({ sender, to: to.map((email) => ({ email })), subject, htmlContent: body.html, textContent: body.text }),
    });
    return `brevo ${r.status} ${await r.text()}`;
  }
  if (resend) {
    const r = await fetch("https://api.resend.com/emails", {
      method: "POST", headers: { Authorization: `Bearer ${resend}`, "Content-Type": "application/json" },
      body: JSON.stringify({ from: MAIL_FROM, to, subject, html: body.html, text: body.text }),
    });
    return `resend ${r.status} ${await r.text()}`;
  }
  return "kein Mail-Dienst eingerichtet (RESEND_API_KEY oder BREVO_API_KEY fehlt)";
}

Deno.serve(async (req) => {
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: cfg } = await db.from("notify_config").select("secret").eq("id", 1).maybeSingle();
  if (!cfg?.secret || req.headers.get("x-webhook-secret") !== cfg.secret) return new Response("forbidden", { status: 403 });

  const { type, record: r, old_record: o } = await req.json() as { type: string; record: Req; old_record: Req | null };
  const from = o?.status ?? null, to = r.status;

  const { data: emps } = await db.from("employees").select("id,name,email").in("id", [r.emp, r.sub].filter(Boolean));
  const emp = emps?.find((e) => e.id === r.emp), sub = emps?.find((e) => e.id === r.sub);
  const { data: bosses } = await db.from("bosses").select("email");
  const bossMails = (bosses ?? []).map((b) => b.email);
  const name = emp?.name ?? "Unbekannt", art = TYPES[r.type] ?? r.type;
  const base: [string, string][] = [["Mitarbeiter", name], ["Art", art], ["Zeitraum", range(r)], ["Vertretung", sub?.name ?? ""]];

  let out = "kein Anlass";
  if (type === "INSERT" && to === "pending") {
    out = await send(bossMails, `Neuer Urlaubsantrag: ${name}, ${range(r)}`,
      mail("Neuer Antrag", `${name} hat einen Antrag gestellt und wartet auf deine Entscheidung.`, [...base, ["Bemerkung", r.note]], "#e0115f"));
  } else if (type === "INSERT" && to === "approved") {
    out = await send([emp?.email], `${art} eingetragen: ${range(r)}`,
      mail("Eingetragen", `Für dich wurde eine Abwesenheit eingetragen.`, [["Art", art], ["Zeitraum", range(r)], ["Bemerkung", r.note]], "#11804a"));
  } else if (type === "UPDATE" && from !== to) {
    const toEmp = (title: string, intro: string, color: string) =>
      send([emp?.email], `${title}: ${art} ${range(r)}`, mail(title, intro, [["Art", art], ["Zeitraum", range(r)], ["Antwort", r.reply]], color));
    const toBoss = (title: string, intro: string) =>
      send(bossMails, `${title}: ${name}, ${range(r)}`, mail(title, intro, [...base, ["Bemerkung", r.note]], "#e0115f"));
    if (from === "pending" && to === "approved") out = await toEmp("Antrag genehmigt", `Hallo ${name}, dein Antrag wurde genehmigt.`, "#11804a");
    else if (from === "pending" && to === "rejected") out = await toEmp("Antrag abgelehnt", `Hallo ${name}, dein Antrag wurde leider abgelehnt.`, "#b42318");
    else if (from === "approved" && to === "storno") out = await toBoss("Stornierung beantragt", `${name} möchte einen genehmigten Antrag stornieren.`);
    else if (from === "storno" && to === "cancelled") out = await toEmp("Stornierung bestätigt", `Hallo ${name}, deine Stornierung wurde bestätigt. Die Tage sind wieder auf deinem Konto.`, "#11804a");
    else if (from === "storno" && to === "approved") out = await toEmp("Stornierung abgelehnt", `Hallo ${name}, deine Stornierung wurde abgelehnt. Der Urlaub bleibt bestehen.`, "#b42318");
    else if (from === "approved" && to === "cancelled") out = await toEmp("Urlaub storniert", `Hallo ${name}, dein genehmigter Antrag wurde vom Chef storniert. Die Tage sind wieder auf deinem Konto.`, "#b42318");
    else if (from === "pending" && to === "withdrawn") out = await toBoss("Antrag zurückgezogen", `${name} hat einen offenen Antrag zurückgezogen.`);
  }
  console.log(`notify ${type} ${r.id} ${from ?? "-"}→${to}: ${out}`);
  return new Response(JSON.stringify({ ok: true, result: out }), { headers: { "Content-Type": "application/json" } });
});
