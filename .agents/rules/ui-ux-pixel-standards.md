# RallyManager UI/UX & Pixel Theme Rules (Godot 4)

All UI work under `ui/` MUST follow these rules to preserve a cohesive 16-bit sports management game feel on Android landscape and desktop (`640x360` native viewport, scaled 2x to `1280x720` base display).

## 1. Visual Theme & Anti-SaaS Contract
- **Global Theme Only:** Every root UI scene MUST inherit `res://ui/theme/rally_pixel_theme.tres` (configured via `project.godot` `[gui] theme/custom`). Never assign inline white `StyleBoxFlat` cards or rounded web-app borders (`corner_radius > 4` on `StyleBoxFlat`).
- **Use Type Variations:** Style buttons and panels exclusively via `theme_type_variation`:
  - Buttons: `PrimaryCTA`, `ConfirmButton`, `DangerButton`, `TabActive`, `SubtleButton` (or default `Button`).
  - Panels: `CardPanel`, `HudPanel`, `BoardPanel`, `TickerPanel` (or default `PanelContainer`).
  - Labels: `TitlePixel`, `SectionHeader`, `MutedLabel`.
- **Viewport Scale Contract (`640x360` native):** Keep `PX=1` 9-slice textures and `8~12px` font sizes inside the `640x360` base coordinate system (equals `2px` dots and `16~24px` fonts at `1280x720` display).
- **Pixel Integrity:** Keep `texture_filter = TEXTURE_FILTER_NEAREST` on all sprites, portraits, icons, and 9-slice UI panels. Use `#1E1624` for pixel outlines and text outlines (`outline_size` `1~2` at `640x360`, `2~4` at `1280x720`).
- **Space-First Hub:** Management screens must center on a living game space (locker room / live training court / tactical board) rather than stacked text cards. News and alerts belong in a single-line bottom `TickerPanel`.

## 2. Color Semantics (Strict)
| Token | Hex | Role | Forbidden |
| :--- | :--- | :--- | :--- |
| `BG_DEEP` | `#101827` | Deep background, dimmed overlays | Pure white (`#FFFFFF`) full backgrounds |
| `SURFACE_DARK` | `#1A2538` | Main panels, modals, standings | Thin gray SaaS web cards |
| `SURFACE_ELEVATED` | `#24344D` | Player cards, list rows, default buttons | — |
| `BORDER_PIXEL` | `#1E1624` | 9-Slice outlines, text outlines | Soft 1px web borders |
| `ACCENT_ORANGE` | `#F9691A` | **PrimaryCTA only** (at most ONE per screen) | `?` help, settings, secondary buttons |
| `ACCENT_CYAN` | `#22B8CF` | Active tab (`TabActive`), speed (`1x/2x/3x`), info focus | — |
| `ACCENT_GREEN` | `#2FB36D` | Signings (`ConfirmButton`), training buffs, healthy stamina | — |
| `ACCENT_RED` | `#E04848` | Sell/release (`DangerButton`), opponent weakness, low stamina | Placing unprotected next to `2군↓` |
| `ACCENT_GOLD` | `#F5B731` | S-grade, team OVR, #1 / MVP highlight | — |
| `TEXT_PRIMARY` | `#F1F5F9` | Body copy, player names, key numbers | — |
| `TEXT_MUTED` | `#94A3B8` | Secondary labels, disabled text | Core numeric stats |

## 3. Information Hierarchy & Typography
- **No Pipe-Separated Resource Strings:** Never concatenate HUD metrics with `|` (e.g., `18000만원 | 신뢰 75 | 로스터 14/14`). Render each metric as an icon + formatted value slot (`18,000만` or `1.8억`).
- **Tabular Player Lists:** Never dump player attributes in one prose string (`[OH] 서비나 (31세 · 잠재 A · OVR 81)`). Use fixed columns: `[Position Chip] | [Portrait + Name/Age] | [Grade Badge] | [Large OVR] | [Action]`.
- **Game Copy Only:** Never expose raw keys or double colons in UI text (e.g., replace `주간 훈련: 버프: offense` with `주간 훈련: 공격력 +5%`).
- **Zero Duplicate Metrics:** Never show the exact same score or stat twice on the same screen. In matches, keep the score in the top-left broadcast HUD and use the center arena LED board for momentum/events (`RALLY`, `MATCH POINT`, streak alerts).

## 4. Navigation & Controls UX
- **Persistent Top Navigation (3 Tabs + Settings):** Non-match screens share a fixed top bar with 3 global tabs: `[라커룸] [이적시장] [신문]` + `[설정]`. Highlight the active tab with `TabActive`. Do NOT add a standalone `전술실` tab; open the tactics room (`LockerRoomView`) only as the pre-match lineup & opponent-weakness briefing screen from the locker room.
- **2-Tab Free Transfer & Roster Split:** The transfer market (`MarketView`) keeps a 2-tab layout (`[FA 영입 | 코치]`) with always-open in-season signing (no round lock). `2군` management lives inside the locker room bottom `[벤치 | 2군]` toggle, and `신인 드래프트` opens only as an off-season event after round 14.
- **Hide Account Controls:** Keep `Google` login/logout inside the `설정` modal. Never place account dropdowns on the main gameplay header.
- **Separate Match Controls:** Split the match bottom bar visually into two distinct groups with a divider:
  1. Left: 3 compact tactical auto/manual toggles (`서브`, `공격`, `블록`) with status LED dot (green=auto, orange=manual).
  2. Right: 3 prominent intervention buttons (`작전타임`, `더블스위치`, `1:1 교체`).
- **Guard Destructive Actions:** Never place `매각` directly next to `2군↓` or `해고` directly outside a list row. Move player `매각` and coach `해고` inside their respective detail popups as `DangerButton` + a 2-step confirmation modal.

## 5. Layout Safety & Readability (Android Landscape)
- **Touch Targets:** Interactive buttons must be at least `24x22px` at `640x360` (`48x44px` at `1280x720` display resolution).
- **Safe Area Margin:** Enforce at least `12px` at `640x360` (`24px` at `1280x720`) right-side padding on all bottom bars, scroll containers, and horizontal benches so system gesture bars or scrollbars never overlap text/OVR numbers.
- **Match Overlays Never Cover Characters:**
  - Keep on-court nameplates compact (semi-transparent dark pill, colored 1–2 letter position code `S`/`OH`/`OP`/`MB`/`L` + white short name, e.g. `S 박지현`), routed through `NameplateOverlapSolver`, highlighting only the active ball-handler or selected player.
  - Cap simultaneous on-court speech bubbles to at most 1–2 compact bubbles at a time.
  - Slide coach advice banners over the top arena LED strip—never over the bottom coaches or referee.
- **Self-Explanatory Interactions:** Replace instruction footers (`터치=교체 · 재터치=상세`) with visual affordances (selection glow, swap arrows, and an inline `[상세]` button on the selected unit).

## 6. Pre-Finish Visual Audit Checklist
Before concluding any UI task, verify:
1. Are there zero white background cards or unstyled default Godot controls?
2. Is there at most one `PrimaryCTA` (orange) button visible?
3. Are all numbers comma-formatted, localized in Korean, and free of truncation/overlap at `16:9` (`1280x720`) and `20:9` / `22:9` aspect ratios?
4. Do scrollbars and system bars leave at least `12px` (`640x360`) / `24px` (`1280x720`) clearance from text?
