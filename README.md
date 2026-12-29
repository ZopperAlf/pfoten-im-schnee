# Pfoten im Schnee

Ein 2D-Schlittenhund-Management- & Rennspiel im **Portrait-Modus (540 × 960)** für Godot 4.8 (Webapp-ready, `GL Compatibility`).

## Features
- **Hundehof & Pflege im Fokus:** Jeder Hund hat **Energie**, **Futter**, **Laune** & **Bindungsherzen (1–5)** plus gezieltes Training für **Tempo**, **Ausdauer**, **Kurven-Halt** und **Kälte-Schutz**.
- **Team-Rotation & Leithund:** Ruhende Hunde erholen sich automatisch nach jedem Rennen; der **Leithund** gibt dem Gespann einen besonderen Bonus.
- **Team-Skills:** Schalte **Eis-Halt**, **Kälte-Schutz**, **Sturmfest** und **Nacht-Blick** frei, um schwerere Strecken und Abkürzungen sicher zu meistern.
- **Taktische Rennen auf einer kurvigen Strecke:**
  - **Bremsen / Gleiten / Anfeuern** mit Kurven-Warnung & *Perfekte Kurve!*-Bonus
  - **Rhythmus-Minispiel-Abschnitte** (*Takt-Sprint!* & *Zielspurt!*)
  - **Weggabelungen** (sicherer Weg vs. schnelle Risiko-Abkürzung)
  - **Rast-Checkpunkte** (Ausdauer & Wärme auffüllen vs. Team anheizen)
  - **Aktive Hunde-Fähigkeiten** (u. a. Dackel **Brezel** mit *Kurven-Flitzer* & **Koda** mit *Schneepflug*!)
- **4 Etappen (alle offen mit Skill-Warnung):** Tannenwald-Pfad → Glitzernder Eissee → Polarlicht-Pass → Gipfel-Nachtrennen
- **Styling:** Schlittenfarbe, Halstücher & Musherin-Parka mit Live-Vorschau

## Steuerung
- **Mobil / Touch:** Unten auf **Bremsen / Gleiten / Anfeuern**, beim Takt-Sprint tippen, und Hunde-Fähigkeiten antippen
- **Desktop / Tastatur:** `A`/`←` (Bremsen), `D`/`→` (Anfeuern), `Leertaste` (Takt-Sprint / Tempo umschalten), `1`–`4` (Hunde-Fähigkeiten)

## Web-Export in Godot 4.8
1. Projekt in Godot 4.8 öffnen (`project.godot`).
2. `Projekt → Exportieren… → Hinzufügen… → Web`.
3. *Thread Support* deaktiviert lassen, damit die Webapp ohne spezielle Server-Header läuft.
4. Exportieren als `index.html`.
