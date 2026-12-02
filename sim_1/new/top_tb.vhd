library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.r5_golden_pkg.all;

entity top_tb is
    generic (DEBOUNCE_CLOCK_ITERATIONS : positive := 32);
end top_tb;

architecture tb_arch of top_tb is
    constant NUM_IMAGES : natural := 16;
    constant CLK_PERIOD : time := 10 ns;
    constant INFERENCE_TIMEOUT : natural := 60000;
    signal clock : std_logic := '0';
    signal reset, start : std_logic := '0';
    signal valid, match : std_logic;
    signal number : std_logic_vector(3 downto 0);
    signal img_addr : std_logic_vector(7 downto 0) := (others => '0');
    signal finished : boolean := false;
begin
    u0 : entity work.top(structural)
        port map (clock => clock, reset => reset, start => start,
                  number => number, img_addr => img_addr, valid => valid, match => match);

    clock_process : process
    begin
        while not finished loop
            clock <= '0'; wait for CLK_PERIOD / 2;
            clock <= '1'; wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    stimulus : process
        variable predicted_digit : natural;
        procedure tick is
        begin
            wait until rising_edge(clock);
            wait for 1 ns; -- let registered outputs and delta cycles settle
        end procedure;
    begin
        reset <= '1';
        for i in 1 to 5 loop tick; end loop;
        reset <= '0';
        tick;

        for image_index in 0 to NUM_IMAGES - 1 loop
            report "Starting inference for image " & integer'image(image_index);
            img_addr <= std_logic_vector(to_unsigned(image_index, img_addr'length));
            for i in 1 to 3 loop tick; end loop;
            assert valid = '0' report "R5 FAIL: stale result before new inference" severity failure;
            start <= '1';
            for i in 1 to DEBOUNCE_CLOCK_ITERATIONS loop tick; end loop;
            start <= '0';
            -- Release the debouncer; results are latched by inference_handler.
            for i in 1 to DEBOUNCE_CLOCK_ITERATIONS loop tick; end loop;
            for i in 1 to INFERENCE_TIMEOUT loop
                exit when valid = '1';
                tick;
            end loop;
            assert valid = '1' report "R5 FAIL: inference timed out on image " & integer'image(image_index) severity failure;
            assert not is_x(number) report "R5 FAIL: unknown prediction" severity failure;
            predicted_digit := to_integer(unsigned(number));
            assert predicted_digit = GOLD_PRED(image_index)
                report "R5 FAIL: image " & integer'image(image_index) &
                       " predicted " & integer'image(predicted_digit) &
                       " expected " & integer'image(GOLD_PRED(image_index)) severity failure;
            report "R5 PASS: image " & integer'image(image_index) &
                   " predicted=" & integer'image(predicted_digit) &
                   " golden=" & integer'image(GOLD_PRED(image_index)) &
                   " true-label match=" & std_logic'image(match) severity note;
            -- Allow the R5 monitor to observe the latched result.
            for i in 1 to 2 loop tick; end loop;
        end loop;
        report "R5 PASS: 16/16 golden predictions" severity note;
        finished <= true;
        wait;
    end process;
end tb_arch;
