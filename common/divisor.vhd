----------------------------------------------------------------------------------
-- COMPONENTE COMUM - DIVISOR
--
-- Gera um pulso de um unico ciclo de clock (o "tique") a cada DIV ciclos.
-- Serve como base de tempo para qualquer bloco que precise agir em um ritmo
-- mais lento que o clock: amostragem de botoes, varredura de displays, etc.
--
-- Varios blocos que precisem do MESMO ritmo devem compartilhar um unico
-- divisor, em vez de cada um manter seu proprio contador.
--
-- Referencia com clock de 50 MHz:
--   DIV = 500000    -> 10 ms   (debounce de botoes)
--   DIV = 50000     ->  1 ms   (varredura de displays)
--   DIV = 50000000  ->  1 s
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity divisor is
    generic ( DIV : integer := 500000 );
    Port ( clk   : in  STD_LOGIC;
           rst   : in  STD_LOGIC;
           tique : out STD_LOGIC);
end divisor;

architecture Behavioral of divisor is

   signal presc : integer range 0 to DIV-1 := 0;
   signal t     : STD_LOGIC := '0';

begin

   contagem: process(clk, rst)
   begin
      if rst = '1' then
         presc <= 0;
         t     <= '0';

      elsif clk'event and clk = '1' then

         t <= '0';                     -- por padrao o tique dura um ciclo so

         if presc = DIV-1 then
            presc <= 0;
            t     <= '1';
         else
            presc <= presc + 1;
         end if;

      end if;
   end process;

   tique <= t;

end Behavioral;
