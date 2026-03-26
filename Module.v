module sram_controller (
    input clk,
    input rst,

    // User Interface
    input        read_en,
    input        write_en,
    input [15:0] addr_in,
    input [31:0] data_in,
    output reg [31:0] data_out,
    output reg   ready,

    // SRAM Interface
    output reg [15:0] sram_addr,
    inout      [31:0] sram_data,
    output reg        sram_we_n,
    output reg        sram_oe_n,
    output reg        sram_ce_n
);

    // FSM states
    parameter IDLE  = 2'b00;
    parameter READ  = 2'b01;
    parameter WRITE = 2'b10;
    parameter DONE  = 2'b11;

    reg [1:0] state, next_state;

    reg [31:0] data_reg;
    reg data_dir;  // 1 = write, 0 = read

    // Bidirectional control
    assign sram_data = (data_dir) ? data_reg : 32'bz;
    wire [31:0] sram_data_in = sram_data;

    // FSM Sequential
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // FSM Combinational
    always @(*) begin
        case (state)
            IDLE: begin
                if (read_en)
                    next_state = READ;
                else if (write_en)
                    next_state = WRITE;
                else
                    next_state = IDLE;
            end

            READ:  next_state = DONE;
            WRITE: next_state = DONE;
            DONE:  next_state = IDLE;

            default: next_state = IDLE;
        endcase
    end

    // Output Logic
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sram_ce_n <= 1;
            sram_we_n <= 1;
            sram_oe_n <= 1;
            ready     <= 0;
            data_out  <= 0;
            data_reg  <= 0;
            data_dir  <= 0;
        end else begin
            case (state)
                IDLE: begin
                    ready <= 0;
                    sram_ce_n <= 0; // enable chip
                end

                READ: begin
                    sram_addr <= addr_in;
                    sram_we_n <= 1; // disable write
                    sram_oe_n <= 0; // enable output
                    data_dir  <= 0; // read mode
                end

                WRITE: begin
                    sram_addr <= addr_in;
                    data_reg  <= data_in;
                    sram_we_n <= 0; // enable write
                    sram_oe_n <= 1; // disable output
                    data_dir  <= 1; // write mode
                end

                DONE: begin
                    sram_we_n <= 1;
                    sram_oe_n <= 1;
                    data_dir  <= 0;
                    ready     <= 1;

                    if (!write_en)
                        data_out <= sram_data_in;
                end
            endcase
        end
    end

endmodule
