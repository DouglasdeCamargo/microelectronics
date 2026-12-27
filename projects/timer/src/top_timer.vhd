----------------------------------------------------------------------------------
-- top_timer.vhd  -  Projeto Aplicativo: Timer (Nexys 2, clock 50 MHz no pino B8)
--
-- Entradas (botoes)  : btn_rst (BTN3), btn_sel (BTN0), btn_ini (BTN1), btn_pau (BTN2)
-- Saidas             : 4 displays de 7 segmentos, LEDs LD0..LD3 e VGA 800x600
--
-- Hierarquia (modelagem estrutural):
--   sincroniza_reset -> rst interno
--   3 x debounce     -> pulsos p_sel, p_ini, p_pau
--   base_tempo       -> tick_1s (pausavel), tick_rol, pisca
--   controle_fsm     -> estado (6 estados)
--   contador_regressivo -> MM:SS em BCD, zero, alerta
--   conteudo_7seg + display_7seg -> displays
--   led_alerta       -> LED piscando nos 2 ultimos minutos
--   vga_sync + vga_render -> monitor
--
-- Os generics existem para a simulacao rodar rapido (tempos reduzidos);
-- na placa, use os valores padrao.
----------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use work.pacote_timer.all;

entity top_timer is
  generic (
    CICLOS_SEG : integer := 50_000_000;   -- 1 s
    T_ROL      : integer := 15_000_000;   -- 0,3 s por letra no rolamento
    N_DEB      : integer := 500_000;      -- 10 ms de debounce
    N_REF      : integer := 16            -- multiplexacao dos displays
  );
  port (
    clk     : in  std_logic;
    btn_rst : in  std_logic;
    btn_sel : in  std_logic;
    btn_ini : in  std_logic;
    btn_pau : in  std_logic;
    seg     : out std_logic_vector(6 downto 0);
    dp      : out std_logic;
    an      : out std_logic_vector(3 downto 0);
    led     : out std_logic_vector(3 downto 0);
    vga_r   : out std_logic_vector(2 downto 0);
    vga_g   : out std_logic_vector(2 downto 0);
    vga_b   : out std_logic_vector(1 downto 0);
    hsync   : out std_logic;
    vsync   : out std_logic
  );
end top_timer;

architecture estrutural of top_timer is

  component sincroniza_reset
    port ( clk     : in  std_logic;
           btn_rst : in  std_logic;
           rst     : out std_logic );
  end component;

  component debounce
    generic ( N_EST : integer );
    port ( clk   : in  std_logic;
           rst   : in  std_logic;
           btn   : in  std_logic;
           pulso : out std_logic );
  end component;

  component base_tempo
    generic ( CICLOS_SEG : integer;
              T_ROL      : integer );
    port ( clk      : in  std_logic;
           rst      : in  std_logic;
           en_seg   : in  std_logic;
           tick_1s  : out std_logic;
           tick_rol : out std_logic;
           pisca    : out std_logic );
  end component;

  component controle_fsm
    port ( clk     : in  std_logic;
           rst     : in  std_logic;
           p_sel   : in  std_logic;
           p_ini   : in  std_logic;
           p_pau   : in  std_logic;
           zero    : in  std_logic;
           fim_msg : in  std_logic;
           estado  : out estado_t;
           carrega : out std_logic;
           conta   : out std_logic );
  end component;

  component contador_regressivo
    port ( clk     : in  std_logic;
           rst     : in  std_logic;
           carrega : in  std_logic;
           dec     : in  std_logic;
           m1, m0  : out bcd_t;
           s1, s0  : out bcd_t;
           zero    : out std_logic;
           alerta  : out std_logic );
  end component;

  component conteudo_7seg
    port ( clk            : in  std_logic;
           rst            : in  std_logic;
           estado         : in  estado_t;
           tick_rol       : in  std_logic;
           pisca          : in  std_logic;
           m1, m0         : in  bcd_t;
           s1, s0         : in  bcd_t;
           d3, d2, d1, d0 : out cod_t;
           ponto          : out std_logic_vector(3 downto 0);
           apaga          : out std_logic;
           fim_msg        : out std_logic );
  end component;

  component display_7seg
    generic ( N_REF : integer );
    port ( clk            : in  std_logic;
           rst            : in  std_logic;
           d3, d2, d1, d0 : in  cod_t;
           ponto          : in  std_logic_vector(3 downto 0);
           apaga          : in  std_logic;
           seg            : out std_logic_vector(6 downto 0);
           dp             : out std_logic;
           an             : out std_logic_vector(3 downto 0) );
  end component;

  component led_alerta
    port ( clk     : in  std_logic;
           rst     : in  std_logic;
           estado  : in  estado_t;
           alerta  : in  std_logic;
           tick_1s : in  std_logic;
           led     : out std_logic );
  end component;

  component vga_sync
    port ( clk      : in  std_logic;
           rst      : in  std_logic;
           x        : out integer range 0 to 1039;
           y        : out integer range 0 to 665;
           video_on : out std_logic;
           hsync    : out std_logic;
           vsync    : out std_logic );
  end component;

  component vga_render
    port ( clk      : in  std_logic;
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
           vsync    : out std_logic );
  end component;

  signal rst                      : std_logic;
  signal p_sel, p_ini, p_pau      : std_logic;
  signal tick_1s, tick_rol, pisca : std_logic;
  signal estado                   : estado_t;
  signal carrega, conta           : std_logic;
  signal m1, m0, s1, s0           : bcd_t;
  signal zero, alerta             : std_logic;
  signal d3, d2, d1, d0           : cod_t;
  signal ponto                    : std_logic_vector(3 downto 0);
  signal apaga, fim_msg           : std_logic;
  signal led_al                   : std_logic;
  signal x                        : integer range 0 to 1039;
  signal y                        : integer range 0 to 665;
  signal video_on, hs0, vs0       : std_logic;
begin

  u_rst: sincroniza_reset
    port map (clk => clk, btn_rst => btn_rst, rst => rst);

  u_db_sel: debounce generic map (N_EST => N_DEB)
    port map (clk => clk, rst => rst, btn => btn_sel, pulso => p_sel);
  u_db_ini: debounce generic map (N_EST => N_DEB)
    port map (clk => clk, rst => rst, btn => btn_ini, pulso => p_ini);
  u_db_pau: debounce generic map (N_EST => N_DEB)
    port map (clk => clk, rst => rst, btn => btn_pau, pulso => p_pau);

  u_tempo: base_tempo
    generic map (CICLOS_SEG => CICLOS_SEG, T_ROL => T_ROL)
    port map (clk => clk, rst => rst, en_seg => conta,
              tick_1s => tick_1s, tick_rol => tick_rol, pisca => pisca);

  u_fsm: controle_fsm
    port map (clk => clk, rst => rst, p_sel => p_sel, p_ini => p_ini, p_pau => p_pau,
              zero => zero, fim_msg => fim_msg, estado => estado,
              carrega => carrega, conta => conta);

  u_cont: contador_regressivo
    port map (clk => clk, rst => rst, carrega => carrega,
              dec => tick_1s, m1 => m1, m0 => m0, s1 => s1, s0 => s0,
              zero => zero, alerta => alerta);

  u_cont7: conteudo_7seg
    port map (clk => clk, rst => rst, estado => estado, tick_rol => tick_rol, pisca => pisca,
              m1 => m1, m0 => m0, s1 => s1, s0 => s0,
              d3 => d3, d2 => d2, d1 => d1, d0 => d0,
              ponto => ponto, apaga => apaga, fim_msg => fim_msg);

  u_disp: display_7seg generic map (N_REF => N_REF)
    port map (clk => clk, rst => rst, d3 => d3, d2 => d2, d1 => d1, d0 => d0,
              ponto => ponto, apaga => apaga, seg => seg, dp => dp, an => an);

  u_led: led_alerta
    port map (clk => clk, rst => rst, estado => estado, alerta => alerta,
              tick_1s => tick_1s, led => led_al);

  u_sync: vga_sync
    port map (clk => clk, rst => rst, x => x, y => y, video_on => video_on,
              hsync => hs0, vsync => vs0);

  u_vga: vga_render
    port map (clk => clk, rst => rst, x => x, y => y, video_on => video_on,
              hs_in => hs0, vs_in => vs0, estado => estado,
              m1 => m1, m0 => m0, s1 => s1, s0 => s0, alerta => alerta, pisca => pisca,
              vga_r => vga_r, vga_g => vga_g, vga_b => vga_b, hsync => hsync, vsync => vsync);

  -- LEDs LD0..LD3 (mesmos pinos nas versoes 500K e 1200K da Nexys 2)
  --   LD0 : pisca a cada 1 s nos 2 ultimos minutos
  --   LD1 : contagem pausada
  --   LD2 : contagem em andamento
  --   LD3 : tempo esgotado
  leds: process (estado, led_al)
  begin
    led <= "000" & led_al;
    case estado is
      when CONTANDO       => led(2) <= '1';
      when PAUSADO        => led(1) <= '1';
      when ESGOTADO | FIM => led(3) <= '1';
      when others         => null;
    end case;
  end process;

end estrutural;
