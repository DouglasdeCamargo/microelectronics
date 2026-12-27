----------------------------------------------------------------------------------
-- LAB 5 - Projeto 1 - Componente DIVISOR
--
-- Gera um pulso de um unico ciclo de clock a cada DIV ciclos. Esse pulso, o
-- "tique", define o ritmo em que os botoes sao amostrados.
--
-- Um unico divisor atende os dois detectores de borda: ambos precisam da mesma
-- janela de tempo, e manter um contador para cada um seria desperdicio.
--
-- DIV = 500000 corresponde a 10 ms com clock de 50 MHz.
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
