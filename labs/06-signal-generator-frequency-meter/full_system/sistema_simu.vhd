--------------------------------------------------------------------------------
-- Testbench do SISTEMA COMPLETO
--
-- Com SIMULACAO = true o gerador usa os divisores 2, 4 e 6, e com JANELA = 120
-- o medidor deve ler 60, 30 e 20 bordas por janela. Os apertos do botao trocam
-- a frequencia; a leitura do medidor acompanha a partir da janela seguinte.
--
-- Para conferir a leitura, adicione a forma de onda os sinais internos
-- s_mil, s_cen, s_dez e s_uni da instancia uut.
--------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY sistema_simu IS
END sistema_simu;

ARCHITECTURE behavior OF sistema_simu IS

    COMPONENT sistema
    GENERIC ( SIMULACAO : boolean;
              DIV_DEB   : integer;
              JANELA    : integer;
              DIV_REF   : integer );
    PORT( clk  : IN  std_logic;
          rst  : IN  std_logic;
          freq : IN  std_logic;
          seg  : OUT std_logic_vector(6 downto 0);
          an   : OUT std_logic_vector(3 downto 0) );
    END COMPONENT;

   signal clk  : std_logic := '0';
   signal rst  : std_logic := '0';
   signal freq : std_logic := '0';
   signal seg  : std_logic_vector(6 downto 0);
   signal an   : std_logic_vector(3 downto 0);

   constant PERIODO : time := 20 ns;

BEGIN

   uut: sistema GENERIC MAP ( SIMULACAO => true, DIV_DEB => 2,
                              JANELA => 120, DIV_REF => 1 )
                PORT MAP ( clk => clk, rst => rst, freq => freq, seg => seg, an => an );

   clk <= not clk after PERIODO/2;

   stim_proc: process
   begin
      rst <= '1';
      wait for 60 ns;
      rst <= '0';

      -- divisor 2: leitura esperada 0060
      wait for 8 us;

      -- divisor 4: leitura esperada 0030
      freq <= '1'; wait for 100 ns; freq <= '0';
      wait for 8 us;

      -- divisor 6: leitura esperada 0020
      freq <= '1'; wait for 100 ns; freq <= '0';
      wait for 8 us;

      -- volta ao divisor 2: leitura esperada 0060
      freq <= '1'; wait for 100 ns; freq <= '0';
      wait for 8 us;

      wait;
   end process;

END;
