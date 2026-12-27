# Application project — Countdown timer with VGA display

Final project of the course: a countdown timer on the Nexys 2 that shows the time both on
the four seven-segment displays and on an 800×600 VGA monitor. The user picks a starting
time from a fixed list (10, 15, 20, 30, 40, 50 or 60 minutes), starts, pauses and resumes
the count. The display turns red in the last two minutes, and when time runs out the
displays scroll "TEMPO ESGOTADO" and then blink "00:00" until reset.

It brings together everything from the labs: debounced buttons, an FSM, BCD counters,
display multiplexing and scrolling messages. It adds a hardware VGA renderer with no video
memory.

![VGA screens in each state](images/vga_todos.png)

## Architecture

![Block diagram](images/blocos.png)

| File | Role |
| --- | --- |
| [top_timer.vhd](src/top_timer.vhd) | Structural top level: instantiates and wires every block |
| [pacote_timer.vhd](src/pacote_timer.vhd) | Shared package: state type, character codes, message tables and helper functions |
| [sincroniza_reset.vhd](src/sincroniza_reset.vhd) | Asynchronous reset in, synchronous release out (2 flip-flops), so all blocks leave reset on the same cycle |
| [debounce.vhd](src/debounce.vhd) | Synchronises a button (2 FFs), filters the bounce and emits one pulse per press. Three instances: select, start, pause |
| [base_tempo.vhd](src/base_tempo.vhd) | Time base: pausable 1 s tick, scroll tick (0.3 s per character) and a 1 Hz blink signal |
| [controle_fsm.vhd](src/controle_fsm.vhd) | Control FSM, two-process style, 6 states |
| [contador_regressivo.vhd](src/contador_regressivo.vhd) | MM:SS countdown in four BCD digits; loads the next preset, flags zero and the 2-minute alert |
| [conteudo_7seg.vhd](src/conteudo_7seg.vhd) | Chooses what the displays show in each state, including the scrolling messages |
| [display_7seg.vhd](src/display_7seg.vhd) | Multiplexes the four common-anode displays (segments and anodes active low) |
| [led_alerta.vhd](src/led_alerta.vhd) | Toggles an LED every second during the last two minutes |
| [vga_sync.vhd](src/vga_sync.vhd) | VESA 800×600 @ 72 Hz sync generator |
| [vga_render.vhd](src/vga_render.vhd) | Computes the colour of each pixel from its (x, y) position |
| [nexys2_timer.ucf](src/nexys2_timer.ucf) | Pin assignments, valid on both the 500K and 1200K boards |

## Design notes

**Control FSM.** Six states with sequential binary encoding take ⌈log₂ 6⌉ = 3 flip-flops.
The `estado` and `conta` outputs are Moore outputs. `carrega` is a Mealy pulse, produced
on the transition when a select press arrives, so the preset list advances exactly once
per press.

![State machine](images/fsm.png)

| State | Behaviour |
| --- | --- |
| INICIO | "PROJETO APLICATIVO – EQUIPE" and "SELECIONE O TEMPO" scroll on the displays; waits for select |
| SELECAO | Each select press loads the next preset; start begins the count |
| CONTANDO | Counting down; pause → PAUSADO; reaching 00:00 → ESGOTADO. Start and select are ignored |
| PAUSADO | Count frozen, including the fraction of the current second; pause resumes |
| ESGOTADO | "TEMPO ESGOTADO" scrolls once on the displays → FIM |
| FIM | "00:00" blinks until reset |

**One clock, many enables.** No block runs on a derived clock. `base_tempo` divides the
50 MHz input into enable pulses (`tick_1s`, `tick_rol`, `pisca`), and every register uses
the same clock. Because `tick_1s` only advances while counting, pausing also freezes the
partial second, so no time is lost on resume.

**VGA without a frame buffer.** The 800×600 @ 72 Hz VESA mode uses a pixel clock of exactly
50 MHz, the board's own oscillator, so no clock synthesis is needed. `vga_render` computes
each pixel from its coordinates on the fly:
- an 8-pixel frame;
- a 5×7 font scaled 2× and 4× for the two text lines;
- four seven-segment digits of 150×360 px with a ":" between them.

The digits span 700 of the 800 columns (87.5 % of the width, above the 80 % required). They
are light blue while counting and red from 02:00 down. The renderer is pipelined in two
stages to meet timing at 50 MHz, and `hsync`/`vsync` are delayed by the same two cycles to
stay aligned with the pixel data. The Nexys 2 VGA port has 3 bits of red, 3 of green and 2
of blue.

**Fast simulation.** The time constants (`CICLOS_SEG`, `T_ROL`, `N_DEB`, `N_REF`) are
generics. The testbench shrinks them so that whole minutes run in microseconds of simulated
time, while synthesis keeps the board values.

**LEDs.** LD0 blinks during the last two minutes, LD1 is on while paused, LD2 while
counting and LD3 once time is up.

## Verification

[`tb_timer.vhd`](sim/tb_timer.vhd) drives the buttons through a full session and checks the
displays with self-reporting `assert`s. The transcript is in [`sim_out.txt`](sim/sim_out.txt):
- start and pause pressed before selecting are ignored;
- a press with contact bounce counts as a single press;
- eight presses walk through all seven presets and wrap back to 10 min;
- start and select are ignored while counting;
- a 10 s pause freezes the value, and the count resumes where it stopped;
- the 2-minute alert phase begins, and pausing works inside it;
- reaching 00:00 starts the "TEMPO ESGOTADO" scroll;
- reset in the middle of a count returns to the initial message.

[`tb_vga.vhd`](sim/tb_vga.vhd) measures the sync signals and writes rendered frames to image
files:
- `hsync`: 120-cycle pulse every 1040 cycles;
- `vsync`: 6-line pulse every 666 lines.

Both match the VESA timing for this mode.

| Preset selection | Countdown |
| --- | --- |
| ![Selection](images/isim_selecao.png) | ![Countdown](images/isim_contagem.png) |
| **Alert phase (≤ 02:00)** | **Time up** |
| ![Alert](images/isim_alerta.png) | ![End](images/isim_fim.png) |

## Implementation

Synthesised with XST for the XC3S1200E-4 (Nexys 2 1200K):

| Resource | Used | Available | |
| --- | --- | --- | --- |
| Slices | 761 | 8672 | 8 % |
| Slice flip-flops | 269 | 17344 | 1 % |
| 4-input LUTs | 1407 | 17344 | 8 % |
| Bonded IOBs | 31 | 250 | 12 % |

The synthesis estimate gives a minimum period of 16.0 ns (62.4 MHz), above the 50 MHz the
design runs at.

## Board mapping (Nexys 2)

| Signal | Pin |
| --- | --- |
| clk | 50 MHz oscillator (B8), constrained to a 20 ns period |
| btn_sel, btn_ini, btn_pau, btn_rst | BTN0 (select time), BTN1 (start), BTN2 (pause/resume), BTN3 (reset) |
| seg(6..0), dp | CA..CG, DP (active low) |
| an(3..0) | AN3..AN0 (active low; an(0) is the rightmost digit) |
| led(3..0) | LD3..LD0 |
| vga_r, vga_g, vga_b, hsync, vsync | VGA connector |
