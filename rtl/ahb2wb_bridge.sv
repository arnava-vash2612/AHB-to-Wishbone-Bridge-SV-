`timescale 1ns/1ps

module ahb2wb_bridge #(
    // --- Parameters ---
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    // --- Global Signals ---
    input  logic                      HCLK,
    input  logic                      HRESETn,

    // --- AHB Slave Interface (Inputs from Master) ---
    input  logic                      HSEL,
    input  logic [ADDR_WIDTH-1:0]     HADDR,
    input  logic [DATA_WIDTH-1:0]     HWDATA,
    input  logic                      HWRITE,
    input  logic [2:0]                HSIZE,
    input  logic [1:0]                HTRANS,
    
    // --- AHB Slave Interface (Outputs to Master) ---
    output logic                      HREADYOUT,
    output logic [DATA_WIDTH-1:0]     HRDATA,
    output logic [1:0]                HRESP,

    // --- Wishbone Master Interface (Outputs to Slave) ---
    output logic                      CYC_O,
    output logic                      STB_O,
    output logic                      WE_O,
    output logic [ADDR_WIDTH-1:0]     ADR_O,
    output logic [DATA_WIDTH-1:0]     DAT_O,
    output logic [3:0]                SEL_O,
    
    // --- Wishbone Master Interface (Inputs from Slave) ---
    input  logic [DATA_WIDTH-1:0]     DAT_I,
    input  logic                      ACK_I,
    input  logic                      ERR_I
);

    // --- FSM State Encoding ---
    typedef enum logic [2:0] {
        IDLE       = 3'b000,
        LATCH_ADDR = 3'b001,
        WB_ACTIVE  = 3'b010,
        WAIT_ACK   = 3'b011,
        COMPLETE   = 3'b100
    } state_t;

    state_t current_state, next_state;

    // --- Internal Latches for AHB Pipelined Data ---
    logic [ADDR_WIDTH-1:0] latched_addr;
    logic                  latched_write;
    logic [2:0]            latched_size;

    // --- Sequential Logic: State Memory & Data Latching ---
    always_ff @(posedge HCLK or negedge HRESETn) begin
        if (!HRESETn) begin
            current_state <= IDLE;
            latched_addr  <= '0;
            latched_write <= '0;
            latched_size  <= '0;
        end else begin
            current_state <= next_state;
            
            // Latch the address phase signals so they are available during the data phase
            if (current_state == IDLE && HSEL && (HTRANS == 2'b10 || HTRANS == 2'b11)) begin
                latched_addr  <= HADDR;
                latched_write <= HWRITE;
                latched_size  <= HSIZE;
            end
        end
    end

    // --- Combinational Logic: Next State & Outputs ---
    always_comb begin
        // Zero-initialization defaults (prevents X-propagation)
        next_state = current_state;
        HREADYOUT  = 1'b1;
        HRESP      = 2'b00; // OKAY
        HRDATA     = '0;
        
        CYC_O      = 1'b0;
        STB_O      = 1'b0;
        WE_O       = 1'b0;
        ADR_O      = '0;
        DAT_O      = '0;
        SEL_O      = 4'b1111; // Default to full 32-bit word selection

        case (current_state)
            IDLE: begin
                HREADYOUT = 1'b1;
                // Check for valid Non-Sequential (10) or Sequential (11) transfer
                if (HSEL && (HTRANS == 2'b10 || HTRANS == 2'b11)) begin
                    next_state = LATCH_ADDR;
                end
            end

            LATCH_ADDR: begin
                // AHB Data phase starts here, assert stall to freeze AHB Master
                HREADYOUT  = 1'b0; 
                next_state = WB_ACTIVE;
            end

            WB_ACTIVE: begin
                HREADYOUT = 1'b0; // Maintain stall
                
                // Assert Wishbone Control Signals concurrently
                CYC_O = 1'b1;
                STB_O = 1'b1;
                WE_O  = latched_write;
                ADR_O = latched_addr;
                
                // Route AHB Data directly to Wishbone Data if it's a write
                if (latched_write) begin
                    DAT_O = HWDATA;
                end
                
                next_state = WAIT_ACK;
            end

            WAIT_ACK: begin
                HREADYOUT = 1'b0; // Maintain stall
                CYC_O     = 1'b1;
                STB_O     = 1'b1;
                WE_O      = latched_write;
                ADR_O     = latched_addr;
                if (latched_write) DAT_O = HWDATA;

                // Wait for target response
                if (ACK_I) begin
                    next_state = COMPLETE;
                end else if (ERR_I) begin
                    HRESP      = 2'b01; // ERROR
                    next_state = COMPLETE;
                end
            end

            COMPLETE: begin
                // Release the stall and route read data back to AHB
                HREADYOUT = 1'b1; 
                if (!latched_write) begin
                    HRDATA = DAT_I;
                end
                next_state = IDLE;
            end
            
            default: next_state = IDLE;
        endcase
    end

endmodule