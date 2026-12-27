----------------------------------------------------------------------------------
-- LAB 5 - Projeto 1 - MAQUINA DE ESTADOS da maquina de venda de cafe
--
--   sel = '0' -> cafe coado,  R$ 3
--   sel = '1' -> capuccino,   R$ 5
--   nota1 / nota2 -> pulsos de UM ciclo, um por nota inserida (R$ 1 e R$ 2)
--
-- Estados (valor ja inserido):
--   ESPERA  R$ 0     E1  R$ 1     E2  R$ 2     E3  R$ 3     E4  R$ 4
--   ENTREGA        -> bebida liberada, valor exato      (pronto=1, troco=0)
--   ENTREGA_TROCO  -> bebida liberada, sobrou R$ 1      (pronto=1, troco=1)
--
-- Sao 7 estados; com codificacao binaria sequencial isso exige 3 flip-flops.
--
-- Maquina de Moore: as saidas dependem apenas do estado atual.
--
-- Os estados de entrega permanecem ativos por DIV_ENTREGA ciclos, tempo em que
-- os LEDs ficam acesos, e depois a maquina retorna sozinha para ESPERA.
--
-- Hipotese de operacao, conforme o enunciado: o cliente escolhe a bebida antes
-- de inserir a primeira nota e mantem sel durante toda a transacao.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity fsm_cafe is
    generic ( DIV_ENTREGA : integer := 100000000 );   -- 2 s a 50 MHz
    Port ( clk    : in  STD_LOGIC;
           rst    : in  STD_LOGIC;
           sel    : in  STD_LOGIC;
           nota1  : in  STD_LOGIC;
           nota2  : in  STD_LOGIC;
           pronto : out STD_LOGIC;
           troco  : out STD_LOGIC);
end fsm_cafe;

architecture Behavioral of fsm_cafe is

   type estados is (ESPERA, E1, E2, E3, E4, ENTREGA, ENTREGA_TROCO);
   signal estado : estados := ESPERA;

   signal cont : integer range 0 to DIV_ENTREGA-1 := 0;

begin

   maquina: process(clk, rst)
   begin
      if rst = '1' then                    -- assincrono: volta para a espera
         estado <= ESPERA;
         cont   <= 0;

      elsif clk'event and clk = '1' then

         case estado is

            -- ------------------- R$ 0 inserido -------------------
            when ESPERA =>
               if nota1 = '1' then
                  estado <= E1;
               elsif nota2 = '1' then
                  estado <= E2;
               end if;

            -- ------------------- R$ 1 inserido -------------------
            when E1 =>
               if nota1 = '1' then
                  estado <= E2;
               elsif nota2 = '1' then
                  if sel = '0' then
                     estado <= ENTREGA;          -- 1+2 = 3 = preco do cafe
                  else
                     estado <= E3;
                  end if;
               end if;

            -- ------------------- R$ 2 inserido -------------------
            when E2 =>
               if nota1 = '1' then
                  if sel = '0' then
                     estado <= ENTREGA;          -- 2+1 = 3
                  else
                     estado <= E3;
                  end if;
               elsif nota2 = '1' then
                  if sel = '0' then
                     estado <= ENTREGA_TROCO;    -- 2+2 = 4, troco de R$ 1
                  else
                     estado <= E4;
                  end if;
               end if;

            -- ------------------- R$ 3 inserido (so capuccino) ----
            when E3 =>
               if nota1 = '1' then
                  estado <= E4;
               elsif nota2 = '1' then
                  estado <= ENTREGA;             -- 3+2 = 5 = preco do capuccino
               end if;

            -- ------------------- R$ 4 inserido (so capuccino) ----
            when E4 =>
               if nota1 = '1' then
                  estado <= ENTREGA;             -- 4+1 = 5
               elsif nota2 = '1' then
                  estado <= ENTREGA_TROCO;       -- 4+2 = 6, troco de R$ 1
               end if;

            -- ------------------- entrega da bebida ---------------
            when ENTREGA | ENTREGA_TROCO =>
               if cont = DIV_ENTREGA-1 then
                  cont   <= 0;
                  estado <= ESPERA;
               else
                  cont <= cont + 1;
               end if;

         end case;
      end if;
   end process;

   -- saidas de Moore: funcao apenas do estado atual
   pronto <= '1' when (estado = ENTREGA or estado = ENTREGA_TROCO) else '0';
   troco  <= '1' when  estado = ENTREGA_TROCO                      else '0';

end Behavioral;
