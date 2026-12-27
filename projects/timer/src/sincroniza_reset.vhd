----------------------------------------------------------------------------------
-- sincroniza_reset.vhd
-- O botao de reset entra assincrono, mas sai do reset de forma sincrona com o
-- clock (2 FFs). Assim todos os blocos saem do reset no mesmo ciclo.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity sincroniza_reset is
  port (
    clk     : in  std_logic;
    btn_rst : in  std_logic;
    rst     : out std_logic
  );
end sincroniza_reset;

architecture rtl of sincroniza_reset is
  signal r : std_logic_vector(1 downto 0) := "11";
begin
  process (clk, btn_rst)
  begin
    if btn_rst = '1' then
      r <= "11";
    elsif rising_edge(clk) then
      r <= r(0) & '0';
    end if;
  end process;
  rst <= r(1);
end rtl;
