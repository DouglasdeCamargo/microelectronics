----------------------------------------------------------------------------------
-- LAB EXTRA - Projeto 2 - MEDIDOR DE FREQUENCIA
--
-- Mede frequencias de 0000 a 9999 Hz pelo metodo da janela de tempo: conta as
-- bordas de subida de sig_in durante exatamente 1 segundo. O numero de bordas
-- contadas e a propria frequencia em Hz.
--
-- A contagem e feita diretamente em BCD (milhar, centena, dezena, unidade),
-- o que dispensa a conversao de binario para decimal na saida.
--
-- Ao fim de cada janela a contagem e copiada para os registradores de saida,
-- que mantem a leitura estavel enquanto a proxima janela e contada.
--
--   JANELA -> numero de ciclos de clk da janela (50e6 = 1 s a 50 MHz)
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity medidor_freq is
    generic ( JANELA : integer := 50000000 );
    Port ( clk     : in  STD_LOGIC;
           rst     : in  STD_LOGIC;
           sig_in  : in  STD_LOGIC;
           milhar  : out STD_LOGIC_VECTOR (3 downto 0);
           centena : out STD_LOGIC_VECTOR (3 downto 0);
           dezena  : out STD_LOGIC_VECTOR (3 downto 0);
           unidade : out STD_LOGIC_VECTOR (3 downto 0));
end medidor_freq;

architecture Behavioral of medidor_freq is

   -- sincronizacao do sinal medido e deteccao de borda
   signal sinc1, sinc2, ant : STD_LOGIC := '0';

   -- base de tempo
   signal tempo : integer range 0 to JANELA-1 := 0;

   -- contagem em andamento
   signal u, d, c, m : integer range 0 to 9 := 0;

   -- leitura da ultima janela (exibida)
   signal ru, rd, rc, rm : integer range 0 to 9 := 0;

begin

   medicao: process(clk, rst)
   begin
      if rst = '1' then
         sinc1 <= '0';  sinc2 <= '0';  ant <= '0';
         tempo <= 0;
         u  <= 0;  d  <= 0;  c  <= 0;  m  <= 0;
         ru <= 0;  rd <= 0;  rc <= 0;  rm <= 0;

      elsif clk'event and clk = '1' then

         -- dois flip-flops de sincronizacao + registro do valor anterior
         sinc1 <= sig_in;
         sinc2 <= sinc1;
         ant   <= sinc2;

         if tempo = JANELA-1 then
            -- ---------- fim da janela: publica e recomeca ----------
            tempo <= 0;
            rm <= m;  rc <= c;  rd <= d;  ru <= u;

            m <= 0;  c <= 0;  d <= 0;
            if sinc2 = '1' and ant = '0' then   -- borda neste ciclo vai para
               u <= 1;                          -- a janela seguinte, sem perda
            else
               u <= 0;
            end if;

         else
            tempo <= tempo + 1;

            -- ---------- borda de subida: incrementa em BCD ----------
            if sinc2 = '1' and ant = '0' then
               if u = 9 then
                  if d = 9 then
                     if c = 9 then
                        if m = 9 then
                           null;                -- 9999: satura
                        else
                           u <= 0;  d <= 0;  c <= 0;  m <= m + 1;
                        end if;
                     else
                        u <= 0;  d <= 0;  c <= c + 1;
                     end if;
                  else
                     u <= 0;  d <= d + 1;
                  end if;
               else
                  u <= u + 1;
               end if;
            end if;

         end if;
      end if;
   end process;

   milhar  <= std_logic_vector(to_unsigned(rm, 4));
   centena <= std_logic_vector(to_unsigned(rc, 4));
   dezena  <= std_logic_vector(to_unsigned(rd, 4));
   unidade <= std_logic_vector(to_unsigned(ru, 4));

end Behavioral;
