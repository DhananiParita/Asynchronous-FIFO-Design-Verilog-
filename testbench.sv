
`timescale 1ns/1ps

module tb_async_fifo;

    reg wr_clk, rd_clk;
    reg reset_n;
    reg wr_en, rd_en;

    reg [7:0] data_in;
    wire [7:0] data_out;

    wire full, empty;

    integer i;

    async_fifo uut (
        .wr_clk(wr_clk),
        .rd_clk(rd_clk),
        .reset_n(reset_n),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .data_in(data_in),
        .data_out(data_out),
        .full(full),
        .empty(empty)
    );

    // Write clock
    initial begin
        wr_clk = 0;
        forever #5 wr_clk = ~wr_clk;
    end

    // Read clock
    initial begin
        rd_clk = 0;
        forever #7 rd_clk = ~rd_clk;
    end

    initial begin

        $dumpfile("fifo_simultaneous.vcd");
        $dumpvars(0, tb_async_fifo);

        reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        data_in = 0;

        #20;
        reset_n = 1;

        // Write initial four data items
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge wr_clk);
            wr_en = 1;
            data_in = 8'h10 + i;
        end

        @(negedge wr_clk);
        wr_en = 0;

        // Wait until data becomes available
        wait(empty == 0);

        $display("STARTING SIMULTANEOUS READ AND WRITE");

        fork

            // Write four new data items
            begin
                @(negedge wr_clk);
                wr_en = 1;
                data_in = 8'h14;

                repeat (3) begin
                    @(negedge wr_clk);
                    data_in = data_in + 1;
                end

                @(negedge wr_clk);
                wr_en = 0;
            end

            // Read four old data items
            begin
                @(negedge rd_clk);
                rd_en = 1;

                repeat (4) begin
                    #1;
                    $display("READ DATA = %h", data_out);
                    @(negedge rd_clk);
                end

                rd_en = 0;
            end

        join
      
      
        // Read the four newly written data items
        $display("READING REMAINING DATA");

        @(negedge rd_clk);
        rd_en = 1;

        repeat (4) begin
            #1;
            $display("REMAINING DATA = %h", data_out);
            @(negedge rd_clk);
        end

        rd_en = 0;

        wait(empty == 1);
        #1;

        $display("FINAL EMPTY = %b", empty);


        #30;

        $display("SIMULTANEOUS TEST COMPLETED");
        $display("FULL = %b EMPTY = %b", full, empty);

        $finish;

    end

endmodule
