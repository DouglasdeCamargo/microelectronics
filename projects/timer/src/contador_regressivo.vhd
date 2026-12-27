----------------------------------------------------------------------------------
-- contador_regressivo.vhd
-- Guarda o tempo em 4 digitos BCD (MM:SS) e faz a contagem regressiva.
--   carrega  : carrega o proximo valor da lista 10,15,20,30,40,50,60 min
--              (o reset deixa o indice no fim da lista, entao o primeiro
--              carrega depois do reset sempre comeca em 10 min)
--   dec      : decrementa 1 s (tick_1s enquanto CONTANDO)
--   zero     : '1' quando o tempo e 00:00
--   alerta   : '1' quando faltam 2 minutos ou menos (<= 02:00)
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use work.pacote_timer.all;

entity contador_regressivo is
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    carrega  : in  std_logic;
    dec      : in  std_logic;
    m1, m0   : out bcd_t;     -- dezena e unidade dos minutos
    s1, s0   : out bcd_t;     -- dezena e unidade dos segundos
    zero     : out std_logic;
    alerta   : out std_logic
  );
end contador_regressivo;

architecture rtl of contador_regressivo is
  type lista_t is array (0 to 6) of bcd_t;
  constant DEZ_MIN : lista_t := (1, 1, 2, 3, 4, 5, 6);   -- 10,15,20,30,40,50,60
  constant UNI_MIN : lista_t := (0, 5, 0, 0, 0, 0, 0);

  signal idx            : integer range 0 to 6;
  signal rm1, rm0, rs1, rs0 : bcd_t;
  signal z, al          : std_logic;
begin

  process (clk, rst)
    variable n : integer range 0 to 6;
  begin
    if rst = '1' then
      idx <= 6;                                  -- assim o 1o "proximo" e o indice 0
      rm1 <= 0; rm0 <= 0; rs1 <= 0; rs0 <= 0;
    elsif rising_edge(clk) then
      if carrega = '1' then
        if idx = 6 then n := 0; else n := idx + 1; end if;
        idx <= n;
        rm1 <= DEZ_MIN(n); rm0 <= UNI_MIN(n);
        rs1 <= 0;          rs0 <= 0;
      elsif dec = '1' and z = '0' then
        -- decremento em BCD com "emprestimo" entre os digitos
        if rs0 /= 0 then
          rs0 <= rs0 - 1;
        else
          rs0 <= 9;
          if rs1 /= 0 then
            rs1 <= rs1 - 1;
          else
            rs1 <= 5;
            if rm0 /= 0 then
              rm0 <= rm0 - 1;
            else
              rm0 <= 9;
              rm1 <= rm1 - 1;          -- nunca negativo: z impede 00:00 -> 59:59
            end if;
          end if;
        end if;
      end if;
    end if;
  end process;

  -- Indicadores (combinacional)
  indicadores: process (rm1, rm0, rs1, rs0)
  begin
    if rm1 = 0 and rm0 = 0 and rs1 = 0 and rs0 = 0 then
      z <= '1';
    else
      z <= '0';
    end if;

    if rm1 = 0 and (rm0 < 2 or (rm0 = 2 and rs1 = 0 and rs0 = 0)) then
      al <= '1';                         -- faltam 02:00 ou menos
    else
      al <= '0';
    end if;
  end process;

  zero <= z;  alerta <= al;
  m1 <= rm1; m0 <= rm0; s1 <= rs1; s0 <= rs0;
end rtl;
