`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 19.12.2026 10:34:33
// Design Name: 
// Module Name: tb_digital_locker
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

`timescale 1ns / 1ps

module tb_digital_locker;

    // Inputs
    reg        clk;
    reg        btn_rst;
    reg        btn_enter;
    reg  [3:0] sw;

    // Outputs
    wire       led_locked;
    wire       led_unlocked;
    wire       led_alarm;
    wire [1:0] led_attempts;

    // Instantiate Top Module with small limits for fast simulation
    digital_lock_top #(
        .PASSWORD       (4'b1011), // Secret code = 1011
        .DEBOUNCE_LIMIT (5),       // 5 clock cycles for fast sim
        .BLINK_LIMIT    (10)       // Toggle alarm LED every 10 clock cycles
    ) uut (
        .clk          (clk),
        .btn_rst      (btn_rst),
        .btn_enter    (btn_enter),
        .sw           (sw),
        .led_locked   (led_locked),
        .led_unlocked (led_unlocked),
        .led_alarm    (led_alarm),
        .led_attempts (led_attempts)
    );

    // 100 MHz Clock Generation (10 ns period)
    always #5 clk = ~clk;

    // Helper Task to simulate pressing & releasing ENTER button
    task press_enter;
        begin
            btn_enter = 1'b1;
            #100; // Hold long enough to pass debounce limit
            btn_enter = 1'b0;
            #100;
        end
    endtask

    // Helper Task to simulate pressing & releasing RESET button
    task press_reset;
        begin
            btn_rst = 1'b1;
            #100;
            btn_rst = 1'b0;
            #100;
        end
    endtask

    // Stimulus Sequence
    initial begin
        // Initialize Inputs
        clk       = 0;
        btn_rst   = 0;
        btn_enter = 0;
        sw        = 4'b0000;

        $display("=== STARTING DIGITAL LOCK SIMULATION ===");

        // 1. Apply Initial Reset
        #20;
        press_reset();
        $display("[%0t ns] Reset Applied -> Locked=%b, Unlocked=%b, Alarm=%b", 
                 $time, led_locked, led_unlocked, led_alarm);

        // 2. Attempt 1: Wrong Password (0001)
        sw = 4'b0001;
        press_enter();
        $display("[%0t ns] Wrong Entry 1 -> Attempts=%d, Locked=%b", 
                 $time, led_attempts, led_locked);

        // 3. Attempt 2: Wrong Password (0101)
        sw = 4'b0101;
        press_enter();
        $display("[%0t ns] Wrong Entry 2 -> Attempts=%d, Locked=%b", 
                 $time, led_attempts, led_locked);

        // 4. Correct Password (1011) before 3rd strike -> Should UNLOCK
        sw = 4'b1011;
        press_enter();
        $display("[%0t ns] Correct Entry -> Locked=%b, Unlocked=%b, Attempts=%d", 
                 $time, led_locked, led_unlocked, led_attempts);

        // 5. Re-lock using Reset Button
        #100;
        press_reset();
        $display("[%0t ns] System Re-locked -> Locked=%b, Unlocked=%b", 
                 $time, led_locked, led_unlocked);

        // 6. Three Consecutive Wrong Attempts -> Should trigger ALARM
        sw = 4'b1111;
        press_enter(); // Strike 1
        $display("[%0t ns] Strike 1 -> Attempts=%d", $time, led_attempts);

        sw = 4'b0010;
        press_enter(); // Strike 2
        $display("[%0t ns] Strike 2 -> Attempts=%d", $time, led_attempts);

        sw = 4'b1000;
        press_enter(); // Strike 3 -> ALARM!
        $display("[%0t ns] Strike 3 -> Attempts=%d, Locked=%b, Alarm=%b", 
                 $time, led_attempts, led_locked, led_alarm);

        // 7. Try entering right password during ALARM (Should remain locked out)
        #150;
        sw = 4'b1011;
        press_enter();
        $display("[%0t ns] Tried right code in ALARM -> Unlocked=%b (Should be 0)", 
                 $time, led_unlocked);

        // 8. Let alarm blink for a bit, then Master Reset
        #400;
        press_reset();
        $display("[%0t ns] Master Reset -> Locked=%b, Alarm=%b, Attempts=%d", 
                 $time, led_locked, led_alarm, led_attempts);

        $display("=== SIMULATION COMPLETE ===");
        #100;
        $finish;
    end

endmodule
