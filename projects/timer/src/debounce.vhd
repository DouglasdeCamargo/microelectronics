----------------------------------------------------------------------------------
-- debounce.vhd
-- Sincroniza o botao com o clock (2 FFs), filtra o repique mecanico e gera
-- UM pulso de 1 ciclo de clock a cada aperto (borda de subida do nivel filtrado).
-- N_EST = ciclos que o botao precisa ficar estavel (10 ms a 50 MHz = 500_000)
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity debounce is
  generic ( N_EST : integer := 500_000 );
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    btn   : in  std_logic;
    pulso : out std_logic
  );
end debounce;

architecture rtl of debounce is
  signal sinc     : std_logic_vector(1 downto 0);
  signal estavel  : std_logic;
  signal anterior : std_logic;
  signal cnt      : integer range 0 to N_EST;
begin
  process (clk, rst)
  begin
    if rst = '1' then
      sinc <= "00"; estavel <= '0'; anterior <= '0'; cnt <= 0;
    elsif rising_edge(clk) then
      sinc     <= sinc(0) & btn;
      anterior <= estavel;
      if sinc(1) = estavel then
        cnt <= 0;
      elsif cnt = N_EST - 1 then
        estavel <= sinc(1);
        cnt <= 0;
      else
        cnt <= cnt + 1;
      end if;
    end if;
  end process;

  pulso <= estavel and not anterior;
end rtl;
