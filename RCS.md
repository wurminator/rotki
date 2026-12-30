# rotki_CryptoSteuer (RCS) — Fork-Hinweise

> **Geltungsbereich:** [`AGENTS.md`](AGENTS.md) beschreibt das Upstream-Rotki und gilt hier
> unverändert. Diese Datei beschreibt nur, was im Fork `wurminator/rotki` hinzukommt: der
> Projekt-Kontext des deutschen Steuer-Layers, die Windows-Entwicklungsumgebung und die
> Abweichungen vom Upstream.

## Was ist RCS?

Ein persönliches Krypto-Steuer-Tool für die deutsche Steuererklärung, basierend auf diesem
Rotki-Fork. Rotki bringt den Großteil mit (FiFo-Engine, Multi-Chain, DeFi-Decoder,
CEX-Integrationen, EUR-Preis-Oracles). Der Projekt-Fokus liegt auf dem **deutschen Steuer-Layer
on-top von Rotki** gemäß **BMF-Schreiben v. 06.03.2025** (GZ IV C 1 - S 2256/00042/064/043,
DStR 2025, 1289).

## Referenzen

- **Projekt-Briefing (vollständig):** Datei `rotki_CryptoSteuer — Projekt-Briefing.md` im Obsidian-Vault
  unter `01 - Projects/KryptoSteuer/` (liegt nicht im Repo)
- **Plane-Board:** Projekt `rotki_CryptoSteuer` (Identifier `RCS`), ID `225e88d2-dc6b-4a59-93ea-214b237e81e2`.
- **Repos:** Fork = `wurminator/rotki` (Remote `origin`), Upstream = `rotki/rotki` (Remote `upstream`).
  `develop` im Fork ist der Upstream-Stand ohne eigene Commits; fork-spezifische Änderungen leben auf
  Feature-Branches.

## Abweichungen vom Upstream

Diese Änderungen trägt der Fork zusätzlich zum Upstream. Sie sind absichtlich klein gehalten, damit
sie sich nach einem Upstream-Sync neu aufsetzen lassen. **Sie werden nie an `rotki/rotki`
zurückgespielt** und gehören nicht in einen Upstream-PR.

| Änderung | Stelle | Grund |
|---|---|---|
| Limit für History-Events der Gratis-Version: 5000 statt 1000 | `FREE_HISTORY_EVENTS_LIMIT` in `rotkehlchen/constants/limits.py` | Im Fork gewünschter höherer Wert für die Gratis-Version |
| Usage-Analytics standardmäßig aus | `DEFAULT_SUBMIT_USAGE_ANALYTICS` in `rotkehlchen/db/settings.py` | Bei der Account-Erstellung sollen keine Daten an rotki.com gehen; Opt-in bleibt möglich |
| Start-Skript für den Web-Dev-Modus | `start-dev.bat` | Windows-Toolchain (Perl, cargo, fnm) an einem Ort |
| Diese Datei, der Verweis am Ende von `AGENTS.md` und ihre Ausnahme in `_typos.toml` | `RCS.md` | Doku auf Deutsch, nachdem Upstream `CLAUDE.md` entfernt hat; der Typos-Checker ist auf Englisch gestellt |

Die Werte der ersten beiden Zeilen festschreiben: `rotkehlchen/tests/api/test_history_base_entry.py`,
`test_ethereum_transactions.py::test_ignored_assets`, `rotkehlchen/tests/api/test_users.py` und
`rotkehlchen/tests/db/test_db.py`.

Upstream-Sync: `git fetch upstream` und `git merge --ff-only upstream/develop` auf `develop`, danach
Umgebung nachziehen (`uv sync --python 3.14t --locked`, `pnpm install --frozen-lockfile` in
`frontend/`, bei Installer-Builds zusätzlich `uv sync --group packaging`) und die Feature-Branches
neu aufsetzen.

## Architektur-Regeln für neue DE-Module

1. **Isolation statt Monkey-Patching:** Jegliche DE-Logik wird isoliert unter
   `rotkehlchen/accounting/de_*/` hinzugefügt. Upstream-Rotki-Code wird nicht direkt modifiziert,
   außer bei zwingenden Core-Changes (siehe unten).
2. **Namenskonvention:** Prefix `de_` für DE-spezifische Module — z. B. `de_bmf/` (BMF-Klassifizierung),
   `de_anlage_so/` (Anlage SO Report).
3. **Tests:** DE-Tests als eigene Suite unter `rotkehlchen/tests/unit/accounting/test_de_*.py`.
   Test-Data: Bekannte Transaction-Sets mit erwartetem Anlage-SO-Output.
4. **BMF-Konstanten:** Zentral in einer `constants_de.py` sammeln (Freigrenzen, Haltefristen, etc.).
5. **Imports:** Absolut, z. B. `from rotkehlchen.accounting.de_bmf.classification import BmfCategory`.

## Wichtige Domain-Konzepte

| Konzept | Quelle | Anmerkung |
|---|---|---|
| FiFo walletspezifisch | ADR-0003, BMF Rz. 61–63 | Prüfen, was das Upstream-Setting `wallet_based_cost_tracking` bereits abdeckt |
| 1-Jahres-Haltefrist | §23 Abs. 1 Nr. 2 EStG | Kalenderjahr-bezogen, nicht 365 Tage |
| Freigrenze 600€ / 1.000€ | §23 Abs. 3 EStG | Gesamtgewinn, keine Teilfreigrenze |
| Verlusttöpfe | §23 Abs. 3 EStG | Pro Wallet/Asset, Verlustvortrag |
| Teilrechnung | BMF Rz. 106 | Nur Krypto-Einkünfte, externe §23/§22 manuell addieren |
| Staking-Zugangsfiktion | BMF Rz. 67 | Claiming-Fiktion am Jahresende |

## BMF-Kategorien (Mapping Rotki-Event → BMF)

| BMF-Kategorie | Rotki-Event (Type + SubType) |
|---|---|
| Verkauf/Veräußerung | `TRADE` + Fiat-Gegenpart |
| Tausch | `TRADE` + Crypto-Gegenpart |
| Sonstiges Entgelt | `SPEND` + `PAYMENT` |
| Unentgeltlich | `RECEIVE` + `DONATE` |
| Staking | `RECEIVE` + `REWARD` (Staking) |
| Lending | `RECEIVE` + `INTEREST` |
| Airdrop | `RECEIVE` + `AIRDROP` |
| Gas Fee | `SPEND` + `FEE` |
| Migration | `TRANSFER` |
| Wrap/Unwrap | `RECEIVE` + `RECEIVE_WRAPPED` |

## Roadmap und Core-Changes (Stand 09.08.2026, Neubewertung offen)

Die Roadmap wurde im August 2026 gegen den damaligen Upstream-Stand geschrieben. Upstream hat
seitdem den Accounting-Kern umgebaut (unter anderem gibt es `CostBasisCalculator` nicht mehr; es
gibt die Settings `wallet_based_cost_tracking` und `holding_period_*`). Welche der folgenden Themen
noch nötig sind, ist gegen den Upstream-Stand vom 28.12.2026 neu zu bewerten, bevor eines davon
umgesetzt wird.

Als zulässige Core-Changes festgehalten (jeweils durch ein Ticket begründet):

- **RCS-35 (Pro-Wallet FiFo):** walletspezifische FiFo-Trennung gemäß BMF Rz. 61–63.
- **RCS-28 (Holding-Period):** Kalenderjahr-Logik statt 365-Tage-Logik.
- **RCS-31 (Gas-Fee):** Gas-Fees als Cost-Basis-Komponente (ADR-0010), nicht als sofort absetzbarer
  Aufwand.

Phasen (Stand 09.08.2026):

1. ✅ **Phase 0:** Workspace-Setup (RCS-21 abgeschlossen)
2. ⏳ **Phase 1 — DE-Foundations:** RCS-35, RCS-5 (BMF-Klassifizierung), RCS-28, RCS-31
3. ⏳ **Phase 2 — Report-Generierung:** RCS-10 (Anlage SO), RCS-33 (Teilrechnung-Banner), RCS-27 (Audit-Trail)
4. ⏳ **Phase 3 — Advanced:** RCS-29 (Tax Optimizer), RCS-26 (ERWEB XML), RCS-30 (Airdrop-Edge-Cases)
5. ⏳ **Phase 4 — Deployment:** RCS-17 (Docker/Railway)

Geplante Modul-Struktur unter `rotkehlchen/accounting/`:

```
de_bmf/                      ← RCS-5: BMF-Klassifizierung
├── types.py                    # BmfCategory Enum, Freigrenzen
├── classification.py           # HistoryEventType+SubType → BmfCategory
└── constants_de.py             # BMF-Konstanten zentral
de_anlage_so/                ← RCS-10: Anlage SO Report-Generator
├── generator.py                # Zeile 73–78 Logik
├── pdf_template.py             # PDF-Ausgabe
└── csv_export.py               # CSV-Ausgabe
export/
├── erweb_xml.py             ← RCS-26: ERWEB XML-Export
└── audit_trail.py           ← RCS-27: Finanzamt-Begleitbrief
holding_period_de.py         ← RCS-28: Kalenderjahr-Holding-Period
tax_optimizer.py             ← RCS-29: Tax Harvesting Vorschläge
```

## Entwicklung unter Windows

### Toolchain (Stand 30.12.2026, `develop` ad358a6546)

Die Versionen sind im Repo gepinnt und haben Vorrang: `.python-version`, `rust-toolchain.toml`,
`frontend/.nvmrc`, `frontend/package.json`.

- **MSVC 2022 Build Tools** für native Python-Pakete und den Installer-Build.
- **Python 3.14 free-threaded:** `uv sync --python 3.14t --locked` aus dem Repo-Root.
- **Rust** kommt über `rust-toolchain.toml`. Strawberry Perl muss vor anderen Perls im PATH stehen,
  wenn `openssl` neu gebaut wird.
- **Node 24.x via fnm** (`fnm use 24` vor pnpm-Kommandos) — Node 26 ist inkompatibel.
- **pnpm 12.x** wechselt über das `packageManager`-Feld in `frontend/package.json` selbst auf die
  gepinnte Version.
- **Frontend-Kommandos aus `frontend/`** ausführen, nicht aus `frontend/app/`.
- Bekannter Effekt: pnpm 12 trägt unter Windows bei jedem Aufruf Zeilen (`@pnpm/exe`) in
  `frontend/pnpm-lock.yaml` ein. Nie committen (`git checkout -- frontend/pnpm-lock.yaml`).

### Web-Dev-Modus (schnelles Iterieren ohne Build/Installer)

Für die Entwicklung der DE-Logik (RCS-Tickets) muss nicht jedes Mal ein Windows-Installer gebaut
werden.

**Starten:** Doppelklick auf `start-dev.bat` im Repo-Root. Das Skript setzt die Umgebung
(Strawberry Perl, cargo, Node 24 via fnm), wechselt nach `frontend/` und startet `pnpm run dev:web`.
Es erwartet cargo unter `%USERPROFILE%\.cargo` und fnm in der Winget-Installation unter
`%LOCALAPPDATA%`.

**Was dann läuft:**

- **Vite Dev Server** unter `http://localhost:8080` (im Browser öffnen) — Frontend mit Hot-Reload
- **Backend (rotkehlchen)** auf `http://127.0.0.1:4242` via `uv run` — nimmt den aktuellen Code aus `rotkehlchen/`
- **Starling Proxy** auf Port 4141 (Rust)
- **Colibri** auf Port 4343 (Rust, Preis-Queries)
- Dev-Proxy 4243 und MCP 4445 nur, wenn der Launcher sie einschaltet

**Datenverzeichnis:** Ein nicht packagedes Backend nutzt
`%LOCALAPPDATA%\rotki\develop_data`, die installierte App `%LOCALAPPDATA%\rotki\data`. Die
Entwicklungsdaten sind damit von den Daten der installierten App getrennt.

**Code-Änderungen testen:**

- **Frontend-Änderungen:** Werden via Vite-HMR sofort im Browser sichtbar.
- **Backend-Änderungen:** Mit `Strg+C` stoppen und das Skript neu ausführen.
- **Tests:** Unabhängig vom Dev-Server via `uv run pytest rotkehlchen/tests/unit/...` (der Backend
  muss dafür nicht laufen).

**Erster Start:** Der Launcher übersetzt die Rust-Services (Colibri, Starling), falls sie noch nicht
gebaut sind — das dauert rund 20 Minuten. Danach sind sie gecacht.

**Für Coding-Agents gilt stattdessen `AGENTS.md`:** Laufzeit-Checks über
`pnpm run live-check start --mode web` (isolierte Instanz mit eigenem Ports-Block und
Datenverzeichnis), nicht über `start-dev.bat`. Dabei öffnet Starling unter Windows ein eigenes
Konsolenfenster; es muss offen bleiben, weil es beim Schließen das Backend herunterfährt.

### Installer bauen

Voller Build über `uv run python package.py --build full` aus dem Repo-Root. Voraussetzungen:
`uv sync --group packaging`, aktiviertes MSVC-Environment (`vcvars64.bat`) und Strawberry Perl an
erster Stelle im PATH. Die Artefakte landen in `dist/` (unsignierter NSIS-Installer).
