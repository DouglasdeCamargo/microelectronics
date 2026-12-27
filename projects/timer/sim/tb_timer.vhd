----------------------------------------------------------------------------------
-- tb_timer.vhd  -  Testbench do sistema completo (top_timer)
--
-- Tempos reduzidos pelos generics para a simulacao ser rapida:
--   1 "segundo" = 2048 ciclos (~41 us), rolamento a cada 64 ciclos,
--   debounce de 4 ciclos, display multiplexado a cada 4 ciclos.
--
-- O testbench "le" os displays como uma pessoa leria: decodifica seg/an
-- e monta o texto dos 4 displays. Cada mudanca e gravada em
-- log_displays.txt e os pontos importantes sao conferidos com assert.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;
use work.pacote_timer.all;

entity tb_timer is
end tb_timer;

architecture sim of tb_timer is
  constant T    : time    := 20 ns;          -- 50 MHz
  constant SEG1 : integer := 2048;           -- ciclos por "segundo"
  constant S    : time    := SEG1 * T;       -- 1 segundo simulado

  signal clk : std_logic := '0';
  signal btn_rst, btn_sel, btn_ini, btn_pau : std_logic := '0';
  signal seg   : std_logic_vector(6 downto 0);
  signal dp    : std_logic;
  signal an    : std_logic_vector(3 downto 0);
  signal led   : std_logic_vector(3 downto 0);
  signal vga_r, vga_g : std_logic_vector(2 downto 0);
  signal vga_b : std_logic_vector(1 downto 0);
  signal hsync, vsync : std_logic;

  signal texto : string(1 to 4) := "    ";     -- o que esta nos displays
  signal fim_sim : boolean := false;

  -- converte o padrao de segmentos (ativo em '0') no caractere
  function decodifica (sg : std_logic_vector(6 downto 0)) return character is
    constant CH : string := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ -:";
  begin
    if sg = "1111111" then return ' '; end if;
    for c in 0 to 37 loop
      if seg7(c) = not sg then return CH(c + 1); end if;
    end loop;
    return '?';
  end function;
begin

  uut: entity work.top_timer
    generic map (CICLOS_SEG => SEG1, T_ROL => 64, N_DEB => 4, N_REF => 2)
    port map (clk => clk, btn_rst => btn_rst, btn_sel => btn_sel, btn_ini => btn_ini,
              btn_pau => btn_pau, seg => seg, dp => dp, an => an, led => led,
              vga_r => vga_r, vga_g => vga_g, vga_b => vga_b, hsync => hsync, vsync => vsync);

  relogio: process
  begin
    if fim_sim then
      wait;
    end if;
    clk <= '0'; wait for T/2;
    clk <= '1'; wait for T/2;
  end process;

  -- seguranca: encerra a simulacao se algo travar
  watchdog: process
  begin
    wait for 60 ms;
    assert fim_sim report "FALHOU: tempo limite da simulacao" severity failure;
    wait;
  end process;

  ---------------------------------------------------------------------------
  -- Leitor dos displays: guarda o caractere de cada anodo e, a cada
  -- varredura completa, atualiza "texto"
  ---------------------------------------------------------------------------
  leitor: process (clk)
    variable buf    : string(1 to 4) := "    ";
    variable an_ant : std_logic_vector(3 downto 0) := "1111";
    variable apagado: integer := 0;
  begin
    if rising_edge(clk) then
      -- varredura terminou (voltou ao display da direita): publica o texto
      if an = "1110" and an_ant = "0111" then
        texto <= buf;
      end if;
      case an is
        when "0111" => buf(1) := decodifica(seg);
        when "1011" => buf(2) := decodifica(seg);
        when "1101" => buf(3) := decodifica(seg);
        when "1110" => buf(4) := decodifica(seg);
        when others => null;
      end case;
      -- displays todos apagados por uma varredura inteira
      if an = "1111" then
        apagado := apagado + 1;
        if apagado = 16 then texto <= "    "; buf := "    "; end if;
      else
        apagado := 0;
      end if;
      an_ant := an;
    end if;
  end process;

  -- grava cada mudanca no arquivo de log
  registra: process (texto, led)
    file f : text open write_mode is "log_displays.txt";
    variable l : line;
  begin
    write(l, now / 1 us, right, 8);
    write(l, string'(" us | "));
    write(l, texto);
    write(l, string'(" | led3..0 = "));
    for i in 3 downto 0 loop
      write(l, std_logic'image(led(i))(2));
    end loop;
    writeline(f, l);
  end process;

  ---------------------------------------------------------------------------
  -- Estimulos
  ---------------------------------------------------------------------------
  estimulos: process
    procedure aperta (signal b : out std_logic) is
    begin
      b <= '1'; wait for 10 * T;
      b <= '0'; wait for 30 * T;
    end procedure;

    procedure aperta_com_repique (signal b : out std_logic) is
    begin
      b <= '1'; wait for 1 * T; b <= '0'; wait for 2 * T;   -- repique
      b <= '1'; wait for 1 * T; b <= '0'; wait for 1 * T;   -- repique
      b <= '1'; wait for 12 * T;                            -- pressionado
      b <= '0'; wait for 1 * T; b <= '1'; wait for 1 * T;   -- repique ao soltar
      b <= '0'; wait for 30 * T;
    end procedure;

    procedure confere (esperado : string; msg : string) is
    begin
      wait for 40 * T;                      -- deixa o leitor atualizar
      assert texto = esperado
        report "FALHOU: " & msg & " | esperado " & esperado & " | lido " & texto
        severity error;
      report "OK: " & msg & " -> displays = " & texto;
    end procedure;
  begin
    -- 1) Reset e mensagem inicial rolando
    btn_rst <= '1'; wait for 10 * T; btn_rst <= '0';
    wait for 4000 * T;                                      -- mensagem inicial rolando
    aperta(btn_ini);                                        -- iniciar sem tempo: ignorado
    aperta(btn_pau);                                        -- pausar sem tempo: ignorado
    wait for 2000 * T;
    assert led = "0000" report "FALHOU: estado mudou sem selecao" severity error;
    report "OK: iniciar/pausar antes de selecionar ignorados -> displays = " & texto;

    -- 2) Selecao do tempo: percorre toda a lista e volta ao inicio
    aperta_com_repique(btn_sel);  confere("1000", "1o aperto (com repique) = 10 min");
    aperta(btn_sel);              confere("1500", "2o aperto = 15 min");
    aperta(btn_sel);              confere("2000", "3o aperto = 20 min");
    aperta(btn_sel);              confere("3000", "4o aperto = 30 min");
    aperta(btn_sel);              confere("4000", "5o aperto = 40 min");
    aperta(btn_sel);              confere("5000", "6o aperto = 50 min");
    aperta(btn_sel);              confere("6000", "7o aperto = 60 min");
    aperta(btn_sel);              confere("1000", "8o aperto volta para 10 min");

    -- 3) Inicia a contagem
    aperta(btn_ini);
    wait for 3 * S;
    confere("0957", "apos ~3 s de contagem");

    -- 4) sel_tempo e iniciar nao tem acao durante a contagem
    aperta(btn_sel); aperta(btn_ini);
    confere("0957", "sel_tempo e iniciar ignorados na contagem");

    -- 5) Pausa e retomada
    aperta(btn_pau);
    wait for 10 * S;
    confere("0957", "pausado por 10 s: valor congelado");
    assert led(1) = '1' report "FALHOU: LED de pausa apagado" severity error;
    aperta(btn_pau);
    wait for 2 * S;
    confere("0955", "retomado: contagem continua de onde parou");

    -- 6) Ultimos 2 minutos: LED0 pisca a cada 1 s
    wait until texto = "0200";
    report "Chegou a 02:00 em " & time'image(now);
    wait for 3 * S + S / 2;
    confere("0157", "alerta: 01:57");

    -- 7) Pausa durante o alerta
    aperta(btn_pau); wait for 5 * S;
    confere("0157", "pausa no alerta");
    aperta(btn_pau);

    -- 8) Fim da contagem: LED3 acende quando o contador chega a 00:00
    if led(3) /= '1' then wait until led(3) = '1'; end if;
    report "00:00 alcancado em " & time'image(now) & " -> rolando TEMPO ESGOTADO";
    wait for 12 * 64 * T;
    report "Rolamento em andamento: " & texto;
    wait for 12 * 64 * T;                                   -- termina o rolamento
    wait for 3 * S;                                         -- 0000 piscando

    -- 9) Reset volta ao inicio
    btn_rst <= '1'; wait for 10 * T; btn_rst <= '0';
    wait for 200 * T;
    assert led = "0000" report "FALHOU: LEDs nao zeraram" severity error;
    report "Apos reset: " & texto;

    -- 10) Nova contagem de 15 min e reset no meio
    aperta(btn_sel); aperta(btn_sel); confere("1500", "nova selecao: 15 min");
    aperta(btn_ini); wait for 5 * S;
    confere("1455", "15:00 - 5 s");
    btn_rst <= '1'; wait for 10 * T; btn_rst <= '0';
    wait for 300 * T;
    report "Reset no meio da contagem -> displays: " & texto;

    report "FIM DA SIMULACAO";
    fim_sim <= true;
    wait;
  end process;
end sim;
