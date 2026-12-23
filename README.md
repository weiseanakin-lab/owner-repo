# Roblox Tauben Simulator

Roblox-/Rojo-Projekt für den Tauben-Simulator.

## Struktur

- `src/ServerScriptService/GameServer.server.lua`: serverseitige Spielsteuerung
- `src/ServerScriptService/Systems`: Spielerdaten und Weltgenerierung
- `src/ReplicatedStorage/Shared/Config.lua`: Welten, Futter, Seltenheiten und Varianten
- `src/StarterGui/GameGui.client.lua`: Oberfläche und clientseitige Interaktionen

## Start in Roblox Studio

1. Rojo installieren und `rojo serve` im Projektordner starten.
2. Das Rojo-Plugin in Roblox Studio verbinden.
3. Für DataStore-Tests in den Spieleinstellungen **Studio Access to API Services** aktivieren.
4. Die Platzdatei in Roblox Studio speichern und das Spiel starten.

## Enthaltene Grundlagen

- Private Spielerbereiche mit vier Gehegen
- Durchgehender Gang mit 20 farblich unterschiedlichen Welten
- Training, Training-Upgrades und Stärke
- Futter-Shop mit Preisen und Welt-Freischaltungen
- Timing-Wurf, Taubenspawn, Fressen und Einsammeln
- Seltenheiten, Gold-/Diamantvarianten und Inventar
- Automatische Auswahl der besten vier Tauben
- Münzeneinnahmen pro Sekunde
- DataStore-Speichern und Laden

Der vollständige Funktionstest, die Physics-Feinabstimmung und die Multiplayer-Prüfung müssen in Roblox Studio erfolgen.
