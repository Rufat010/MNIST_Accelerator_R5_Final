-- SIMULATION ONLY: original top plus R5 monitor. Do not synthesize.
----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/12/2026 04:35:01 PM
-- Design Name: 
-- Module Name: top - structural
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.r5_golden_pkg.all;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity top is
    port (
        clock : in std_logic;
        reset : in std_logic;
        start : in std_logic;
        img_addr : in std_logic_vector(7 downto 0);
        number : out std_logic_vector(3 downto 0);
        valid : out std_logic;
        match : out std_logic
    );
end top;

architecture structural of top is
    signal start_db, start_pulse : std_logic;
    signal w1_addr1, w1_addr2 : std_logic_vector(15 downto 0);
    signal w2_addr1, w2_addr2 : std_logic_vector(9 downto 0);
    signal w1_1, w1_2, w2_1, w2_2: std_logic_vector(7 downto 0);
    signal b1_addr : std_logic_vector(5 downto 0);
    signal b2_addr : std_logic_vector(3 downto 0);
    signal b1, b2 : std_logic_vector(31 downto 0);
    signal img : std_logic_vector(783 downto 0);
    signal neuron_activation : integer range -2147483648 to 2147483647;
    signal relu_neuron_activation : std_logic_vector(15 downto 0);
    signal hidden_ram_a1, hidden_ram_a2 : std_logic_vector(5 downto 0);
    signal hidden_feature1, hidden_feature2 : std_logic_vector(15 downto 0);
    signal max_num, number_i : std_logic_vector(3 downto 0);
    signal valid_L1, valid_L2, res_valid, valid_i : std_logic;
    signal label_i : std_logic_vector(3 downto 0);
begin

    start_debouncer : entity work.db_fsm(arch)
        port map (
            clock => clock,
            reset => reset,
            sw => start,
            db => start_db
        );
            
    start_re : entity work.rising_edge_detector(arch)
        port map (
            clock => clock,
            reset => reset,
            sig_in => start_db,
            sig_rising_edge => start_pulse
        );
        
    pes : entity work.processing_elements(behavioral)
        port map (
            clock => clock,
            reset => reset,
            start_pulse => start_pulse,
            w1_1 => to_integer(signed(w1_1)),
            w1_2 => to_integer(signed(w1_2)),
            b1 => to_integer(signed(b1)),
            w2_1 => to_integer(signed(w2_1)),
            w2_2 => to_integer(signed(w2_2)),
            b2 => to_integer(signed(b2)),
            img => img,
            hidden_feature1 => hidden_feature1,
            hidden_feature2 => hidden_feature2,
            w1_addr1 => w1_addr1,
            w1_addr2 => w1_addr2,
            b1_addr => b1_addr,
            w2_addr1 => w2_addr1,
            w2_addr2 => w2_addr2,
            b2_addr => b2_addr,
            neuron_activation => neuron_activation,
            hidden_ram_a1 => hidden_ram_a1,
            hidden_ram_a2 => hidden_ram_a2,
            valid_L1 => valid_L1,
            valid_L2 => valid_L2,
            res_valid => res_valid
        );
        
    relu0 : entity work.relu(arch)
        port map (
            neuron_activation => neuron_activation,
            relu_neuron_activation => relu_neuron_activation
        );
        
    hidden_ram : entity work.ram(arch)
        port map (
            clock => clock,
            we1 => valid_L1,
            a1 => hidden_ram_a1,
            din1 => relu_neuron_activation,
            dout1 => hidden_feature1,
            a2 => hidden_ram_a2,
            dout2 => hidden_feature2
        );
        
    arg_max0 : entity work.arg_max(arch)
        port map (
            clock => clock,
            reset => reset,
            valid => valid_L2,
            start_pulse => start_pulse,
            din => neuron_activation,
            num_in => b2_addr,
            max_num => max_num
        );
        

    w1_rom : entity work.rom(depth_banked)
        generic map (
            ADDR_WIDTH => 16,
            DATA_WIDTH => 8,
            DEPTH => 50176,
            BRAM_DEPTH => 4096,
            MEM_FILE => "../imports/fpga_export/w1.mem"
        )
        port map (
            clock => clock,
            r1_addr => w1_addr1,
            r2_addr => w1_addr2,
            r1 => w1_1,
            r2 => w1_2
        );
        
    b1_rom : entity work.rom_sp(arch)
        generic map (
            ADDR_WIDTH => 6,
            DATA_WIDTH => 32,
            DEPTH => 64,
            READ_TYPE => "H",
            MEM_FILE => "../imports/fpga_export/b1.mem"
        )
        port map (
            clock => clock,
            ra => b1_addr,
            rout => b1
        );
    
    w2_rom : entity work.rom(arch)
        generic map (
            ADDR_WIDTH => 10,
            DATA_WIDTH => 8,
            DEPTH => 640,
            BRAM_DEPTH => 4096,
            MEM_FILE => "../imports/fpga_export/w2.mem"
        )
        port map (
            clock => clock,
            r1_addr => w2_addr1,
            r2_addr => w2_addr2,
            r1 => w2_1,
            r2 => w2_2
        );
        
    b2_rom : entity work.rom_sp(arch)
        generic map (
            ADDR_WIDTH => 4,
            DATA_WIDTH => 32,
            DEPTH => 10,
            READ_TYPE => "H",
            MEM_FILE => "../imports/fpga_export/b2.mem"
        )
        port map (
            clock => clock,
            ra => b2_addr,
            rout => b2
        );
        
    image_rom : entity work.rom_sp(width_banked)
        generic map (
            ADDR_WIDTH => 8,
            DATA_WIDTH => 784,
            DEPTH => 256,
            READ_TYPE => "B",
            MEM_FILE => "../imports/sim_data/images_784.mem"
        )
        port map (
            clock => clock,
            ra => img_addr,
            rout => img
        );
        
    labels_rom : entity work.rom_sp(arch)
        generic map (
            ADDR_WIDTH => 8,
            DATA_WIDTH => 4,
            DEPTH => 256,
            READ_TYPE => "D",
            MEM_FILE => "../imports/sim_data/labels.mem"
        )
        port map (
            clock => clock,
            ra => img_addr,
            rout => label_i
        );
        
        results : entity work.inference_handler(arch)
        port map (
            clock => clock,
            reset => reset,
            start => start_pulse,
            image_addr => img_addr,
            number_in => max_num,
            valid_in => res_valid,
            number => number_i,
            valid => valid_i
        );
        
        match <= '1' when valid_i='1' and number_i=label_i else '0';
        valid <= valid_i;
        number <= number_i;


    -- R5 simulation-only monitor: sample exactly when RAM/argmax consumes data.
    r5_monitor : process(clock)
        variable active : boolean := false;
        variable image_index : natural := 0;
        variable h_count, z_count : natural := 0;
        variable cycles : natural := 0;
        variable index_i, value_i : integer;
    begin
        if rising_edge(clock) then
            if reset = '1' then
                active := false;
                h_count := 0;
                z_count := 0;
                cycles := 0;
            elsif start_pulse = '1' then
                assert not active report "R5 FAIL: overlapping inferences" severity failure;
                active := true;
                image_index := to_integer(unsigned(img_addr));
                h_count := 0;
                z_count := 0;
                cycles := 0;
            elsif active then
                cycles := cycles + 1;
                if image_index = 0 then
                    if valid_L1 = '1' then
                        assert not is_x(hidden_ram_a1) and not is_x(relu_neuron_activation)
                            report "R5 FAIL: unknown hidden write" severity failure;
                        index_i := to_integer(unsigned(hidden_ram_a1));
                        value_i := to_integer(unsigned(relu_neuron_activation));
                        assert h_count < 64 and index_i = h_count
                            report "R5 FAIL: unexpected hidden index " & integer'image(index_i) severity failure;
                        assert value_i = GOLD_H(index_i)
                            report "R5 FAIL: hidden[" & integer'image(index_i) & "] got " & integer'image(value_i) &
                                   " expected " & integer'image(GOLD_H(index_i)) severity failure;
                        h_count := h_count + 1;
                    end if;
                    if valid_L2 = '1' then
                        assert not is_x(b2_addr) report "R5 FAIL: unknown logit index" severity failure;
                        index_i := to_integer(unsigned(b2_addr));
                        value_i := neuron_activation;
                        assert z_count < 10 and index_i = z_count
                            report "R5 FAIL: unexpected logit index " & integer'image(index_i) severity failure;
                        assert value_i = GOLD_Z(index_i)
                            report "R5 FAIL: logit[" & integer'image(index_i) & "] got " & integer'image(value_i) &
                                   " expected " & integer'image(GOLD_Z(index_i)) severity failure;
                        z_count := z_count + 1;
                    end if;
                end if;
                if valid_i = '1' then
                    if image_index = 0 then
                        assert h_count = 64 and z_count = 10
                            report "R5 FAIL: incomplete intermediate comparisons" severity failure;
                        report "R5 PASS: image 0 hidden values 64/64 and logits 10/10" severity note;
                    end if;
                    report "R5 LATENCY: image " & integer'image(image_index) &
                           " start-to-output cycles = " & integer'image(cycles-1) severity note;
                    active := false;
                end if;
            end if;
        end if;
    end process;

end structural;
