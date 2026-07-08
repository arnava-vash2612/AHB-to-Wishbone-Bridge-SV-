`timescale 1ns/1ps

module tb_ahb2wb;

    // --- System Parameters ---
    parameter ADDR_WIDTH = 32;
    parameter DATA_WIDTH = 32;

    // --- Global Clock & Reset ---
    logic HCLK;
    logic HRESETn;

    // Clock Generation (100MHz)
    initial begin
        HCLK = 0;
        forever #5 HCLK = ~HCLK; 
    end

    // Reset Generation
    initial begin
        HRESETn = 0;
        #20 HRESETn = 1;
    end

    // --- Instantiate the Interface ---
    bridge_if vif(HCLK, HRESETn);

    // --- Instantiate the DUT (Bridge) ---
    ahb2wb_bridge #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) dut (
        .HCLK(vif.HCLK),
        .HRESETn(vif.HRESETn),
        
        // AHB Connections
        .HSEL(vif.HSEL),
        .HADDR(vif.HADDR),
        .HWDATA(vif.HWDATA),
        .HWRITE(vif.HWRITE),
        .HSIZE(vif.HSIZE),
        .HTRANS(vif.HTRANS),
        .HREADYOUT(vif.HREADYOUT),
        .HRDATA(vif.HRDATA),
        .HRESP(vif.HRESP),
        
        // Wishbone Connections
        .CYC_O(vif.CYC_O),
        .STB_O(vif.STB_O),
        .WE_O(vif.WE_O),
        .ADR_O(vif.ADR_O),
        .DAT_O(vif.DAT_O),
        .SEL_O(vif.SEL_O),
        .DAT_I(vif.DAT_I),
        .ACK_I(vif.ACK_I),
        .ERR_I(vif.ERR_I)
    );

    // --- Instantiate the Dummy Wishbone Slave ---
    // (Assuming your slave uses standard naming conventions)
    wb_dummy_slave #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) slave (
        .clk_i(vif.HCLK),
        .rst_ni(vif.HRESETn),
        .cyc_i(vif.CYC_O),
        .stb_i(vif.STB_O),
        .we_i(vif.WE_O),
        .adr_i(vif.ADR_O),
        .dat_i(vif.DAT_O),
        .sel_i(vif.SEL_O),
        .dat_o(vif.DAT_I),
        .ack_o(vif.ACK_I),
        .err_o(vif.ERR_I)
    );

    // --- Execute the Environment ---
    bridge_env env;

    initial begin
        // Link the virtual interface to the environment
        env = new(vif);
        
        // Run the main test sequence
        env.run();
    end

    // --- Waveform Dumping for EDA Playground ---
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_ahb2wb);
    end

endmodule