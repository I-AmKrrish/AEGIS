# AEGIS Mobile App — UI/UX Design Specification

> **Design Direction:** Warm Minimalist CleanTech Hardware  
> **Target Form Factor:** Mobile-First (`390×844` baseline, responsive up to tablet)  
> **Backend Integration:** AEGIS Supervisory Controller (`app.py`) & MATLAB/Simulink Co-Simulation

---

## 1. Design Philosophy

The AEGIS mobile interface translates complex microgrid power engineering—**Solar PV generation, BESS State of Charge (SOC), Hydrogen ($H_2$) electrolysis/fuel-cell dispatch, ATS grid-tie protection, and 72h–10d predictive load curtailment**—into a calm, tactile, architectural light-mode experience.

Instead of cluttered dark SCADA tables, the UI uses:
- **Warm neutral surfaces** so active energy states stand out effortlessly.
- **Tactile hardware metaphors** (segmented battery cells, curved power-flow arcs, hatched prediction zones).
- **Zero-ambiguity status signaling** for Human-in-the-Loop (HITL) proposals, command acknowledgments, and fault watchdogs.

---

## 2. Design Tokens

### 2.1 Color Palette

| Token | Hex | Usage |
| :--- | :--- | :--- |
| `--bg-canvas` | `#F3F2ED` | Primary warm alabaster app background |
| `--bg-surface` | `#FFFFFF` | Elevated cards, list containers, floating action buttons |
| `--bg-subtle` | `#E8E6DF` | Inactive pill tracks, hatched forecast stripes, dividers |
| `--text-primary` | `#111315` | Hero metrics, headings, primary values |
| `--text-secondary` | `#7A7870` | Labels, timestamps, units, axis ticks |
| `--text-muted` | `#A5A39B` | Inactive icons, placeholder states |
| `--accent-primary` | `#FF571A` | Active solar/energy flow, charged battery blocks, active mode pill, spline curve |
| `--accent-soft` | `rgba(255, 87, 26, 0.14)` | Area chart gradient fill, active icon halo |
| `--h2-accent` | `#0891B2` | Optional secondary accent for $H_2$ electrolysis / fuel-cell indicators |
| `--status-ok` | `#16A34A` | Simulink live heartbeat, command `applied` badge |
| `--status-warn` | `#EA580C` | Low-sun forecast alert, `pending` command TTL |
| `--status-critical` | `#E5484D` | SOC/H₂ `< 10%` ATS trip, stale telemetry watchdog |

### 2.2 Typography

- **Primary Font Stack:** `'Plus Jakarta Sans', 'SF Pro Display', 'Inter', -apple-system, sans-serif`
- **Numeric Discipline:** All live measurements (`W`, `kWh`, `%`, `W/m²`) MUST use `font-variant-numeric: tabular-nums` to prevent horizontal jitter during 1-second telemetry polling.

| Style Role | Size / Weight | Line Height | Example |
| :--- | :--- | :--- | :--- |
| **Hero Metric** | `36px` / Medium (`500`) | `1.05` | `4.98 kWh`, `20.1 kWh` |
| **Card Headline** | `20px` / SemiBold (`600`) | `1.2` | `Stored Energy`, `50%` |
| **Screen Title** | `17px` / SemiBold (`600`) | `1.25` | `Daily Impact` |
| **List Value** | `15px` / SemiBold (`600`) | `1.3` | `185 W`, `90%` |
| **Micro Label** | `12px` / Medium (`500`) | `1.35` | `Irradiance`, `Load Limit` |
| **Axis / Timestamp** | `10px` / Regular (`400`) | `1.2` | `6 AM`, `08:42 UTC` |

### 2.3 Radii, Borders & Elevation

- **Primary Cards:** `border-radius: 26px`, `border: 1px solid rgba(17, 19, 21, 0.04)`, `box-shadow: 0 8px 24px rgba(17, 19, 21, 0.04)`
- **Circular Icon Buttons:** `40px × 40px`, `border-radius: 9999px`, `#FFFFFF` fill, `box-shadow: 0 4px 12px rgba(17, 19, 21, 0.06)`
- **Segmented Pills & Tabs:** `border-radius: 9999px` (capsule) or `8px` (vertical battery cells)
- **Outer Screen Padding:** `20px` horizontal, `16px` vertical gap between cards

---

## 3. Core Screen Blueprints

### Screen 1: Microgrid Home (Overview)
**Purpose:** Immediate plant health, solar generation, environmental telemetry, and pending HITL proposals.

1. **Top Navigation Bar:**
   - **Left:** Operator avatar + live connection pill (`Simulink Live` green dot or `Offline` gray/red dot).
   - **Right:** Circular `Menu` button and circular `Alert Bell` button (displays an `#FF571A` / `#E5484D` badge dot when alerts or proposals exist).
2. **Hero Header:**
   - Label: `Today's Solar Energy`
   - Value: `1.42 kWh` (or live `185 W` instantaneous generation)
3. **Split Hero Visual:**
   - **Left (58% width):** Clean isometric/3D solar-hydrogen microgrid illustration with a floating white pointer pill (`PV Array • 185 W`).
   - **Right (42% width):** 3 stacked compact metric rows, each with a circular white icon badge + value:
     - **Irradiance:** `820 W/m²` (`High` / `Low` / `Night`)
     - **H₂ Reserve:** `50%` (`1.2 kWh`)
     - **Load Limit:** `100 W` (`Balanced` / `Eco` / `Boost`)
4. **Bottom Activity Card:**
   - Header row: `Energy` (`70.9 kWh Generated`) + `% Self-Powered` (`92%`).
   - **Vertical Pill-Bar Chart:** 14–24 vertical rounded tracks (`#ECEAE3`) filled proportionally from the bottom/center with `#FF571A` active capsules representing hourly solar surplus vs. consumption.
5. **Contextual HITL Proposal Sheet (Overlay/Banner):**
   - Slides up cleanly above the bottom card when `pending_decision` is active.
   - Displays plain-language rationale (*"3 consecutive low-sun days forecast; H₂ at 48%. Switch to Boost Mode (44 W)?"*) with **Approve** (`#FF571A` pill) and **Decline** (`#E8E6DF` pill) actions.

---

### Screen 2: Stored Energy (BESS & Hydrogen)
**Purpose:** Deep-dive into battery SOC, hydrogen tank storage, protection thresholds, and predictive forecast trajectory.

1. **Top Navigation Bar:**
   - Circular `Back` button | Centered title `Stored Energy` | Circular `Alert Bell`.
2. **Predictive Energy Spline Chart:**
   - **Header:** Total Combined Reserve (`2.95 kWh`) + `Today ▾` timeframe dropdown pill.
   - **Visualization:**
     - Smooth `#FF571A` spline curve with vertical orange gradient fill (`rgba(255,87,26,0.28)` $\to$ `0`).
     - Day (`☀`) and Night (`☾`) markers along the curve.
     - Floating `#FF571A` pill callout pinned to the current time (`1.08 kWh • 60%`).
     - **Forecast Horizon Zone (Right ~30% of chart):** Diagonal gray hatched background (`repeating-linear-gradient(45deg, ...)`) with a **dashed `#FF571A` curve** showing projected SOC/H₂ over the next 24–72 hours.
3. **Segmented Block Capacity Gauge:**
   - **Header Row:** `⚡ 1.08 kWh` on the left, `20% Cutoff ▾` protection pill on the right.
   - **BESS Bar:** 10 rounded vertical capsule blocks (`#FF571A` for charged segments, `#E2E0D8` for empty) + large `60%` readout on the right.
   - **Hydrogen & Electrolyzer Row:** Compact bar for `H₂ Tank (50%)` paired with an `Electrolyzer: AUTO / MANUAL` pill toggle.
4. **System Overview Card:**
   - Clean key-value table inside a white `#FFFFFF` card:
     - `Solar Production` — `185 W`
     - `Microgrid Load` — `100 W`
     - `Battery State` — `Charging (+85 W)`
     - `Fuel Cell Dispatch` — `Standby (>20% SOC)`
     - `ATS Mains Grid` — `Open (Islanded)`

---

### Screen 3: Microgrid Impact & Mode Control
**Purpose:** Self-sufficiency tracking, supervisory mode switching, and live node-to-node power flow.

1. **Top Navigation Bar:**
   - Circular `Back` button | Centered title `Microgrid Impact` | Circular `Calendar` button (opens 10-day solar outlook drawer).
2. **Self-Powered Semi-Circular Arc Gauge:**
   - `180°` thin rounded arc (`#E6E4DC` track, `#FF571A` active stroke with circular thumb dot).
   - Center readout: `Self-Powered` / `92%`.
   - Split footer below arc: `Islanded 92%` | `Grid (ATS) 8%`.
3. **3-Mode Supervisory Pill Switcher:**
   - Full-width rounded track (`#FFFFFF` / `#EAE8E1` border) with 3 equal segments:
     - **`Balanced`** (Normal 100 W, 90%/88% electrolysis)
     - **`Eco`** (85 W conservation)
     - **`Boost`** (Curtailed load 40–65 W, 75%/73% early H₂ priority, night fuel cell enabled)
   - Active mode uses solid `#FF571A` fill with `#FFFFFF` text. Switching triggers `POST /api/mode` and shows a subtle `Command Queued → Applied` status pill.
4. **Minimalist Node-to-Node Power Flow Card:**
   - White card containing a clean **curved schematic diagram**:
     - **Top:** Sun icon + `Solar Production` (`185 W`)
     - **Left/Center/Right Circular Nodes:** `Load (100 W)`, `BESS (60%)`, `H₂ / FC (50%)`, and `Grid ATS (0 W)`
     - **Flow Paths:** Thin `#FF571A` curved Bezier paths for active energy transfer; `#D6D4CC` light-gray curves for standby/disconnected paths.

---

## 4. Secondary Drawers & Modals

1. **Alerts & Watchdog Sheet:**
   - Accessible from the top-right `Bell` icon on any screen.
   - Lists timestamped system alerts (`info`, `warn`, `critical`), Simulink command ACKs (`applied`, `rejected`, `expired`), and `Dismiss` / `Clear All` actions.
2. **10-Day Solar Outlook Sheet:**
   - Accessible from the `Calendar` icon on Screen 3.
   - Scrollable 10-day list showing predicted `kWh/m²`, estimated PV yield (`Wh`), and highlighted `#FF571A` badges on consecutive low-sun days that trigger Boost proposals.

---

## 5. Backend API & Telemetry Mapping

| UI Element | Source Endpoint / Payload Field | Update Behavior |
| :--- | :--- | :--- |
| Simulink Live Pill | `GET /api/state` $\to$ `simulink_connected`, `data_quality` | Polled with in-flight latch (`1–2s`) |
| Solar / Load / BESS / H₂ | `GET /api/state` $\to$ `solar_power_w`, `load_power_w`, `battery_soc`, `h2_level` | Live tabular update + smooth CSS transitions |
| Electrolyzer Toggle | `POST /api/electrolyzer` (`control_mode`, `enabled`) | Queues command; reflects `electrolyzer_enabled` |
| 3-Mode Pill Switcher | `POST /api/mode` (`mode: "balanced" \| "eco" \| "boost"`) | Queues command; tracks `requested_mode` vs `applied_mode` |
| HITL Proposal Banner | `GET /api/state` $\to$ `pending_decision` & `POST /api/decisions/<id>/respond` | Appears when pending; disappears on approve/decline |
| Spline History Chart | `GET /api/history/telemetry?limit=100` | Populates historical curve before hatched forecast |
| 10-Day Outlook | `GET /api/state` $\to$ `outlook_daily` | Populates hatched forecast zone & outlook drawer |
| Alerts & Watchdog | `GET /api/alerts`, `POST /api/alerts/<id>/dismiss`, `POST /api/alerts/clear` | Drives bell dot & alert drawer |
