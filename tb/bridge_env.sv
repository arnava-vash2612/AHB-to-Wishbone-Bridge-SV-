class bridge_env;
    // Instances of all components
    bridge_generator  gen;
    bridge_driver     driv;
    bridge_monitor    mon;
    bridge_scoreboard scb;
    
    // The "Cables"
    mailbox #(bridge_transaction) gen2driv;
    mailbox #(bridge_transaction) gen2scb;
    mailbox #(bridge_transaction) mon2scb;
    
    virtual bridge_if vif;
    event ended;

    function new(virtual bridge_if vif);
        this.vif = vif;
        
        // Initialize Mailboxes
        gen2driv = new();
        gen2scb  = new();
        mon2scb  = new();
        
        // Instantiate Components and connect Mailboxes
        gen  = new(gen2driv, gen2scb, ended);
        driv = new(vif, gen2driv);
        mon  = new(vif, mon2scb);
        scb  = new(gen2scb, mon2scb);
    endfunction

    task pre_test();
        driv.reset();
    endtask

    task test();
        // fork/join_any runs all these tasks concurrently in parallel threads
        fork
            gen.main();
            driv.main();
            mon.main();
            scb.main();
        join_any
    endtask

    task post_test();
        wait(ended.triggered);
        #50; // Allow time for the final pipeline transaction to flush through
    endtask

    // Main execution sequence called by the Top-Level Testbench
    task run();
        pre_test();
        test();
        post_test();
        $display("[Environment] Simulation Complete.");
        $finish;
    endtask
endclass