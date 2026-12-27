--------------------------------------------------------------------------------
-- Testbench do circuito completo
--
-- Aqui as notas sao aplicadas como apertos LONGOS de botao, do jeito que
-- acontece no kit. O objetivo e mostrar que cada aperto, por mais demorado que
-- seja, gera uma unica contagem - o trabalho dos detectores de borda.
-- DIV_DEB = 4 e DIV_ENTREGA = 4 encurtam a simulacao.
--------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY maquina_cafe_simu IS
END maquina_cafe_simu;

ARCHITECTURE behavior OF maquina_cafe_simu IS

    COMPONENT maquina_cafe
    GENERIC ( DIV_DEB     : integer;
              DIV_ENTREGA : integer );
    PORT( clk    : IN  std_logic;
          rst    : IN  std_logic;
          sel    : IN  std_logic;
          nota1  : IN  std_logic;
          nota2  : IN  std_logic;
          pronto : OUT std_logic;
          troco  : OUT std_logic );
    END COMPONENT;

   signal clk    : std_logic := '0';
   signal rst    : std_logic := '0';
   signal sel    : std_logic := '0';
   signal nota1  : std_logic := '0';
   signal nota2  : std_logic := '0';
   signal pronto : std_logic;
   signal troco  : std_logic;

   constant PERIODO : time := 20 ns;

BEGIN

   uut: maquina_cafe GENERIC MAP ( DIV_DEB => 4, DIV_ENTREGA => 4 )
                     PORT MAP ( clk => clk, rst => rst, sel => sel,
                                nota1 => nota1, nota2 => nota2,
                                pronto => pronto, troco => troco );

   clk <= not clk after PERIODO/2;

   stim_proc: process
   begin
      rst <= '1';
      wait for 100 ns;
      rst <= '0';
      wait for 100 ns;

      -- CAFE pago com tres apertos longos no botao de R$ 1
      sel <= '0';
      nota1 <= '1'; wait for 300 ns; nota1 <= '0'; wait for 200 ns;
      nota1 <= '1'; wait for 300 ns; nota1 <= '0'; wait for 200 ns;
      nota1 <= '1'; wait for 300 ns; nota1 <= '0';
      wait for 400 ns;

      -- CAFE pago com dois apertos no botao de R$ 2 -> troco
      nota2 <= '1'; wait for 300 ns; nota2 <= '0'; wait for 200 ns;
      nota2 <= '1'; wait for 300 ns; nota2 <= '0';
      wait for 400 ns;

      wait;
   end process;

END;
