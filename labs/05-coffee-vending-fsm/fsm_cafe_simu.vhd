--------------------------------------------------------------------------------
-- Testbench da FSM da maquina de cafe
--
-- As notas sao aplicadas como pulsos de um unico ciclo, que e exatamente o que
-- os detectores de borda entregam no circuito completo.
-- DIV_ENTREGA = 4 encurta o tempo de entrega na simulacao.
--------------------------------------------------------------------------------
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY fsm_cafe_simu IS
END fsm_cafe_simu;

ARCHITECTURE behavior OF fsm_cafe_simu IS

    COMPONENT fsm_cafe
    GENERIC ( DIV_ENTREGA : integer );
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

   uut: fsm_cafe GENERIC MAP ( DIV_ENTREGA => 4 )
                 PORT MAP ( clk => clk, rst => rst, sel => sel,
                            nota1 => nota1, nota2 => nota2,
                            pronto => pronto, troco => troco );

   clk <= not clk after PERIODO/2;

   stim_proc: process
   begin
      -- ================= reset inicial =================
      rst <= '1';
      wait for 60 ns;
      rst <= '0';
      wait for 40 ns;

      -- ===== 1) CAFE (R$ 3) pago com 1+1+1: valor exato, sem troco =====
      sel <= '0';
      nota1 <= '1'; wait for PERIODO; nota1 <= '0'; wait for 60 ns;   -- R$ 1
      nota1 <= '1'; wait for PERIODO; nota1 <= '0'; wait for 60 ns;   -- R$ 2
      nota1 <= '1'; wait for PERIODO; nota1 <= '0';                   -- R$ 3 -> ENTREGA
      wait for 300 ns;

      -- ===== 2) CAFE (R$ 3) pago com 2+2: R$ 4, com troco =====
      nota2 <= '1'; wait for PERIODO; nota2 <= '0'; wait for 60 ns;   -- R$ 2
      nota2 <= '1'; wait for PERIODO; nota2 <= '0';                   -- R$ 4 -> ENTREGA_TROCO
      wait for 300 ns;

      -- ===== 3) CAPUCCINO (R$ 5) pago com 2+2+1: valor exato =====
      sel <= '1';
      nota2 <= '1'; wait for PERIODO; nota2 <= '0'; wait for 60 ns;   -- R$ 2
      nota2 <= '1'; wait for PERIODO; nota2 <= '0'; wait for 60 ns;   -- R$ 4
      nota1 <= '1'; wait for PERIODO; nota1 <= '0';                   -- R$ 5 -> ENTREGA
      wait for 300 ns;

      -- ===== 4) CAPUCCINO (R$ 5) pago com 1+1+2+2: R$ 6, com troco =====
      nota1 <= '1'; wait for PERIODO; nota1 <= '0'; wait for 60 ns;   -- R$ 1
      nota1 <= '1'; wait for PERIODO; nota1 <= '0'; wait for 60 ns;   -- R$ 2
      nota2 <= '1'; wait for PERIODO; nota2 <= '0'; wait for 60 ns;   -- R$ 4
      nota2 <= '1'; wait for PERIODO; nota2 <= '0';                   -- R$ 6 -> ENTREGA_TROCO
      wait for 300 ns;

      -- ===== 5) reset no meio da transacao: volta para a espera =====
      sel <= '0';
      nota2 <= '1'; wait for PERIODO; nota2 <= '0'; wait for 60 ns;   -- R$ 2 acumulado
      rst <= '1';   wait for 60 ns;   rst <= '0';   wait for 60 ns;   -- zera
      nota1 <= '1'; wait for PERIODO; nota1 <= '0'; wait for 60 ns;   -- R$ 1 (nao R$ 3)
      nota2 <= '1'; wait for PERIODO; nota2 <= '0';                   -- R$ 3 -> ENTREGA
      wait for 300 ns;

      -- ===== 6) CAPUCCINO pago com 1+2+2: passa pelo estado E3 =====
      sel <= '1';
      nota1 <= '1'; wait for PERIODO; nota1 <= '0'; wait for 60 ns;   -- R$ 1
      nota2 <= '1'; wait for PERIODO; nota2 <= '0'; wait for 60 ns;   -- R$ 3 (E3)
      nota2 <= '1'; wait for PERIODO; nota2 <= '0';                   -- R$ 5 -> ENTREGA
      wait for 300 ns;

      wait;
   end process;

END;
