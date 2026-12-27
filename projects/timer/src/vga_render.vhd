----------------------------------------------------------------------------------
-- vga_render.vhd
-- Desenha a tela do timer em 800x600 a partir da posicao (x, y) do pixel.
-- Nao ha memoria de video: a cor de cada pixel e calculada "na hora".
--
-- Layout:
--   moldura de 8 px (verde-azulado) e fundo salmao
--   linha 1 (y 36..51)  : "PROJETO APLICATIVO - EQUIPE", fonte 5x7 ampliada 2x
--   linha 2 (y 96..127) : SELECIONE O TEMPO / PAUSADO / TEMPO ESGOTADO, ampliada 4x
--   caixa preta x 30..769, y 160..579 com 4 digitos de 7 segmentos (150x360 px)
--   e o ":" -> digitos ocupam 700 px de 800 (87,5 % da largura)
-- Cores: digitos azul-claros; vermelhos quando faltam <= 2 min e no fim.
--
-- Pipeline de 2 estagios (para fechar o tempo em 50 MHz). Por isso hsync e
-- vsync tambem sao atrasados 2 ciclos, mantendo tudo alinhado.
-- Cor da Nexys 2: 3 bits vermelho, 3 bits verde, 2 bits azul.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pacote_timer.all;

entity vga_render is
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    x        : in  integer range 0 to 1039;
    y        : in  integer range 0 to 665;
    video_on : in  std_logic;
    hs_in    : in  std_logic;
    vs_in    : in  std_logic;
    estado   : in  estado_t;
    m1, m0   : in  bcd_t;
    s1, s0   : in  bcd_t;
    alerta   : in  std_logic;
    pisca    : in  std_logic;
    vga_r    : out std_logic_vector(2 downto 0);
    vga_g    : out std_logic_vector(2 downto 0);
    vga_b    : out std_logic_vector(1 downto 0);
    hsync    : out std_logic;
    vsync    : out std_logic
  );
end vga_render;

architecture rtl of vga_render is
  -- Textos
  constant T1  : cod_vec := str_cod(TXT_INI);
  constant T2S : cod_vec := str_cod(TXT_SEL);
  constant T2P : cod_vec := str_cod(TXT_PAU);
  constant T2E : cod_vec := str_cod(TXT_ESG);
  constant L1  : integer := T1'length;

  -- Linha 1 (escala 2 -> celula 16x16)
  constant Y1  : integer := 36;
  constant X1  : integer := 400 - L1 * 8;
  -- Linha 2 (escala 4 -> celula 32x32)
  constant Y2  : integer := 96;

  -- Caixa e digitos
  constant BX0 : integer := 30;   constant BX1 : integer := 770;
  constant BY0 : integer := 160;  constant BY1 : integer := 580;
  constant DW  : integer := 150;  constant DH  : integer := 360;
  constant DT  : integer := 28;   constant GAP : integer := 4;
  constant DY  : integer := 190;
  type pos_t is array (0 to 3) of integer;
  constant DX  : pos_t := (50, 220, 430, 600);     -- m1, m0, s1, s0
  -- dois-pontos
  constant CX0 : integer := 386;  constant CX1 : integer := 414;
  constant CA0 : integer := 296;  constant CA1 : integer := 324;
  constant CB0 : integer := 416;  constant CB1 : integer := 444;

  -- Qual segmento (0=a ... 6=g) contem o ponto (u,v) de um digito; 7 = nenhum.
  -- Um unico return no final: o XST nao aceita return no meio da funcao.
  function regiao (u, v : integer) return integer is
    constant MID : integer := DH / 2;
    variable r   : integer range 0 to 7;
  begin
    r := 7;
    if u >= DT + GAP and u < DW - DT - GAP then
      if v < DT then
        r := 0;                                                     -- a
      elsif v >= MID - DT/2 and v < MID + DT/2 then
        r := 6;                                                     -- g
      elsif v >= DH - DT then
        r := 3;                                                     -- d
      end if;
    elsif u < DT then
      if v >= GAP and v < MID - GAP then
        r := 5;                                                     -- f
      elsif v >= MID + GAP and v < DH - GAP then
        r := 4;                                                     -- e
      end if;
    elsif u >= DW - DT then
      if v >= GAP and v < MID - GAP then
        r := 1;                                                     -- b
      elsif v >= MID + GAP and v < DH - GAP then
        r := 2;                                                     -- c
      end if;
    end if;
    return r;
  end function;

  -- Estagio 1 (registradores)
  signal on1, hs1, vs1   : std_logic;
  signal moldura1, caixa1: std_logic;
  signal t1_in, t2_in    : std_logic;
  signal t1_cod, t2_cod  : cod_t;
  signal t1_lin, t2_lin  : integer range 0 to 7;
  signal t1_col, t2_col  : integer range 0 to 7;
  signal seg_aceso1      : std_logic;   -- segmento do digito ligado
  signal seg_fundo1      : std_logic;   -- segmento desligado (cinza escuro)
  signal vermelho1       : std_logic;
  signal mostra1         : std_logic;   -- '0' quando o 00:00 esta apagado (pisca)
begin

  ---------------------------------------------------------------------------
  -- Estagio 1: localiza o pixel (texto, caixa, segmento)
  ---------------------------------------------------------------------------
  est1: process (clk, rst)
    variable px, py, l2  : integer;
    variable dig, rg     : integer;
    variable valor       : bcd_t;
    variable pad         : std_logic_vector(6 downto 0);
    variable c2          : cod_t;
  begin
    if rst = '1' then
      on1 <= '0'; hs1 <= '0'; vs1 <= '0';
      moldura1 <= '0'; caixa1 <= '0'; t1_in <= '0'; t2_in <= '0';
      t1_cod <= C_ESP; t2_cod <= C_ESP; t1_lin <= 0; t2_lin <= 0; t1_col <= 0; t2_col <= 0;
      seg_aceso1 <= '0'; seg_fundo1 <= '0'; vermelho1 <= '0'; mostra1 <= '1';
    elsif rising_edge(clk) then
      on1 <= video_on; hs1 <= hs_in; vs1 <= vs_in;

      -- moldura
      if x < 8 or x >= 792 or y < 8 or y >= 592 then moldura1 <= '1'; else moldura1 <= '0'; end if;

      -- linha 1 de texto (escala 2)
      t1_in <= '0'; t1_cod <= C_ESP; t1_lin <= 0; t1_col <= 0;
      if y >= Y1 and y < Y1 + 16 and x >= X1 and x < X1 + L1 * 16 then
        px := x - X1;  py := y - Y1;
        t1_in  <= '1';
        t1_cod <= T1(px / 16);
        t1_col <= (px mod 16) / 2;
        t1_lin <= py / 2;
      end if;

      -- linha 2 de texto (escala 4), depende do estado
      case estado is
        when INICIO | SELECAO => l2 := T2S'length;
        when PAUSADO          => l2 := T2P'length;
        when ESGOTADO | FIM   => l2 := T2E'length;
        when others           => l2 := 0;
      end case;
      t2_in <= '0'; t2_cod <= C_ESP; t2_lin <= 0; t2_col <= 0;
      if l2 > 0 and y >= Y2 and y < Y2 + 32 and x >= 400 - l2 * 16 and x < 400 + l2 * 16 then
        px := x - (400 - l2 * 16);  py := y - Y2;
        case estado is
          when INICIO | SELECAO => c2 := T2S(px / 32);
          when PAUSADO          => c2 := T2P(px / 32);
          when others           => c2 := T2E(px / 32);
        end case;
        t2_in  <= '1';
        t2_cod <= c2;
        t2_col <= (px mod 32) / 4;
        t2_lin <= py / 4;
      end if;

      -- caixa preta
      if x >= BX0 and x < BX1 and y >= BY0 and y < BY1 then caixa1 <= '1'; else caixa1 <= '0'; end if;

      -- digitos de 7 segmentos
      dig := 4;
      for k in 0 to 3 loop
        if x >= DX(k) and x < DX(k) + DW then dig := k; end if;
      end loop;
      seg_aceso1 <= '0'; seg_fundo1 <= '0';
      if dig < 4 and y >= DY and y < DY + DH then
        case dig is
          when 0      => valor := m1;
          when 1      => valor := m0;
          when 2      => valor := s1;
          when others => valor := s0;
        end case;
        rg  := regiao(x - DX(dig), y - DY);
        pad := seg7(valor);
        if rg < 7 then
          if pad(rg) = '1' then seg_aceso1 <= '1'; else seg_fundo1 <= '1'; end if;
        end if;
      end if;
      -- dois-pontos (sempre "aceso")
      if x >= CX0 and x < CX1 and ((y >= CA0 and y < CA1) or (y >= CB0 and y < CB1)) then
        seg_aceso1 <= '1';
      end if;

      -- cor e piscar
      if (alerta = '1' and (estado = CONTANDO or estado = PAUSADO)) or
         estado = ESGOTADO or estado = FIM then
        vermelho1 <= '1';
      else
        vermelho1 <= '0';
      end if;
      if (estado = ESGOTADO or estado = FIM) and pisca = '0' then
        mostra1 <= '0';
      else
        mostra1 <= '1';
      end if;
    end if;
  end process;

  ---------------------------------------------------------------------------
  -- Estagio 2: consulta a fonte e escolhe a cor final
  ---------------------------------------------------------------------------
  est2: process (clk, rst)
    variable lin1, lin2 : std_logic_vector(7 downto 0);
    variable r, g       : std_logic_vector(2 downto 0);
    variable b          : std_logic_vector(1 downto 0);
  begin
    if rst = '1' then
      vga_r <= "000"; vga_g <= "000"; vga_b <= "00"; hsync <= '0'; vsync <= '0';
    elsif rising_edge(clk) then
      hsync <= hs1;
      vsync <= vs1;
      lin1 := fonte(t1_cod, t1_lin);
      lin2 := fonte(t2_cod, t2_lin);

      -- fundo salmao
      r := "111"; g := "110"; b := "10";
      if moldura1 = '1' then
        r := "000"; g := "011"; b := "01";                    -- moldura
      elsif caixa1 = '1' then
        r := "000"; g := "000"; b := "00";                    -- caixa preta
        if seg_aceso1 = '1' and mostra1 = '1' then
          if vermelho1 = '1' then
            r := "111"; g := "000"; b := "00";                -- vermelho
          else
            r := "101"; g := "111"; b := "11";                -- azul claro
          end if;
        elsif seg_aceso1 = '1' or seg_fundo1 = '1' then
          r := "001"; g := "001"; b := "01";                  -- segmento apagado
        end if;
      elsif (t1_in = '1' and lin1(7 - t1_col) = '1') or
            (t2_in = '1' and lin2(7 - t2_col) = '1') then
        r := "000"; g := "000"; b := "00";                    -- texto preto
      end if;

      if on1 = '1' then
        vga_r <= r; vga_g <= g; vga_b <= b;
      else
        vga_r <= "000"; vga_g <= "000"; vga_b <= "00";        -- fora da area visivel: preto
      end if;
    end if;
  end process;
end rtl;
