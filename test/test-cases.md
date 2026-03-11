# Panic Wipe System - Manual Test Checklist

Diese Checkliste dokumentiert die manuellen Testfälle für das Panic Wipe System.
Führe diese Tests in der angegebenen Reihenfolge durch.

---

## Testfall 1: Normaler Flow (Arm → Confirm → Wipe)

### Beschreibung
Testet den vollständigen normalen Workflow des Panic Wipe Systems.

### Voraussetzungen
- Daemon ist nicht gestartet
- Armed Flag existiert nicht
- Log-Datei ist leer oder不存在

### Durchführung

1. **Daemon starten**
   ```bash
   ~/panic-system/bin/wipe-daemon.sh &
   ```
   - Warte 2 Sekunden
   - Prüfe: `/tmp/wipe-daemon.pid` existiert

2. **System armen (USB-Einstecken simulieren)**
   ```bash
   ~/panic-system/bin/arm-wipe.sh
   ```
   - Prüfe: `/tmp/wipe-armed` Datei existiert
   - Prüfe: Log zeigt "System was not armed - arming now" oder "System was already ARMED"

3. **Wipe bestätigen (Keybinding simulieren)**
   ```bash
   ~/panic-system/bin/confirm-wipe.sh
   ```
   - Warte 2 Sekunden

4. **Ergebnis verifizieren**
   - Prüfe Log: "System ist ARMED - Wipe wird ausgeführt..."
   - Prüfe: Armed Flag wurde entfernt

### Erwartetes Ergebnis
- Wipe wird ausgeführt
- Armed Flag wird nach Wipe entfernt
- Log zeigt erfolgreichen Wipe

### Status
- [ ] Test bestanden
- [ ] Test fehlgeschlagen

---

## Testfall 2: Disarm durch USB-Entfernung

### Beschreibung
Testet das Disarm des Systems durch Simulieren der USB-Entfernung.

### Voraussetzungen
- Daemon läuft
- Armed Flag existiert

### Durchführung

1. **System armen**
   ```bash
   ~/panic-system/bin/arm-wipe.sh
   ```
   - Prüfe: `/tmp/wipe-armed` existiert

2. **USB-Entfernung simulieren (Disarm)**
   ```bash
   ~/panic-system/bin/disarm.sh
   ```
   - Prüfe: Ausgabe zeigt "System disarmed"
   - Prüfe: Armed Flag existiert nicht mehr

3. **Wipe versuchen (sollte nichts tun)**
   ```bash
   ~/panic-system/bin/confirm-wipe.sh
   ```
   - Warte 2 Sekunden
   - Prüfe Log: Kein Wipe ausgeführt (silent exit)

### Erwartetes Ergebnis
- System wird disarmed
- Confirm-Wipe hat keine Wirkung (silent exit)
- Log zeigt keine Wipe-Ausführung

### Status
- [ ] Test bestanden
- [ ] Test fehlgeschlagen

---

## Testfall 3: Disarm durch disarm.sh

### Beschreibung
Testet das manuelle Disarm-Skript.

### Voraussetzungen
- Daemon läuft
- System ist bewaffnet

### Durchführung

1. **System armen**
   ```bash
   ~/panic-system/bin/arm-wipe.sh
   ```

2. **Disarm ausführen**
   ```bash
   ~/panic-system/bin/disarm.sh
   ```

3. **Ergebnis verifizieren**
   - Prüfe: Armed Flag gelöscht
   - Prüfe: Log zeigt "System is now DISARMED"

4. **Wipe versuchen**
   ```bash
   ~/panic-system/bin/confirm-wipe.sh
   ```
   - Prüfe: Kein Wipe ausgeführt

### Erwartetes Ergebnis
- Disarm funktioniert korrekt
- Wipe-Bestätigung hat keinen Effekt wenn nicht armed

### Status
- [ ] Test bestanden
- [ ] Test fehlgeschlagen

---

## Testfall 4: Keybinding ohne ARM (sollte nichts tun)

### Beschreibung
Testet, dass der Keybinding keine Wirkung hat, wenn das System nicht armed ist.

### Voraussetzungen
- Daemon läuft
- System ist NICHT armed (keine Armed Flag)

### Durchführung

1. **Sicherstellen, dass System nicht armed ist**
   ```bash
   rm -f /tmp/wipe-armed
   ```

2. **Confirm-Wipe ausführen**
   ```bash
   ~/panic-system/bin/confirm-wipe.sh
   ```

3. **Ergebnis verifizieren**
   - Prüfe: Log-Datei zeigt KEINE neuen Einträge (silent exit)
   - Prüfe: Keine Fehlermeldungen

### Erwartetes Ergebnis
- Keine Ausgabe (silent exit)
- Kein Log-Eintrag
- Kein Wipe ausgeführt

### Status
- [ ] Test bestanden
- [ ] Test fehlgeschlagen

---

## Testfall 5: Auto-Wipe Timeout

### Beschreibung
Testet den Auto-Wipe Timeout-Mechanismus (wenn aktiviert).

### Voraussetzungen
- Daemon läuft nicht
- Armed Flag existiert nicht
- Auto-Wipe Timeout ist in arm-wipe.sh aktiviert (AUTO_WIPE_TIMEOUT > 0)

### Durchführung

1. **Auto-Wipe Timeout in arm-wipe.sh prüfen**
   - Öffne `~/panic-system/bin/arm-wipe.sh`
   - Prüfe: `AUTO_WIPE_TIMEOUT=30` (oder > 0)

2. **Daemon starten**
   ```bash
   ~/panic-system/bin/wipe-daemon.sh &
   ```

3. **System armen (mit Auto-Wipe aktiviert)**
   ```bash
   ~/panic-system/bin/arm-wipe.sh
   ```
   - Warte auf Auto-Wipe Timeout (default: 30 Sekunden)

4. **Ergebnis verifizieren**
   - Nach Timeout: Prüfe Log für Auto-Wipe
   - Prüfe: "Auto-wipe timeout reached" im Log

### Erwartetes Ergebnis
- Nach Timeout wird Wipe automatisch ausgeführt
- Log zeigt "Auto-wipe timeout reached"

### Hinweis
Dieser Test dauert je nach konfiguriertem Timeout. Für schnelleren Test: Timeout in arm-wipe.sh auf 5 Sekunden setzen.

### Status
- [ ] Test bestanden
- [ ] Test fehlgeschlagen

---

## Testfall 6: Daemon Neustart

### Beschreibung
Testet das Verhalten beim Neustart des Daemons.

### Voraussetzungen
- System ist nicht armed

### Durchführung

1. **Ersten Daemon starten**
   ```bash
   ~/panic-system/bin/wipe-daemon.sh &
   ```
   - Notiere PID

2. **Daemon stoppen**
   ```bash
   kill $(cat /tmp/wipe-daemon.pid)
   sleep 1
   ```

3. **Zweiten Daemon starten**
   ```bash
   ~/panic-system/bin/wipe-daemon.sh &
   ```
   - Prüfe: Neue PID ist unterschiedlich

4. **System armen**
   ```bash
   ~/panic-system/bin/arm-wipe.sh
   ```

5. **Wipe bestätigen**
   ```bash
   ~/panic-system/bin/confirm-wipe.sh
   ```

### Erwartetes Ergebnis
- Neuer Daemon übernimmt korrekt
- Wipe funktioniert mit neuem Daemon

### Status
- [ ] Test bestanden
- [ ] Test fehlgeschlagen

---

## Zusammenfassung

| Testfall | Status |
|----------|--------|
| 1. Normaler Flow | [ ] |
| 2. Disarm durch USB-Entfernung | [ ] |
| 3. Disarm durch disarm.sh | [ ] |
| 4. Keybinding ohne ARM | [ ] |
| 5. Auto-Wipe Timeout | [ ] |
| 6. Daemon Neustart | [ ] |

---

## Notizen

Füge hier zusätzliche Beobachtungen oder Probleme hinzu:

















