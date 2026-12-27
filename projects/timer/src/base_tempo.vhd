----------------------------------------------------------------------------------
-- base_tempo.vhd
-- Gera, a partir do clock de 50 MHz, os sinais de tempo do sistema:
--   tick_1s   : pulso de 1 ciclo a cada 1 s, SO conta quando en_seg = '1'
--               (assim a pausa congela tambem a fracao de segundo)
--   tick_rol  : pulso de 1 ciclo a cada T_ROL ciclos (velocidade do rolamento)
--   pisca     : onda quadrada de 1 Hz (0,5 s aceso / 0,5 s apagado)
-- Todos os blocos usam o MESMO clock e estes sinais como "enable".
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity base_tempo is
  generic (
    CICLOS_SEG : integer := 50_000_000;   -- 1 s a 50 MHz
    T_ROL      : integer := 15_000_000    -- 0,3 s por passo de rolamento
  );
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    en_seg   : in  std_logic;
    tick_1s  : out std_logic;
    tick_rol : out std_logic;
    pisca    : out std_logic
  );
end base_tempo;

architecture rtl of base_tempo is
  signal c_seg   : integer range 0 to CICLOS_SEG - 1;
  signal c_rol   : integer range 0 to T_ROL - 1;
  signal c_pisca : integer range 0 to CICLOS_SEG/2 - 1;
  signal p       : std_logic;
begin

  -- Prescaler de 1 s (pausavel)
  process (clk, rst)
  begin
    if rst = '1' then
      c_seg <= 0; tick_1s <= '0';
    elsif rising_edge(clk) then
      tick_1s <= '0';
      if en_seg = '1' then
        if c_seg = CICLOS_SEG - 1 then
          c_seg <= 0; tick_1s <= '1';
        else
          c_seg <= c_seg + 1;
        end if;
      end if;
    end if;
  end process;

  -- Passo do rolamento de texto (livre)
  process (clk, rst)
  begin
    if rst = '1' then
      c_rol <= 0; tick_rol <= '0';
    elsif rising_edge(clk) then
      if c_rol = T_ROL - 1 then
        c_rol <= 0; tick_rol <= '1';
      else
        c_rol <= c_rol + 1; tick_rol <= '0';
      end if;
    end if;
  end process;

  -- Onda de 1 Hz para piscar o "00:00"
  process (clk, rst)
  begin
    if rst = '1' then
      c_pisca <= 0; p <= '1';
    elsif rising_edge(clk) then
      if c_pisca = CICLOS_SEG/2 - 1 then
        c_pisca <= 0; p <= not p;
      else
        c_pisca <= c_pisca + 1;
      end if;
    end if;
  end process;
  pisca <= p;

end rtl;
