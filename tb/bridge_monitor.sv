class bridge_monitor;
    virtual bridge_if vif;
    mailbox #(bridge_transaction) mon2scb;

    function new(virtual bridge_if vif, mailbox #(bridge_transaction) mon2scb);
        this.vif = vif;
        this.mon2scb = mon2scb;
    endfunction

    task main();
        forever begin
            bridge_transaction trans = new();
            
            // Wait for a valid Wishbone transaction to complete
            wait(vif.CYC_O && vif.STB_O && vif.ACK_I);
            
            // Capture the translated data the bridge pushed out to Wishbone
            trans.haddr  = vif.ADR_O;
            trans.hwrite = vif.WE_O;
            
            if (vif.WE_O) begin
                trans.hwdata = vif.DAT_O;
            end
            
            // Send the observed "actual" data to the Scoreboard
            mon2scb.put(trans);
            
            // Wait for cycle to de-assert to avoid double-sampling
            wait(!vif.CYC_O); 
        end
    endtask
endclass