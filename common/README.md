# common

Building blocks already verified in the labs, kept here to be reused in new designs.
All of them target the Nexys 2 with its 50 MHz clock and are written with `process`
statements using `if`/`case` only.

To use one, copy the `.vhd` into the ISE project folder and add it with
*Project → Add Source*. Keeping a copy inside each project, rather than referencing this
folder, is what lets every lab open standalone — which is why the lab folders carry their
own copies.

| Block | Ports | Generic | What it does | First used in |
| --- | --- | --- | --- | --- |
| [divisor.vhd](divisor.vhd) | `clk, rst → tique` | `DIV` | One-cycle pulse (`tique`) every `DIV` clock cycles. At 50 MHz: `DIV = 500000` → 10 ms, `50000` → 1 ms, `50000000` → 1 s | [Lab 5](../labs/05-coffee-vending-fsm) |
| [detector_borda.vhd](detector_borda.vhd) | `clk, rst, tique, entrada → pulso` | — | Button debounce: samples the input on each `tique` and emits a one-cycle pulse on the rising edge. Needs a `divisor` to supply the tick | [Lab 5](../labs/05-coffee-vending-fsm) |
| [decod_ssd.vhd](decod_ssd.vhd) | `bcd(3..0) → seg(6..0)` | — | BCD digit to seven segments, active-low outputs in `a b c d e f g` order; codes 1010–1111 blank the digit | [Extra lab](../labs/06-signal-generator-frequency-meter) |
| [mux_display.vhd](mux_display.vhd) | `clk, rst, milhar, centena, dezena, unidade → bcd, an(3..0)` | `DIV_REF` | Scans the four displays: every `DIV_REF` cycles it sends the next digit to `bcd` and enables its anode (active low). `DIV_REF = 50000` → 1 ms per digit. Feed `bcd` into a `decod_ssd` | [Extra lab](../labs/06-signal-generator-frequency-meter) |

## Example: debounced push button

```vhdl
U0: divisor        generic map (DIV => 500000)       -- 10 ms
                   port map (clk => clk, rst => rst, tique => t10ms);
U1: detector_borda port map (clk => clk, rst => rst, tique => t10ms,
                             entrada => btn, pulso => apertou);
```

## Nexys 2 pins used by these blocks

| Signal | Pins |
| --- | --- |
| clk | B8 (50 MHz) |
| Segments CA..CG | L18, F18, D17, D16, G14, J17, H14 |
| Anodes AN0..AN3 | F17 (rightmost), H17, C18, F15 (leftmost) |
| Buttons BTN0..BTN3 | B18, D18, E18, H13 |
