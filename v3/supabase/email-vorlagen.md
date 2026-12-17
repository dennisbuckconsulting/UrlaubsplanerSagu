# Deutsche Login-Mails für Supabase (Version 3)

Eintragen unter: Supabase → Projekt **urlaubsplaner** → **Authentication → Emails → Templates**
(https://supabase.com/dashboard/project/pyhmdbswbzidoxkczxng/auth/templates)

Für jede Vorlage: Reiter anklicken → **Subject** ersetzen → im Feld **Message body** (Ansicht „Source“) alles löschen und den HTML-Block einfügen → **Save changes**.
`{{ .ConfirmationURL }}` und `{{ .Email }}` genau so stehen lassen – Supabase setzt dort den Link bzw. die Adresse ein.

---

## 1. Confirm sign up (Konto bestätigen)

**Subject:**
```
Bitte bestätige dein Konto für den Urlaubsplaner
```

**Message body:**
```html
<div style="font-family:Segoe UI,Arial,sans-serif;background:#eef1f7;padding:24px">
 <div style="max-width:560px;margin:0 auto;background:#fff;border-radius:12px;overflow:hidden;border:1px solid #dde2ee">
  <div style="background:#0b1f4b;color:#fff;padding:16px 24px;font-size:18px;font-weight:700">Urlaubsplaner Sagustu</div>
  <div style="padding:24px;color:#0b1f4b;font-size:16px;line-height:1.5">
   <p>Hallo,</p>
   <p>für die Adresse <b>{{ .Email }}</b> wurde ein Konto im Urlaubsplaner angelegt. Bitte bestätige es mit einem Klick:</p>
   <p style="margin:24px 0"><a href="{{ .ConfirmationURL }}" style="background:#e0115f;color:#fff;text-decoration:none;padding:12px 20px;border-radius:8px;font-weight:600">Konto bestätigen</a></p>
   <p>Danach kannst du dich mit deiner E-Mail-Adresse und deinem Passwort anmelden.</p>
   <p style="color:#5b6785;font-size:14px">Falls du kein Konto angelegt hast, kannst du diese E-Mail einfach ignorieren.</p>
  </div>
 </div>
 <p style="text-align:center;color:#5b6785;font-size:12px">Automatische Nachricht des Urlaubsplaners.</p>
</div>
```

---

## 2. Reset password (Passwort zurücksetzen)

**Subject:**
```
Neues Passwort für den Urlaubsplaner
```

**Message body:**
```html
<div style="font-family:Segoe UI,Arial,sans-serif;background:#eef1f7;padding:24px">
 <div style="max-width:560px;margin:0 auto;background:#fff;border-radius:12px;overflow:hidden;border:1px solid #dde2ee">
  <div style="background:#0b1f4b;color:#fff;padding:16px 24px;font-size:18px;font-weight:700">Urlaubsplaner Sagustu</div>
  <div style="padding:24px;color:#0b1f4b;font-size:16px;line-height:1.5">
   <p>Hallo,</p>
   <p>für dein Konto <b>{{ .Email }}</b> wurde ein neues Passwort angefordert. Klick auf den Knopf und lege dein neues Passwort fest:</p>
   <p style="margin:24px 0"><a href="{{ .ConfirmationURL }}" style="background:#e0115f;color:#fff;text-decoration:none;padding:12px 20px;border-radius:8px;font-weight:600">Neues Passwort festlegen</a></p>
   <p style="color:#5b6785;font-size:14px">Der Link ist nur kurze Zeit gültig und funktioniert nur einmal. Falls du kein neues Passwort angefordert hast, ignoriere diese E-Mail – dein bisheriges Passwort bleibt gültig.</p>
  </div>
 </div>
 <p style="text-align:center;color:#5b6785;font-size:12px">Automatische Nachricht des Urlaubsplaners.</p>
</div>
```

---

## 3. Change email address (E-Mail-Adresse ändern)

**Subject:**
```
Bitte bestätige deine neue E-Mail-Adresse
```

**Message body:**
```html
<div style="font-family:Segoe UI,Arial,sans-serif;background:#eef1f7;padding:24px">
 <div style="max-width:560px;margin:0 auto;background:#fff;border-radius:12px;overflow:hidden;border:1px solid #dde2ee">
  <div style="background:#0b1f4b;color:#fff;padding:16px 24px;font-size:18px;font-weight:700">Urlaubsplaner Sagustu</div>
  <div style="padding:24px;color:#0b1f4b;font-size:16px;line-height:1.5">
   <p>Hallo,</p>
   <p>bitte bestätige, dass dein Urlaubsplaner-Konto künftig die Adresse <b>{{ .NewEmail }}</b> verwenden soll:</p>
   <p style="margin:24px 0"><a href="{{ .ConfirmationURL }}" style="background:#e0115f;color:#fff;text-decoration:none;padding:12px 20px;border-radius:8px;font-weight:600">Neue Adresse bestätigen</a></p>
   <p style="color:#5b6785;font-size:14px">Falls du das nicht angefordert hast, ignoriere diese E-Mail.</p>
  </div>
 </div>
 <p style="text-align:center;color:#5b6785;font-size:12px">Automatische Nachricht des Urlaubsplaners.</p>
</div>
```

---

## 4. Magic link (Anmeldelink) – wird von der App derzeit nicht benutzt, der Vollständigkeit halber

**Subject:**
```
Dein Anmeldelink für den Urlaubsplaner
```

**Message body:**
```html
<div style="font-family:Segoe UI,Arial,sans-serif;background:#eef1f7;padding:24px">
 <div style="max-width:560px;margin:0 auto;background:#fff;border-radius:12px;overflow:hidden;border:1px solid #dde2ee">
  <div style="background:#0b1f4b;color:#fff;padding:16px 24px;font-size:18px;font-weight:700">Urlaubsplaner Sagustu</div>
  <div style="padding:24px;color:#0b1f4b;font-size:16px;line-height:1.5">
   <p>Hallo,</p>
   <p>mit diesem Link meldest du dich direkt im Urlaubsplaner an:</p>
   <p style="margin:24px 0"><a href="{{ .ConfirmationURL }}" style="background:#e0115f;color:#fff;text-decoration:none;padding:12px 20px;border-radius:8px;font-weight:600">Jetzt anmelden</a></p>
   <p style="color:#5b6785;font-size:14px">Falls du das nicht angefordert hast, ignoriere diese E-Mail.</p>
  </div>
 </div>
 <p style="text-align:center;color:#5b6785;font-size:12px">Automatische Nachricht des Urlaubsplaners.</p>
</div>
```
