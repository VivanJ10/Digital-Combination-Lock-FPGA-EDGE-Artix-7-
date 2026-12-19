`timescale 1ns / 1ps

module combination_lock #(
    parameter [3:0] PASSWORD = 4'b1010,
    parameter integer DEBOUNCE_COUNT = 1000000
)(
    input wire clk,
    input wire [3:0] sw,
    input wire [4:0] pb,
    output reg [1:0] led
);

    wire enter_db;
    wire reset_db;

    reg enter_db_d;
    reg reset_db_d;

    wire enter_pulse = enter_db & ~enter_db_d;
    wire reset_pulse = reset_db & ~reset_db_d;

    // ENTER button debounce
    button_debounce #(
        .DEBOUNCE_COUNT(DEBOUNCE_COUNT)
    ) enter_button (
        .clk(clk),
        .button_in(pb[4]),
        .button_out(enter_db)
    );

    // RESET button debounce
    button_debounce #(
        .DEBOUNCE_COUNT(DEBOUNCE_COUNT)
    ) reset_button (
        .clk(clk),
        .button_in(pb[0]),
        .button_out(reset_db)
    );

    // Edge detection
    always @(posedge clk) begin
        enter_db_d <= enter_db;
        reset_db_d <= reset_db;
    end

    // Main lock operation
    always @(posedge clk) begin

        if (reset_pulse) begin
            led <= 2'b00;
        end

        else if (enter_pulse && !led[0]) begin

            if (sw == PASSWORD)
                led <= 2'b01;  // Correct password

            else
                led <= 2'b10;  // Incorrect password

        end
    end

    initial begin
        led = 2'b00;
        enter_db_d = 1'b0;
        reset_db_d = 1'b0;
    end

endmodule


// Button debounce module

module button_debounce #(
    parameter integer DEBOUNCE_COUNT = 1000000
)(
    input wire clk,
    input wire button_in,
    output reg button_out
);

    reg sync_ff1;
    reg sync_ff2;
    reg [31:0] count;

    initial begin
        sync_ff1 = 0;
        sync_ff2 = 0;
        button_out = 0;
        count = 0;
    end

    // Synchronizer
    always @(posedge clk) begin
        sync_ff1 <= button_in;
        sync_ff2 <= sync_ff1;
    end

    // Debouncing
    always @(posedge clk) begin

        if (sync_ff2 == button_out)
            count <= 0;

        else if (count >= DEBOUNCE_COUNT - 1) begin
            button_out <= sync_ff2;
            count <= 0;
        end

        else
            count <= count + 1'b1;

    end

endmodule
