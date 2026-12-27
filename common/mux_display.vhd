----------------------------------------------------------------------------------
-- COMPONENTE COMUM - MULTIPLEXADOR DOS DISPLAYS
--
-- Os quatro displays da Nexys 2 compartilham os sete sinais de catodo, entao
-- sao acesos um de cada vez, em rodizio rapido. A cada DIV_REF ciclos o
-- proximo digito e enviado ao decodificador e o anodo correspondente e ativado.
--
-- Com 50 MHz e DIV_REF = 50000, cada digito fica aceso 1 ms (varredura 250 Hz).
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity mux_display is
    generic ( DIV_REF : integer := 50000 );
    Port ( clk     : in  STD_LOGIC;
           rst     : in  STD_LOGIC;
           milhar  : in  STD_LOGIC_VECTOR (3 downto 0);
           centena : in  STD_LOGIC_VECTOR (3 downto 0);
           dezena  : in  STD_LOGIC_VECTOR (3 downto 0);
           unidade : in  STD_LOGIC_VECTOR (3 downto 0);
           bcd     : out STD_LOGIC_VECTOR (3 downto 0);   -- digito da vez
           an      : out STD_LOGIC_VECTOR (3 downto 0));  -- anodos (ativo baixo)
end mux_display;

architecture Behavioral of mux_display is

   signal presc : integer range 0 to DIV_REF-1 := 0;
   signal sel   : integer range 0 to 3 := 0;

begin

   varredura: process(clk, rst)
   begin
      if rst = '1' then
         presc <= 0;
         sel   <= 0;

      elsif clk'event and clk = '1' then
         if presc = DIV_REF-1 then
            presc <= 0;
            if sel = 3 then
               sel <= 0;
            else
               sel <= sel + 1;
            end if;
         else
            presc <= presc + 1;
         end if;
      end if;
   end process;

   selecao: process(sel, milhar, centena, dezena, unidade)
   begin
      case sel is
         when 0 =>
            bcd <= unidade;   an <= "1110";      -- AN0, mais a direita
         when 1 =>
            bcd <= dezena;    an <= "1101";
         when 2 =>
            bcd <= centena;   an <= "1011";
         when others =>
            bcd <= milhar;    an <= "0111";      -- AN3, mais a esquerda
      end case;
   end process;

end Behavioral;
