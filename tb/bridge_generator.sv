class bridge_generator;
    bridge_transaction trans;
    mailbox #(bridge_transaction) gen2driv;
    mailbox #(bridge_transaction) gen2scb; // NEW: Mailbox to Scoreboard
    event ended;
    
    int repeat_count = 5;

    function new(mailbox #(bridge_transaction) gen2driv, mailbox #(bridge_transaction) gen2scb, event ended);
        this.gen2driv = gen2driv;
        this.gen2scb  = gen2scb;
        this.ended    = ended;
    endfunction

    task main();
        for (int i = 0; i < repeat_count; i++) begin
            trans = new();
            if (!trans.randomize()) $fatal("Gen: Randomization failed");
            
            gen2driv.put(trans); // Send to Driver (to put on bus)
            gen2scb.put(trans);  // Send to Scoreboard (as the 'golden' reference)
            
            trans.display("Generator");
        end
        -> ended;
    endtask
endclass