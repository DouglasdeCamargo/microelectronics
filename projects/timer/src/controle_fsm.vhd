----------------------------------------------------------------------------------
-- controle_fsm.vhd
-- Maquina de estados que comanda o timer (modelo de 2 processos).
--
--   INICIO   : mensagens iniciais rolando; espera sel_tempo
--   SELECAO  : cada sel_tempo troca o tempo (10,15,20,30,40,50,60); espera iniciar
--   CONTANDO : contagem regressiva; pausar -> PAUSADO; chegou a 00:00 -> ESGOTADO
--   PAUSADO  : contagem congelada; pausar -> CONTANDO
--   ESGOTADO : "TEMPO ESGOTADO" rolando uma vez nos displays -> FIM
--   FIM      : "00:00" piscando ate o reset
--
-- 6 estados -> codificacao binaria sequencial: ceil(log2 6) = 3 DFFs
--
-- Saidas: 'estado' e 'conta' dependem so do estado atual (Moore). 'carrega'
-- e um pulso de 1 ciclo gerado na transicao, quando chega o aperto de
-- sel_tempo (Mealy), para avancar a lista de tempos uma unica vez.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use work.pacote_timer.all;

entity controle_fsm is
  port (
    clk      : in  std_logic;
    rst      : in  std_logic;
    p_sel    : in  std_logic;   -- pulso do botao sel_tempo
    p_ini    : in  std_logic;   -- pulso do botao iniciar
    p_pau    : in  std_logic;   -- pulso do botao pausar
    zero     : in  std_logic;   -- contador chegou a 00:00
    fim_msg  : in  std_logic;   -- terminou o rolamento de "TEMPO ESGOTADO"
    estado   : out estado_t;    -- estado atual (usado por displays e VGA)
    carrega  : out std_logic;   -- carrega o proximo tempo da lista no contador
    conta    : out std_logic    -- habilita a contagem regressiva
  );
end controle_fsm;

architecture fsm of controle_fsm is
  signal atual, proximo : estado_t;

  attribute fsm_encoding : string;
  attribute fsm_encoding of atual : signal is "sequential";
begin

  -- Parte sequencial: registrador de estado
  seq: process (clk, rst)
  begin
    if rst = '1' then
      atual <= INICIO;
    elsif rising_edge(clk) then
      atual <= proximo;
    end if;
  end process;

  -- Parte combinacional: proximo estado e saidas
  comb: process (atual, p_sel, p_ini, p_pau, zero, fim_msg)
  begin
    proximo  <= atual;      -- valores padrao (evitam latch)
    carrega  <= '0';
    conta    <= '0';

    case atual is
      when INICIO =>
        if p_sel = '1' then
          carrega  <= '1';              -- primeiro valor da lista (10 min)
          proximo  <= SELECAO;
        end if;

      when SELECAO =>
        if p_sel = '1' then
          carrega <= '1';               -- proximo valor da lista
        elsif p_ini = '1' then
          proximo <= CONTANDO;
        end if;

      when CONTANDO =>
        conta <= '1';
        if zero = '1' then
          proximo <= ESGOTADO;
        elsif p_pau = '1' then
          proximo <= PAUSADO;
        end if;                         -- iniciar e sel_tempo nao tem acao aqui

      when PAUSADO =>
        if p_pau = '1' then
          proximo <= CONTANDO;
        end if;

      when ESGOTADO =>
        if fim_msg = '1' then
          proximo <= FIM;
        end if;

      when FIM =>
        null;                           -- so sai com reset
    end case;
  end process;

  estado <= atual;
end fsm;
