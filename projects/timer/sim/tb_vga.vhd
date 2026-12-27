----------------------------------------------------------------------------------
-- tb_vga.vhd  -  Testbench do VGA (vga_sync + vga_render)
-- 1) Confere a temporizacao: periodo e largura de hsync/vsync.
-- 2) Grava um quadro completo (800x600) no arquivo quadro_<CEN>.ppm, que pode
--    ser aberto como imagem (GIMP, IrfanView...) para ver a tela gerada.
-- Cenarios (generic CEN):
--   0 = INICIO (00:00, "SELECIONE O TEMPO")     1 = SELECAO 15:00
--   2 = CONTANDO 09:47                          3 = PAUSADO 05:30
--   4 = CONTANDO 01:59 (alerta, vermelho)       5 = FIM 00:00 (TEMPO ESGOTADO)
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.pacote_timer.all;

entity tb_vga is
  generic ( CEN : integer := 0 );
end tb_vga;

architecture sim of tb_vga is
  constant T : time := 20 ns;
  signal clk, rst : std_logic := '0';
  signal x : integer range 0 to 1039;
  signal y : integer range 0 to 665;
  signal von, hs0, vs0 : std_logic;
  signal r, g : std_logic_vector(2 downto 0);
  signal b : std_logic_vector(1 downto 0);
  signal hs, vs : std_logic;
  signal estado : estado_t;
  signal m1, m0, s1, s0 : bcd_t;
  signal alerta, pisca : std_logic;
  signal fim_sim : boolean := false;
begin
  relogio: process
  begin
    if fim_sim then
      wait;
    end if;
    clk <= '0'; wait for T/2;
    clk <= '1'; wait for T/2;
  end process;

  u_sync: entity work.vga_sync
    port map (clk => clk, rst => rst, x => x, y => y, video_on => von, hsync => hs0, vsync => vs0);
  u_rend: entity work.vga_render
    port map (clk => clk, rst => rst, x => x, y => y, video_on => von, hs_in => hs0, vs_in => vs0,
              estado => estado, m1 => m1, m0 => m0, s1 => s1, s0 => s0,
              alerta => alerta, pisca => pisca,
              vga_r => r, vga_g => g, vga_b => b, hsync => hs, vsync => vs);

  -- entradas fixas de cada cenario
  process
  begin
    pisca <= '1'; alerta <= '0';
    case CEN is
      when 0 => estado <= INICIO;   m1 <= 0; m0 <= 0; s1 <= 0; s0 <= 0;
      when 1 => estado <= SELECAO;  m1 <= 1; m0 <= 5; s1 <= 0; s0 <= 0;
      when 2 => estado <= CONTANDO; m1 <= 0; m0 <= 9; s1 <= 4; s0 <= 7;
      when 3 => estado <= PAUSADO;  m1 <= 0; m0 <= 5; s1 <= 3; s0 <= 0;
      when 4 => estado <= CONTANDO; m1 <= 0; m0 <= 1; s1 <= 5; s0 <= 9; alerta <= '1';
      when others => estado <= FIM; m1 <= 0; m0 <= 0; s1 <= 0; s0 <= 0; alerta <= '1';
    end case;
    rst <= '1'; wait for 3 * T; rst <= '0';
    wait;
  end process;

  -- conferencia do sincronismo
  confere: process
    variable t0, t1, t2 : time;
  begin
    wait until rising_edge(hs); t0 := now;
    wait until falling_edge(hs); t1 := now;
    wait until rising_edge(hs); t2 := now;
    report "hsync: largura = " & integer'image((t1 - t0) / T) & " ciclos, periodo = "
           & integer'image((t2 - t0) / T) & " ciclos (esperado 120 e 1040)";
    assert (t1 - t0) / T = 120 and (t2 - t0) / T = 1040 report "FALHOU hsync" severity error;
    wait until rising_edge(vs); t0 := now;
    wait until falling_edge(vs); t1 := now;
    wait until rising_edge(vs); t2 := now;
    report "vsync: largura = " & integer'image((t1 - t0) / T) & " ciclos ("
           & integer'image((t1 - t0) / (1040 * T)) & " linhas), periodo = "
           & integer'image((t2 - t0) / (1040 * T)) & " linhas (esperado 6 e 666)";
    assert (t1 - t0) / T = 6 * 1040 and (t2 - t0) / T = 666 * 1040 report "FALHOU vsync" severity error;
    wait;
  end process;

  -- grava o quadro: x, y e video_on atrasados 2 ciclos (pipeline do render)
  grava: process (clk)
    file f : text;
    variable l : line;
    type dx_t is array (1 to 2) of integer;
    variable xd, yd : dx_t := (others => 0);
    variable vd : std_logic_vector(1 to 2) := "00";
    variable aberto, feito : boolean := false;
    variable quadros : integer := 0;
  begin
    if rising_edge(clk) and rst = '0' then
      -- saidas deste ciclo correspondem ao pixel de 2 ciclos atras
      if vd(2) = '1' and not feito then
        if xd(2) = 0 and yd(2) = 0 and not aberto then
          file_open(f, "quadro_" & integer'image(CEN) & ".ppm", write_mode);
          write(l, string'("P3 800 600 255")); writeline(f, l);
          aberto := true;
        end if;
        if aberto then
          write(l, to_integer(unsigned(r)) * 255 / 7); write(l, ' ');
          write(l, to_integer(unsigned(g)) * 255 / 7); write(l, ' ');
          write(l, to_integer(unsigned(b)) * 255 / 3);
          writeline(f, l);
          if xd(2) = 799 and yd(2) = 599 then
            file_close(f); feito := true;
            report "Quadro gravado: quadro_" & integer'image(CEN) & ".ppm";
          end if;
        end if;
      end if;
      xd(2) := xd(1); yd(2) := yd(1); vd(2) := vd(1);
      xd(1) := x;     yd(1) := y;     vd(1) := von;
    end if;
  end process;

  process
  begin
    wait for 2 * 666 * 1040 * T + 100 * T;    -- 2 quadros
    fim_sim <= true;
    wait;
  end process;
end sim;
