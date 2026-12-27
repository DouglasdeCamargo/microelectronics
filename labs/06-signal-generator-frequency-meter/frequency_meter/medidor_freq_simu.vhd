--------------------------------------------------------------------------------
-- Testbench do MEDIDOR DE FREQUENCIA
--
-- O proprio testbench gera o sinal medido nas frequencias pedidas pelo
-- enunciado: 50 MHz/2, 50 MHz/4 e 50 MHz/6.
--
-- JANELA = 120 ciclos. Como 120 e multiplo de 2, 4 e 6, cada janela contem um
-- numero exato de periodos e as leituras esperadas sao inteiras:
--     50 MHz/2 -> 120/2 = 60  -> 0060
--     50 MHz/4 -> 120/4 = 30  -> 0030
--     50 MHz/6 -> 120/6 = 20  -> 0020
--------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY medidor_freq_simu IS
END medidor_freq_simu;

ARCHITECTURE behavior OF medidor_freq_simu IS

    COMPONENT medidor_freq
    GENERIC ( JANELA : integer );
    PORT( clk     : IN  std_logic;
          rst     : IN  std_logic;
          sig_in  : IN  std_logic;
          milhar  : OUT std_logic_vector(3 downto 0);
          centena : OUT std_logic_vector(3 downto 0);
          dezena  : OUT std_logic_vector(3 downto 0);
          unidade : OUT std_logic_vector(3 downto 0) );
    END COMPONENT;

   signal clk     : std_logic := '0';
   signal rst     : std_logic := '0';
   signal sig_in  : std_logic := '0';
   signal milhar  : std_logic_vector(3 downto 0);
   signal centena : std_logic_vector(3 downto 0);
   signal dezena  : std_logic_vector(3 downto 0);
   signal unidade : std_logic_vector(3 downto 0);

   constant PERIODO : time := 20 ns;            -- clock de 50 MHz
   signal   meio_per : time := PERIODO;         -- meio periodo do sinal medido

BEGIN

   uut: medidor_freq GENERIC MAP ( JANELA => 120 )
                     PORT MAP ( clk => clk, rst => rst, sig_in => sig_in,
                                milhar => milhar, centena => centena,
                                dezena => dezena, unidade => unidade );

   clk <= not clk after PERIODO/2;

   -- gerador do sinal medido: o meio periodo e escolhido pelo estimulo
   gerador: process
   begin
      wait for meio_per;
      sig_in <= not sig_in;
   end process;

   stim_proc: process
   begin
      rst <= '1';
      wait for 60 ns;
      rst <= '0';

      -- 50 MHz / 2 = 25 MHz: periodo 40 ns, meio periodo 20 ns
      meio_per <= 1 * PERIODO;
      wait for 8 us;

      -- 50 MHz / 4 = 12,5 MHz: periodo 80 ns, meio periodo 40 ns
      meio_per <= 2 * PERIODO;
      wait for 8 us;

      -- 50 MHz / 6 = 8,33 MHz: periodo 120 ns, meio periodo 60 ns
      meio_per <= 3 * PERIODO;
      wait for 8 us;

      wait;
   end process;

END;
