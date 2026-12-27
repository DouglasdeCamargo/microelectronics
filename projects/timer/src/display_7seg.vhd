----------------------------------------------------------------------------------
-- display_7seg.vhd
-- Multiplexacao dos 4 displays de 7 segmentos da Nexys 2 (anodo comum):
-- segmentos e anodos sao ATIVOS EM '0'. Cada display fica aceso 1/4 do tempo,
-- trocando a cada 2^N_REF ciclos (~1,3 ms a 50 MHz com N_REF = 16).
-- seg(6..0) = g f e d c b a
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.pacote_timer.all;

entity display_7seg is
  generic ( N_REF : integer := 16 );
  port (
    clk    : in  std_logic;
    rst    : in  std_logic;
    d3, d2, d1, d0 : in cod_t;
    ponto  : in  std_logic_vector(3 downto 0);
    apaga  : in  std_logic;
    seg    : out std_logic_vector(6 downto 0);
    dp     : out std_logic;
    an     : out std_logic_vector(3 downto 0)
  );
end display_7seg;

architecture rtl of display_7seg is
  signal ref : unsigned(N_REF + 1 downto 0);
  signal sel : unsigned(1 downto 0);
  signal c   : cod_t;
  signal an_i: std_logic_vector(3 downto 0);
begin
  process (clk, rst)
  begin
    if rst = '1' then
      ref <= (others => '0');
    elsif rising_edge(clk) then
      ref <= ref + 1;
    end if;
  end process;

  sel <= ref(N_REF + 1 downto N_REF);

  -- Display da vez: escolhe o caractere e o anodo
  process (sel, d0, d1, d2, d3)
  begin
    case sel is
      when "00"   => c <= d0; an_i <= "1110";      -- direita
      when "01"   => c <= d1; an_i <= "1101";
      when "10"   => c <= d2; an_i <= "1011";
      when others => c <= d3; an_i <= "0111";      -- esquerda
    end case;
  end process;

  process (sel, c, an_i, ponto, apaga)
  begin
    if apaga = '1' then
      an  <= "1111";
      seg <= "1111111";
      dp  <= '1';
    else
      an  <= an_i;
      seg <= not seg7(c);                          -- ativo em '0'
      dp  <= not ponto(to_integer(sel));
    end if;
  end process;
end rtl;
