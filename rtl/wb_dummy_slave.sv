`timescale 1ns/1ps

module wb_dummy_slave #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32,
    parameter WAIT_STATES = 2 // Configurable wait states to test AHB stalling
)(
    input  logic                      clk_i,
    input  logic                      rst_ni,
    
    // --- Wishbone Inputs (From Bridge) ---
    input  logic                      cyc_i,
    input  logic                      stb_i,
    input  logic                      we_i,
    input  logic [ADDR_WIDTH-1:0]     adr_i,
    input  logic [DATA_WIDTH-1:0]     dat_i,
    input  logic [(DATA_WIDTH/8)-1:0] sel_i,
    
    // --- Wishbone Outputs (To Bridge) ---
    output logic [DATA_WIDTH-1:0]     dat_o,
    output logic                      ack_o,
    output logic                      err_o
);

    // Internal wait state counter
    logic [3:0] wait_cnt;
    
    // Simulated memory (a single register to hold the last written value for testing)
    logic [DATA_WIDTH-1:0] mem_reg;

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            // Zero-initialization
            ack_o    <= 1'b0;
            err_o    <= 1'b0;
            dat_o    <= '0;
            wait_cnt <= '0;
            mem_reg  <= '0;
        end else begin
            // Default de-assertion
            ack_o <= 1'b0;
            err_o <= 1'b0;
            
            // Detect a valid Wishbone transfer request
            if (cyc_i && stb_i && !ack_o) begin
                
                // Process Wait States
                if (wait_cnt < WAIT_STATES) begin
                    wait_cnt <= wait_cnt + 1;
                end else begin
                    // Wait states complete, acknowledge the transfer
                    ack_o <= 1'b1;
                    wait_cnt <= '0; 
                    
                    if (we_i) begin
                        // Handle Write
                        mem_reg <= dat_i;
                        $display("[WB Slave] Time: %0t | WRITE to Addr: 0x%0h | Data: 0x%0h", $time, adr_i, dat_i);
                    end else begin
                        // Handle Read
                        dat_o <= mem_reg;
                        $display("[WB Slave] Time: %0t | READ from Addr: 0x%0h | Data: 0x%0h", $time, adr_i, mem_reg);
                    end
                end
            end else begin
                // Reset counter when bus is idle
                wait_cnt <= '0;
            end
        end
    end

endmodule