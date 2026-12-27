----------------------------------------------------------------------------------
-- COMPONENTE COMUM - DETECTOR DE BORDA (com debounce)
--
-- Os push buttons do kit sao mecanicos: um toque dura cerca de 100 ms, o que
-- equivale a 5 milhoes de ciclos do clock de 50 MHz, e ainda apresenta
-- repiques na transicao. Ligado direto a um circuito sincrono, um unico aperto
-- seria visto como milhoes de eventos.
--
-- Este bloco observa a entrada apenas nos instantes marcados pelo sinal tique
-- (fornecido por um componente divisor). Com isso:
--   * o repique e filtrado, porque so o valor amostrado importa;
--   * cada borda de subida gera um pulso de UM unico ciclo de clock.
--
-- Uso tipico: tique de 10 ms vindo de um divisor com DIV = 500000.
-- Um mesmo divisor pode alimentar varios detectores (um por botao).
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity detector_borda is
    Port ( clk     : in  STD_LOGIC;
           rst     : in  STD_LOGIC;
           tique   : in  STD_LOGIC;    -- habilita a amostragem
           entrada : in  STD_LOGIC;    -- sinal do botao
           pulso   : out STD_LOGIC);   -- 1 ciclo de clock por aperto
end detector_borda;

architecture Behavioral of detector_borda is

   signal amostra : STD_LOGIC := '0';   -- valor do botao na amostragem anterior
   signal p       : STD_LOGIC := '0';

begin

   deteccao: process(clk, rst)
   begin
      if rst = '1' then
         amostra <= '0';
         p       <= '0';

      elsif clk'event and clk = '1' then

         p <= '0';                        -- por padrao o pulso dura um ciclo so

         if tique = '1' then

            if amostra = '0' and entrada = '1' then   -- borda de subida
               p <= '1';
            end if;

            amostra <= entrada;
         end if;

      end if;
   end process;

   pulso <= p;

end Behavioral;
