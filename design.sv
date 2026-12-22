`timescale 1ns/1ps
module fifo_memory #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
)(
    input wr_clk,
    input wr_en,

    input [ADDR_WIDTH-1:0] wr_addr,
    input [DATA_WIDTH-1:0] data_in,

    input [ADDR_WIDTH-1:0] rd_addr,
    output [DATA_WIDTH-1:0] data_out
);

    // FIFO memory declaration
    reg [DATA_WIDTH-1:0] mem [0:(1<<ADDR_WIDTH)-1];

    // Write operation
    always @(posedge wr_clk) begin
        if (wr_en) begin
            mem[wr_addr] <= data_in;
        end
    end

    // Read operation
    assign data_out = mem[rd_addr];

endmodule


module write_pointer #(
    parameter ADDR_WIDTH = 4
)(
    input wr_clk,
    input reset_n,
    input wr_en,
    input full,

    output reg [ADDR_WIDTH:0] wr_ptr
);

    always @(posedge wr_clk or negedge reset_n) begin

        if (!reset_n)
            wr_ptr <= 0;

        else if (wr_en && !full)
            wr_ptr <= wr_ptr + 1'b1;

    end

endmodule


module read_pointer #(
    parameter ADDR_WIDTH = 4
)(
    input rd_clk,
    input reset_n,
    input rd_en,
    input empty,

    output reg [ADDR_WIDTH:0] rd_ptr

);

    always @(posedge rd_clk or negedge reset_n) begin

        if (!reset_n)
            rd_ptr <= 0;

        else if (rd_en && !empty)
            rd_ptr <= rd_ptr + 1'b1;

    end

endmodule



module bin_to_gray #(
    parameter WIDTH = 5
)(
    input  [WIDTH-1:0] binary,
    output [WIDTH-1:0] gray
);

    assign gray = binary ^ (binary >> 1);

endmodule



module synchronizer #(
    parameter WIDTH = 5
)(
    input clk,
    input reset_n,
    input [WIDTH-1:0] async_in,
    output reg [WIDTH-1:0] sync_out
);

    reg [WIDTH-1:0] sync_stage1;

    always @(posedge clk or negedge reset_n) begin

        if (!reset_n) begin
            sync_stage1 <= 0;
            sync_out    <= 0;
        end

        else begin
            sync_stage1 <= async_in;
            sync_out    <= sync_stage1;
        end

    end

endmodule



module fifo_status #(
    parameter PTR_WIDTH = 5
)(
    input [PTR_WIDTH-1:0] wgray_next,
    input [PTR_WIDTH-1:0] rgray_next,

    input [PTR_WIDTH-1:0] rgray_sync,
    input [PTR_WIDTH-1:0] wgray_sync,

    output full,
    output empty
);

    // FIFO Full detection
    assign full =
        (wgray_next ==
        {~rgray_sync[PTR_WIDTH-1:PTR_WIDTH-2],
          rgray_sync[PTR_WIDTH-3:0]});

    // FIFO Empty detection
    assign empty = (rgray_next == wgray_sync);

endmodule



module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
)(
    input wr_clk,
    input rd_clk,
    input reset_n,

    input wr_en,
    input rd_en,

    input [DATA_WIDTH-1:0] data_in,
    output [DATA_WIDTH-1:0] data_out,

    output reg full,
    output reg empty
);

    localparam PTR_WIDTH = ADDR_WIDTH + 1;

    // Binary pointers
    wire [PTR_WIDTH-1:0] wr_ptr;
    wire [PTR_WIDTH-1:0] rd_ptr;

    // Gray code pointers
    wire [PTR_WIDTH-1:0] wr_gray;
    wire [PTR_WIDTH-1:0] rd_gray;

    // Synchronized pointers
    wire [PTR_WIDTH-1:0] rd_gray_sync;
    wire [PTR_WIDTH-1:0] wr_gray_sync;

    // Next pointer values
    wire [PTR_WIDTH-1:0] wr_ptr_next;
    wire [PTR_WIDTH-1:0] rd_ptr_next;

    wire [PTR_WIDTH-1:0] wr_gray_next;
    wire [PTR_WIDTH-1:0] rd_gray_next;

    wire full_next;
    wire empty_next;

    // Calculate next binary pointers
    assign wr_ptr_next = wr_ptr + (wr_en && !full);
    assign rd_ptr_next = rd_ptr + (rd_en && !empty);

    // Convert next binary pointers to Gray code
    bin_to_gray #(.WIDTH(PTR_WIDTH)) write_gray_next (
        .binary(wr_ptr_next),
        .gray(wr_gray_next)
    );

    bin_to_gray #(.WIDTH(PTR_WIDTH)) read_gray_next (
        .binary(rd_ptr_next),
        .gray(rd_gray_next)
    );

    // Write pointer
    write_pointer #(.ADDR_WIDTH(ADDR_WIDTH)) write_ptr_inst (
        .wr_clk(wr_clk),
        .reset_n(reset_n),
        .wr_en(wr_en),
        .full(full),
        .wr_ptr(wr_ptr)
    );

    // Read pointer
    read_pointer #(.ADDR_WIDTH(ADDR_WIDTH)) read_ptr_inst (
        .rd_clk(rd_clk),
        .reset_n(reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .rd_ptr(rd_ptr)
    );

    // Convert current pointers to Gray code
    bin_to_gray #(.WIDTH(PTR_WIDTH)) write_gray (
        .binary(wr_ptr),
        .gray(wr_gray)
    );

    bin_to_gray #(.WIDTH(PTR_WIDTH)) read_gray (
        .binary(rd_ptr),
        .gray(rd_gray)
    );

    // Synchronize read pointer into write clock domain
    synchronizer #(.WIDTH(PTR_WIDTH)) sync_read_ptr (
        .clk(wr_clk),
        .reset_n(reset_n),
        .async_in(rd_gray),
        .sync_out(rd_gray_sync)
    );

    // Synchronize write pointer into read clock domain
    synchronizer #(.WIDTH(PTR_WIDTH)) sync_write_ptr (
        .clk(rd_clk),
        .reset_n(reset_n),
        .async_in(wr_gray),
        .sync_out(wr_gray_sync)
    );

    // Full condition
    assign full_next =
        (wr_gray_next ==
        {~rd_gray_sync[PTR_WIDTH-1:PTR_WIDTH-2],
          rd_gray_sync[PTR_WIDTH-3:0]});

    // Empty condition
    assign empty_next = (rd_gray_next == wr_gray_sync);

    // Register Full flag in write clock domain
    always @(posedge wr_clk or negedge reset_n) begin
        if (!reset_n)
            full <= 1'b0;
        else
            full <= full_next;
    end

    // Register Empty flag in read clock domain
    always @(posedge rd_clk or negedge reset_n) begin
        if (!reset_n)
            empty <= 1'b1;
        else
            empty <= empty_next;
    end

    // FIFO memory
    fifo_memory #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) memory_inst (
        .wr_clk(wr_clk),
        .wr_en(wr_en && !full),
        .wr_addr(wr_ptr[ADDR_WIDTH-1:0]),
        .data_in(data_in),
        .rd_addr(rd_ptr[ADDR_WIDTH-1:0]),
        .data_out(data_out)
    );

endmodule
