# SpeedPulse for macOS

**100% Free Native macOS Internet Speed Test App** — English & Español • Light & Dark Mode

**Aplicación nativa 100% gratuita para macOS para medir la velocidad de tu internet** — Español e Inglés • Tema Claro y Oscuro

[![Website](https://img.shields.io/badge/Official%20Website-SpeedPulse-0284c7?logo=safari&logoColor=white)](https://ormayjcapote.github.io/SpeedPulse/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![macOS 13+](https://img.shields.io/badge/macOS-13.0%2B-black?logo=apple)](https://www.apple.com/macos/)
[![Donate via PayPal](https://img.shields.io/badge/Donate-PayPal-00457C?logo=paypal&logoColor=white)](https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com&no_recurring=0&item_name=Support+SpeedPulse+-+Free+Mac+Internet+Speed+Test&currency_code=USD)

---

## Screenshots / Capturas de Pantalla

| Dark Mode (English) | Light Mode (Español) |
| :---: | :---: |
| ![SpeedPulse Dark Mode](docs/assets/screenshot-dark-en.png) | ![SpeedPulse Light Mode](docs/assets/screenshot-light-es.png) |

---

## Features / Características

- **Native Swift + SwiftUI Performance / Rendimiento Nativo:** Lightweight macOS app (no Electron, no ads, no tracking, no subscriptions).
- **Accurate Real-Time Speed Test / Medición Precisa en Tiempo Real:**
  - **Ping & Jitter (ms):** Multi-sample latency measurement over persistent connections.
  - **Download & Upload (`Mbps` / `MB/s`):** Parallel multi-stream transfers with live smoothing.
  - **Animated Speedometer & Live Graph:** Custom 250° radial gauge and real-time throughput sparkline.
- **Connection Details & Capabilities / Detalles y Capacidad de Conexión:**
  - Detects ISP, nearest server, public IP (with one-click privacy mask), and interface (`Wi-Fi` / `Ethernet`).
  - Evaluates readiness for **4K Streaming**, **HD Video Calls**, **Online Gaming**, and **Fast Downloads**.
- **History & CSV Export / Historial y Exportación CSV:** Saves past tests locally with one-click CSV export.
- **Bilingual (`EN` / `ES`) / Bilingüe:** Instant one-click switch between English and Spanish.
- **System, Light & Dark Themes / Tema Sistema, Claro y Oscuro:** Instant theme switcher matching native macOS appearance.

---

## Installation / Instalación

### Option 1: Download the `.dmg` Installer (Recommended)
1. Go to the **Releases** page on GitHub and download `SpeedPulse-1.0.0-macOS.dmg`.
2. Open the `.dmg` file and drag **SpeedPulse** into **Applications**.
3. If macOS Gatekeeper asks on first launch (since the app is unsigned/ad-hoc signed), right-click **SpeedPulse.app** → **Open** → **Open**.

### Option 2: Build from Source / Compilar desde el código fuente

Requires macOS 13+ with Apple Command Line Tools (`xcode-select --install`).

```bash
./Scripts/build_app.sh
open dist/SpeedPulse.app
```

To build the `.dmg` installer:

```bash
./Scripts/build_dmg.sh
open dist/SpeedPulse-1.0.0-macOS.dmg
```

---

## Support / Apoyo (PayPal)

SpeedPulse is **100% free and open source**. If you find it useful, you can support its development via PayPal:

- **PayPal:** `ormayjcapote@gmail.com`
- **[Donate with PayPal / Donar con PayPal](https://www.paypal.com/donate/?business=ormayjcapote%40gmail.com&no_recurring=0&item_name=Support+SpeedPulse+-+Free+Mac+Internet+Speed+Test&currency_code=USD)**

## License

MIT License — see [LICENSE](LICENSE).
