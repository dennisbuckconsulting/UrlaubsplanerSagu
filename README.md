# Urlaubsplaner SAGUSTU

Online-Urlaubsplaner: Mitarbeitende beantragen Urlaub, der Chef genehmigt oder lehnt ab.
Eine einzelne HTML-Seite, Daten und Logins in Supabase.

## Funktionen

- **Mitarbeitende:** Urlaubskonto (Anspruch, Übertrag, Rest), Antrag mit halben Tagen, Vertretung und Bemerkung,
  Live-Berechnung der Arbeitstage ohne Wochenenden und Feiertage, Warnung bei Überschneidungen in der Abteilung,
  Anträge zurückziehen oder Stornierung beantragen.
- **Chef:** offene Anträge genehmigen oder mit Begründung ablehnen, Abwesenheiten (z. B. Krankheit) direkt eintragen,
  Mitarbeiter mit Login-E-Mail, Anspruch und Übertrag pflegen, alle Anträge filtern und als CSV kopieren.
- Teamkalender (Monat) und Jahresübersicht, Feiertage für alle 16 Bundesländer.
- Krankheit von Kollegen erscheint für Mitarbeitende nur als „Abwesend“.

## Dateien

| Datei | Zweck |
|---|---|
| `index.html` | die komplette App |
| `logo.png` | Firmenlogo |
| `supabase-config.js` | Projekt-URL und öffentlicher anon-Schlüssel (darf öffentlich sein; **nie** den service_role-Schlüssel eintragen) |
| `supabase/schema.sql` | Tabellen, Zugriffsregeln (RLS) und Beispieldaten |
| `serve.ps1` | kleiner lokaler Webserver zum Testen |

Ist `supabase-config.js` leer, läuft die App im Demo-Modus mit Beispieldaten im Browser.

## Lokal starten

```powershell
powershell -ExecutionPolicy Bypass -File .\serve.ps1
```

Dann http://localhost:8765 öffnen.

## Veröffentlichen

Die App ist eine statische Seite: `index.html`, `logo.png` und `supabase-config.js` auf einen beliebigen Webspace legen
(z. B. GitHub Pages, Netlify). Danach in Supabase unter **Authentication → URL Configuration** die Site URL und die
Redirect URLs auf die neue Adresse setzen, damit Bestätigungs- und Passwort-Links funktionieren.

## Logins

1. Chef trägt unter „Mitarbeiter“ die E-Mail-Adresse jedes Mitarbeiters ein.
2. Mitarbeiter wählen „Erstes Mal hier? Konto anlegen“ und bestätigen die E-Mail.
3. Chef-Rechte hat, wessen E-Mail in der Tabelle `public.bosses` steht (nur per SQL änderbar).
