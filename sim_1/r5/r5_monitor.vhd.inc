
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
