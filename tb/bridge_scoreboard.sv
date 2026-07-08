class bridge_scoreboard;
    mailbox #(bridge_transaction) gen2scb; // Expected
    mailbox #(bridge_transaction) mon2scb; // Actual

    function new(mailbox #(bridge_transaction) gen2scb, mailbox #(bridge_transaction) mon2scb);
        this.gen2scb = gen2scb;
        this.mon2scb = mon2scb;
    endfunction

    task main();
        bridge_transaction exp_trans, act_trans;
        forever begin
            gen2scb.get(exp_trans);
            mon2scb.get(act_trans);
            
            if (exp_trans.haddr == act_trans.haddr && exp_trans.hwrite == act_trans.hwrite) begin
                if (exp_trans.hwrite && (exp_trans.hwdata == act_trans.hwdata)) begin
                    $display("[Scoreboard] PASS: Write to Addr 0x%0h with Data 0x%0h matches.", exp_trans.haddr, exp_trans.hwdata);
                end else if (!exp_trans.hwrite) begin
                    $display("[Scoreboard] PASS: Read from Addr 0x%0h correctly translated.", exp_trans.haddr);
                end else begin
                    $error("[Scoreboard] FAIL: Data mismatch! Expected 0x%0h, Got 0x%0h", exp_trans.hwdata, act_trans.hwdata);
                end
            end else begin
                $error("[Scoreboard] FAIL: Address or Control mismatch!");
            end
        end
    endtask
endclass