----------------------------------------------------------------------------------
-- vga_sync.vhd
-- Gerador de sincronismo VGA 800x600 @ 72 Hz (padrao VESA).
-- Esse modo usa pixel clock de exatamente 50 MHz = clock da Nexys 2,
-- entao 1 ciclo de clock = 1 pixel (nao precisa dividir o clock).
--
--            visivel  front porch  sync  back porch  total
-- horizontal   800        56        120      64       1040
-- vertical     600        37          6      23        666
-- Polaridade dos pulsos de sincronismo: positiva.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity vga_sync is
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    x        : out integer range 0 to 1039;   -- coluna atual
    y        : out integer range 0 to 665;    -- linha atual
    video_on : out std_logic;                 -- '1' na area visivel
    hsync    : out std_logic;
    vsync    : out std_logic
  );
end vga_sync;

architecture rtl of vga_sync is
  constant H_VIS : integer := 800;
  constant H_FP  : integer := 56;
  constant H_SP  : integer := 120;
  constant H_TOT : integer := 1040;
  constant V_VIS : integer := 600;
  constant V_FP  : integer := 37;
  constant V_SP  : integer := 6;
  constant V_TOT : integer := 666;

  signal hc : integer range 0 to H_TOT - 1;
  signal vc : integer range 0 to V_TOT - 1;
begin
  process (clk, rst)
  begin
    if rst = '1' then
      hc <= 0; vc <= 0;
    elsif rising_edge(clk) then
      if hc = H_TOT - 1 then
        hc <= 0;
        if vc = V_TOT - 1 then vc <= 0; else vc <= vc + 1; end if;
      else
        hc <= hc + 1;
      end if;
    end if;
  end process;

  -- Pulsos de sincronismo e area visivel (combinacional)
  process (hc, vc)
  begin
    hsync    <= '0';
    vsync    <= '0';
    video_on <= '0';
    if hc >= H_VIS + H_FP and hc < H_VIS + H_FP + H_SP then hsync <= '1'; end if;
    if vc >= V_VIS + V_FP and vc < V_VIS + V_FP + V_SP then vsync <= '1'; end if;
    if hc < H_VIS and vc < V_VIS then video_on <= '1'; end if;
  end process;
  x <= hc;
  y <= vc;
end rtl;
