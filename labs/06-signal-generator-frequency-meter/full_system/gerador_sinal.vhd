----------------------------------------------------------------------------------
-- LAB EXTRA - Projeto 1 - GERADOR DE SINAL PROGRAMAVEL
--
-- Produz sig_out, onda quadrada com duty cycle de 50%, nas frequencias de
-- 1000, 2000, ..., 9000 Hz. A cada aperto do push button freq a proxima
-- frequencia e selecionada; depois de 9000 Hz volta para 1000 Hz.
--
-- A onda e gerada por um contador que inverte a saida a cada "meio" ciclos de
-- clock. O periodo e portanto 2*meio ciclos, e o divisor N = 2*meio e sempre
-- par - condicao para que o nivel alto e o baixo tenham a mesma duracao.
--
-- O debounce do botao usa os componentes comuns divisor e detector_borda.
--
--   SIMULACAO = true  -> apenas os divisores 2, 4 e 6 (pedido do enunciado)
--   DIV_DEB           -> periodo de amostragem do botao (10 ms a 50 MHz)
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity gerador_sinal is
    generic ( SIMULACAO : boolean := false;
              DIV_DEB   : integer := 500000 );
    Port ( clk     : in  STD_LOGIC;
           rst     : in  STD_LOGIC;
           freq    : in  STD_LOGIC;    -- push button
           sig_out : out STD_LOGIC);
end gerador_sinal;

architecture Behavioral of gerador_sinal is

   component divisor
      generic ( DIV : integer );
      Port ( clk   : in  STD_LOGIC;
             rst   : in  STD_LOGIC;
             tique : out STD_LOGIC);
   end component;

   component detector_borda
      Port ( clk     : in  STD_LOGIC;
             rst     : in  STD_LOGIC;
             tique   : in  STD_LOGIC;
             entrada : in  STD_LOGIC;
             pulso   : out STD_LOGIC);
   end component;

   -- debounce do botao
   signal tique   : STD_LOGIC;                   -- ritmo de amostragem
   signal apertou : STD_LOGIC;                   -- 1 ciclo por aperto

   -- frequencia selecionada
   signal indice  : integer range 0 to 8 := 0;
   signal meio    : integer range 1 to 25000;    -- meio periodo em ciclos de clk

   -- gerador da onda
   signal cont    : integer range 0 to 25000 := 0;
   signal s       : STD_LOGIC := '0';

begin

   -- ------------------------------------------------------------------
   -- 1) Debounce: componentes comuns
   -- ------------------------------------------------------------------
   U_DIV: divisor
      generic map ( DIV => DIV_DEB )
      port map ( clk => clk, rst => rst, tique => tique );

   U_BTN: detector_borda
      port map ( clk => clk, rst => rst, tique => tique,
                 entrada => freq, pulso => apertou );

   -- ------------------------------------------------------------------
   -- 2) Selecao da frequencia: avanca um indice a cada aperto
   -- ------------------------------------------------------------------
   selecao: process(clk, rst)
   begin
      if rst = '1' then
         indice <= 0;

      elsif clk'event and clk = '1' then
         if apertou = '1' then
            if (SIMULACAO and indice = 2) or indice = 8 then
               indice <= 0;                  -- volta para a primeira
            else
               indice <= indice + 1;
            end if;
         end if;
      end if;
   end process;

   -- ------------------------------------------------------------------
   -- 3) Tabela de divisores: meio periodo de cada frequencia
   --    meio = N / 2, com N = 50 MHz / f arredondado para o par mais proximo
   -- ------------------------------------------------------------------
   tabela: process(indice)
   begin
      if SIMULACAO then
         case indice is
            when 0      => meio <= 1;       -- N = 2
            when 1      => meio <= 2;       -- N = 4
            when others => meio <= 3;       -- N = 6
         end case;
      else
         case indice is
            when 0      => meio <= 25000;   -- N = 50000 -> 1000,00 Hz
            when 1      => meio <= 12500;   -- N = 25000 -> 2000,00 Hz
            when 2      => meio <= 8333;    -- N = 16666 -> 3000,12 Hz
            when 3      => meio <= 6250;    -- N = 12500 -> 4000,00 Hz
            when 4      => meio <= 5000;    -- N = 10000 -> 5000,00 Hz
            when 5      => meio <= 4167;    -- N =  8334 -> 5999,52 Hz
            when 6      => meio <= 3571;    -- N =  7142 -> 7000,84 Hz
            when 7      => meio <= 3125;    -- N =  6250 -> 8000,00 Hz
            when others => meio <= 2778;    -- N =  5556 -> 8999,28 Hz
         end case;
      end if;
   end process;

   -- ------------------------------------------------------------------
   -- 4) Onda quadrada: inverte a saida a cada "meio" ciclos
   --    O ">=" evita que, ao trocar para uma frequencia maior, o contador
   --    fique acima do novo limite e precise dar a volta completa.
   -- ------------------------------------------------------------------
   onda: process(clk, rst)
   begin
      if rst = '1' then
         cont <= 0;
         s    <= '0';

      elsif clk'event and clk = '1' then
         if cont >= meio-1 then
            cont <= 0;
            s    <= not s;
         else
            cont <= cont + 1;
         end if;
      end if;
   end process;

   sig_out <= s;

end Behavioral;
