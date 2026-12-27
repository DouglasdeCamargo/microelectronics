----------------------------------------------------------------------------------
-- conteudo_7seg.vhd
-- Decide O QUE aparece nos 4 displays em cada estado:
--   INICIO           : "PROJETO APLICATIVO - EQUIPE    SELECIONE O TEMPO" rolando (em loop)
--   SELECAO          : MM00 (tempo escolhido)
--   CONTANDO/PAUSADO : MMSS (ponto decimal no 2o display faz o papel do ":")
--   ESGOTADO         : "TEMPO ESGOTADO" rolando uma vez -> fim_msg
--   FIM              : 0000 piscando
-- d3 e o display da esquerda, d0 o da direita.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use work.pacote_timer.all;

entity conteudo_7seg is
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    estado   : in  estado_t;
    tick_rol : in  std_logic;
    pisca    : in  std_logic;
    m1, m0   : in  bcd_t;
    s1, s0   : in  bcd_t;
    d3, d2, d1, d0 : out cod_t;
    ponto    : out std_logic_vector(3 downto 0);   -- '1' acende o ponto
    apaga    : out std_logic;                      -- '1' apaga todos os displays
    fim_msg  : out std_logic
  );
end conteudo_7seg;

architecture rtl of conteudo_7seg is
  constant MSG1 : cod_vec := str_cod(ROL_INI);
  constant MSG2 : cod_vec := str_cod(ROL_ESG);
  constant L1   : integer := MSG1'length;
  constant L2   : integer := MSG2'length;

  signal pos    : integer range 0 to L1 - 1;    -- posicao da janela de 4 letras
  signal est_ant: estado_t;

  -- caractere i da mensagem 1, com retorno ao inicio (rolamento circular)
  function car1 (p, i : integer) return cod_t is
    variable k : integer;
  begin
    k := p + i;
    if k >= L1 then k := k - L1; end if;
    return MSG1(k);
  end function;

  function car2 (p, i : integer) return cod_t is
    variable c : cod_t;
  begin
    if p + i < L2 then c := MSG2(p + i); else c := C_ESP; end if;
    return c;
  end function;
begin

  -- Posicao do rolamento: zera quando o estado muda
  process (clk, rst)
  begin
    if rst = '1' then
      pos <= 0; est_ant <= INICIO;
    elsif rising_edge(clk) then
      est_ant <= estado;
      if estado /= est_ant then
        pos <= 0;
      elsif tick_rol = '1' then
        if estado = INICIO then
          if pos = L1 - 1 then pos <= 0; else pos <= pos + 1; end if;
        elsif estado = ESGOTADO then
          if pos < L2 - 4 then pos <= pos + 1; end if;
        end if;
      end if;
    end if;
  end process;

  -- Fim do rolamento de "TEMPO ESGOTADO": avisa a FSM
  aviso: process (estado, pos, tick_rol)
  begin
    if estado = ESGOTADO and pos = L2 - 4 and tick_rol = '1' then
      fim_msg <= '1';
    else
      fim_msg <= '0';
    end if;
  end process;

  -- Selecao do conteudo (combinacional)
  process (estado, pos, pisca, m1, m0, s1, s0)
  begin
    ponto <= "0000";
    apaga <= '0';
    case estado is
      when INICIO =>
        d3 <= car1(pos, 0); d2 <= car1(pos, 1); d1 <= car1(pos, 2); d0 <= car1(pos, 3);
      when SELECAO =>
        d3 <= m1; d2 <= m0; d1 <= 0; d0 <= 0;
        ponto <= "0100";
      when CONTANDO | PAUSADO =>
        d3 <= m1; d2 <= m0; d1 <= s1; d0 <= s0;
        ponto <= "0100";
      when ESGOTADO =>
        d3 <= car2(pos, 0); d2 <= car2(pos, 1); d1 <= car2(pos, 2); d0 <= car2(pos, 3);
      when FIM =>
        d3 <= 0; d2 <= 0; d1 <= 0; d0 <= 0;
        ponto <= "0100";
        apaga <= not pisca;
    end case;
  end process;
end rtl;
