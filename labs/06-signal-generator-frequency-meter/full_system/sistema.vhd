----------------------------------------------------------------------------------
-- LAB EXTRA - Projeto 3 - GERADOR DE SINAL + MEDIDOR DE FREQUENCIA
-- (top-level estrutural)
--
--   freq --> [GERADOR] --sig_out--> [MEDIDOR] --4 digitos--> [MUX] --bcd--> [DECOD SSD] --> seg
--                                                              |
--                                                              +--------------------------> an
--
-- O gerador produz a onda quadrada e o medidor mede a frequencia dela, que e
-- mostrada nos quatro displays. O top-level nao possui logica propria.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity sistema is
    generic ( SIMULACAO : boolean := false;
              DIV_DEB   : integer := 500000;       -- 10 ms
              JANELA    : integer := 50000000;     -- 1 s
              DIV_REF   : integer := 50000 );      -- 1 ms por digito
    Port ( clk  : in  STD_LOGIC;
           rst  : in  STD_LOGIC;
           freq : in  STD_LOGIC;                      -- push button
           seg  : out STD_LOGIC_VECTOR (6 downto 0);  -- segmentos a..g
           an   : out STD_LOGIC_VECTOR (3 downto 0)); -- anodos
end sistema;

architecture Estrutural of sistema is

   component gerador_sinal
      generic ( SIMULACAO : boolean;
                DIV_DEB   : integer );
      Port ( clk     : in  STD_LOGIC;
             rst     : in  STD_LOGIC;
             freq    : in  STD_LOGIC;
             sig_out : out STD_LOGIC);
   end component;

   component medidor_freq
      generic ( JANELA : integer );
      Port ( clk     : in  STD_LOGIC;
             rst     : in  STD_LOGIC;
             sig_in  : in  STD_LOGIC;
             milhar  : out STD_LOGIC_VECTOR (3 downto 0);
             centena : out STD_LOGIC_VECTOR (3 downto 0);
             dezena  : out STD_LOGIC_VECTOR (3 downto 0);
             unidade : out STD_LOGIC_VECTOR (3 downto 0));
   end component;

   component mux_display
      generic ( DIV_REF : integer );
      Port ( clk     : in  STD_LOGIC;
             rst     : in  STD_LOGIC;
             milhar  : in  STD_LOGIC_VECTOR (3 downto 0);
             centena : in  STD_LOGIC_VECTOR (3 downto 0);
             dezena  : in  STD_LOGIC_VECTOR (3 downto 0);
             unidade : in  STD_LOGIC_VECTOR (3 downto 0);
             bcd     : out STD_LOGIC_VECTOR (3 downto 0);
             an      : out STD_LOGIC_VECTOR (3 downto 0));
   end component;

   component decod_ssd
      Port ( bcd : in  STD_LOGIC_VECTOR (3 downto 0);
             seg : out STD_LOGIC_VECTOR (6 downto 0));
   end component;

   signal sig_out : STD_LOGIC;                        -- onda gerada
   signal s_mil, s_cen, s_dez, s_uni : STD_LOGIC_VECTOR (3 downto 0);
   signal s_bcd   : STD_LOGIC_VECTOR (3 downto 0);   -- digito da vez

begin

   U1: gerador_sinal
       generic map ( SIMULACAO => SIMULACAO, DIV_DEB => DIV_DEB )
       port map ( clk => clk, rst => rst, freq => freq, sig_out => sig_out );

   U2: medidor_freq
       generic map ( JANELA => JANELA )
       port map ( clk => clk, rst => rst, sig_in => sig_out,
                  milhar => s_mil, centena => s_cen,
                  dezena => s_dez, unidade => s_uni );

   U3: mux_display
       generic map ( DIV_REF => DIV_REF )
       port map ( clk => clk, rst => rst,
                  milhar => s_mil, centena => s_cen,
                  dezena => s_dez, unidade => s_uni,
                  bcd => s_bcd, an => an );

   U4: decod_ssd
       port map ( bcd => s_bcd, seg => seg );

end Estrutural;
