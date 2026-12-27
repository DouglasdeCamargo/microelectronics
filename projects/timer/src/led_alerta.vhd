----------------------------------------------------------------------------------
-- led_alerta.vhd
-- Quando faltam 2 minutos ou menos, o LED troca de estado a cada tick de 1 s
-- (1 s aceso, 1 s apagado). Fora dessa fase o LED fica apagado.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use work.pacote_timer.all;

entity led_alerta is
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    estado  : in  estado_t;
    alerta  : in  std_logic;
    tick_1s : in  std_logic;
    led     : out std_logic
  );
end led_alerta;

architecture rtl of led_alerta is
  signal l : std_logic;
begin
  process (clk, rst)
  begin
    if rst = '1' then
      l <= '0';
    elsif rising_edge(clk) then
      if alerta = '1' and (estado = CONTANDO or estado = PAUSADO) then
        if tick_1s = '1' then
          l <= not l;
        end if;
      else
        l <= '0';
      end if;
    end if;
  end process;
  led <= l;
end rtl;
