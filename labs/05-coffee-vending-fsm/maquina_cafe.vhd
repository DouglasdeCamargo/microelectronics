----------------------------------------------------------------------------------
-- LAB 5 - Projeto 1 - MAQUINA DE VENDA DE CAFE (top-level estrutural)
--
--                 +-----------+
--   clk, rst ---> |  DIVISOR  |--- tique ---+
--                 +-----------+             |
--                                           v
--   nota1 (BTN0) -----------------> [DETECTOR U1] --- p_nota1 ---+
--                                           ^                     |
--   nota2 (BTN1) -----------------> [DETECTOR U2] --- p_nota2 --+ |
--                                                               v v
--   sel ------------------------------------------------>  [ FSM U4 ] --> pronto
--                                                                      --> troco
--
-- Um unico divisor fornece o ritmo de amostragem para os dois detectores.
-- O top-level nao tem logica propria.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity maquina_cafe is
    generic ( DIV_DEB     : integer := 500000;       -- 10 ms a 50 MHz
              DIV_ENTREGA : integer := 100000000 );  -- 2 s a 50 MHz
    Port ( clk    : in  STD_LOGIC;
           rst    : in  STD_LOGIC;
           sel    : in  STD_LOGIC;
           nota1  : in  STD_LOGIC;    -- push button da nota de R$ 1
           nota2  : in  STD_LOGIC;    -- push button da nota de R$ 2
           pronto : out STD_LOGIC;
           troco  : out STD_LOGIC);
end maquina_cafe;

architecture Estrutural of maquina_cafe is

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

   component fsm_cafe
      generic ( DIV_ENTREGA : integer );
      Port ( clk    : in  STD_LOGIC;
             rst    : in  STD_LOGIC;
             sel    : in  STD_LOGIC;
             nota1  : in  STD_LOGIC;
             nota2  : in  STD_LOGIC;
             pronto : out STD_LOGIC;
             troco  : out STD_LOGIC);
   end component;

   signal tique   : STD_LOGIC;    -- um pulso a cada 10 ms, comum aos dois botoes
   signal p_nota1 : STD_LOGIC;    -- pulso de um ciclo por aperto do botao 1
   signal p_nota2 : STD_LOGIC;    -- pulso de um ciclo por aperto do botao 2

begin

   U0: divisor
       generic map ( DIV => DIV_DEB )
       port map ( clk => clk, rst => rst, tique => tique );

   U1: detector_borda
       port map ( clk => clk, rst => rst, tique => tique,
                  entrada => nota1, pulso => p_nota1 );

   U2: detector_borda
       port map ( clk => clk, rst => rst, tique => tique,
                  entrada => nota2, pulso => p_nota2 );

   U3: fsm_cafe
       generic map ( DIV_ENTREGA => DIV_ENTREGA )
       port map ( clk    => clk,
                  rst    => rst,
                  sel    => sel,
                  nota1  => p_nota1,
                  nota2  => p_nota2,
                  pronto => pronto,
                  troco  => troco );

end Estrutural;
