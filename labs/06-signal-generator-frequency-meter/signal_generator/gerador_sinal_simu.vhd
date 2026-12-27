--------------------------------------------------------------------------------
-- Testbench do GERADOR DE SINAL
--
-- SIMULACAO = true: os divisores sao 2, 4 e 6, como pede o enunciado.
-- DIV_DEB = 2 encurta o debounce. Cada aperto do botao deve levar sig_out
-- ao proximo divisor: periodo de 2, 4 e 6 ciclos de clock (40, 80 e 120 ns),
-- voltando ao primeiro depois do terceiro aperto.
--------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY gerador_sinal_simu IS
END gerador_sinal_simu;

ARCHITECTURE behavior OF gerador_sinal_simu IS

    COMPONENT gerador_sinal
    GENERIC ( SIMULACAO : boolean;
              DIV_DEB   : integer );
    PORT( clk     : IN  std_logic;
          rst     : IN  std_logic;
          freq    : IN  std_logic;
          sig_out : OUT std_logic );
    END COMPONENT;

   signal clk     : std_logic := '0';
   signal rst     : std_logic := '0';
   signal freq    : std_logic := '0';
   signal sig_out : std_logic;

   constant PERIODO : time := 20 ns;

BEGIN

   uut: gerador_sinal GENERIC MAP ( SIMULACAO => true, DIV_DEB => 2 )
                      PORT MAP ( clk => clk, rst => rst, freq => freq, sig_out => sig_out );

   clk <= not clk after PERIODO/2;

   stim_proc: process
   begin
      rst <= '1';
      wait for 60 ns;
      rst <= '0';

      -- divisor 2: periodo de 40 ns
      wait for 400 ns;

      -- 1o aperto -> divisor 4: periodo de 80 ns
      freq <= '1'; wait for 100 ns; freq <= '0';
      wait for 500 ns;

      -- 2o aperto -> divisor 6: periodo de 120 ns
      freq <= '1'; wait for 100 ns; freq <= '0';
      wait for 700 ns;

      -- 3o aperto -> volta ao divisor 2
      freq <= '1'; wait for 100 ns; freq <= '0';
      wait for 400 ns;

      -- reset: volta ao divisor 2 mesmo de outro ponto
      freq <= '1'; wait for 100 ns; freq <= '0';   -- vai para o divisor 4
      wait for 300 ns;
      rst <= '1'; wait for 60 ns; rst <= '0';
      wait for 300 ns;

      wait;
   end process;

END;
