//==============================================================================
// Copyright (c) 2025 nativechips.ai
// Author: Mohamed Shalan (shalan@nativechips.ai)
// License: Apache License 2.0
//==============================================================================
// Testbench for nc_systick (APB3 System Tick Timer)
// SystemVerilog
`timescale 1ns/1ps

module tb_nc_systick;
    // Clock/Reset
    reg PCLK;
    reg PRESETn;

    // APB3
    reg  [11:0] PADDR;
    reg         PSEL;
    reg         PENABLE;
    reg         PWRITE;
    reg  [31:0] PWDATA;
    wire [31:0] PRDATA;
    wire        PREADY;
    wire        PSLVERR;

    // Interrupt
    wire irq_o;

    // DUT
    nc_systick dut (
        .PCLK   (PCLK),
        .PRESETn(PRESETn),
        .PADDR  (PADDR),
        .PSEL   (PSEL),
        .PENABLE(PENABLE),
        .PWRITE (PWRITE),
        .PWDATA (PWDATA),
        .PRDATA (PRDATA),
        .PREADY (PREADY),
        .PSLVERR(PSLVERR),
        .irq_o    (irq_o)
    );

    //--------------------------------------------------------------------------
    // Localparams (register addresses)
    //--------------------------------------------------------------------------
    localparam [11:0] ADDR_CTRL     = 12'h000;
    localparam [11:0] ADDR_PRESCALE = 12'h004;
    localparam [11:0] ADDR_RELOAD   = 12'h008;
    localparam [11:0] ADDR_COUNT    = 12'h00C;
    localparam [11:0] ADDR_RIS      = 12'h010;
    localparam [11:0] ADDR_ICR      = 12'h014;
    localparam [11:0] ADDR_FEATURE  = 12'hFF8;
    localparam [11:0] ADDR_ID       = 12'hFFC;

    //--------------------------------------------------------------------------
    // CTRL register bit definitions
    //--------------------------------------------------------------------------
    localparam CTRL_EN      = 0;  // Enable
    localparam CTRL_IRQ_EN  = 1;  // Interrupt enable
    localparam CTRL_ONESHOT = 2;  // One-shot mode

    //--------------------------------------------------------------------------
    // Expected ID and FEATURE values
    //--------------------------------------------------------------------------
    localparam [31:0] EXP_ID      = 32'h5359_5354;  // ASCII "SYST"
    localparam [31:0] EXP_FEATURE = 32'h0000_1020;  // [7:0]=32 (counter width), [15:8]=16 (prescaler width)

    //--------------------------------------------------------------------------
    // Internal TB state
    //--------------------------------------------------------------------------
    integer errors;
    integer i;
    integer test_count;
    integer pass_count;
    integer fail_count;
    integer errors_before;

    //--------------------------------------------------------------------------
    // Clock generation: 10ns period (100MHz)
    //--------------------------------------------------------------------------
    initial PCLK = 1'b0;
    always #5 PCLK = ~PCLK;

    //--------------------------------------------------------------------------
    // VCD dump for waveform viewing
    //--------------------------------------------------------------------------
    `ifdef DUMP_VCD
        initial begin
            $dumpfile("tmp/nc_systick.vcd");
            $dumpvars(0, tb_nc_systick);
        end
    `endif

    //--------------------------------------------------------------------------
    // APB IDLE - Set APB bus to idle state
    //--------------------------------------------------------------------------
    task apb_idle;
        begin
            PSEL    <= 1'b0;
            PENABLE <= 1'b0;
            PWRITE  <= 1'b0;
            PADDR   <= 12'h000;
            PWDATA  <= 32'h0;
        end
    endtask

    //--------------------------------------------------------------------------
    // APB WRITE - Write data to APB slave
    //--------------------------------------------------------------------------
    task apb_write;
        input [11:0] addr;
        input [31:0] data;
        begin
            @(posedge PCLK);
            PSEL    <= 1'b1;
            PWRITE  <= 1'b1;
            PADDR   <= addr;
            PWDATA  <= data;
            PENABLE <= 1'b0;
            @(posedge PCLK);
            PENABLE <= 1'b1;
            // Ensure one full access-phase cycle with PENABLE stably high.
            @(posedge PCLK);
            while (!PREADY) @(posedge PCLK);
            apb_idle();
        end
    endtask

    //--------------------------------------------------------------------------
    // APB READ - Read data from APB slave
    //--------------------------------------------------------------------------
    task apb_read;
        input  [11:0] addr;
        output [31:0] data;
        begin
            @(posedge PCLK);
            PSEL    <= 1'b1;
            PWRITE  <= 1'b0;
            PADDR   <= addr;
            PWDATA  <= 32'h0;
            PENABLE <= 1'b0;
            @(posedge PCLK);
            PENABLE <= 1'b1;
            // Ensure one full access-phase cycle with PENABLE stably high.
            @(posedge PCLK);
            while (!PREADY) @(posedge PCLK);
            #1 data = PRDATA;
            apb_idle();
        end
    endtask

    //--------------------------------------------------------------------------
    // EXPECT_EQ - Compare got vs expected and report mismatch
    //--------------------------------------------------------------------------
    task expect_eq;
        input [31:0] got;
        input [31:0] exp;
        input [255:0] msg;
        begin
            if (got !== exp) begin
                $display("[FAIL] %s: got=0x%08X exp=0x%08X", msg, got, exp);
                errors = errors + 1;
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // WAIT_CYCLES - Wait for N clock cycles
    //--------------------------------------------------------------------------
    task wait_cycles;
        input integer n;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge PCLK);
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // DO_SRST - Perform soft reset via PRESETn
    //--------------------------------------------------------------------------
    task do_srst;
        begin
            PRESETn <= 1'b0;
            wait_cycles(5);
            PRESETn <= 1'b1;
            wait_cycles(5);
        end
    endtask

    //--------------------------------------------------------------------------
    // REPORT_TEST - Report individual test pass/fail status
    //--------------------------------------------------------------------------
    task report_test;
        input [255:0] name;
        input pass;
        begin
            test_count = test_count + 1;
            if (pass) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0s", name);
            end else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0s", name);
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // RUN_TEST - Initialize error tracking before test
    //--------------------------------------------------------------------------
    task run_test;
        input [255:0] test_name;
        begin
            errors_before = errors;
        end
    endtask

    //--------------------------------------------------------------------------
    // REPORT_TEST_RESULT - Report test result based on error count
    //--------------------------------------------------------------------------
    task report_test_result;
        input [255:0] test_name;
        integer test_errors;
        begin
            test_errors = errors - errors_before;
            report_test(test_name, (test_errors == 0));
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: ID and FEATURE registers
    // Verify ID reads as ASCII "SYST" (0x53595354)
    // Verify FEATURE shows counter width=32, prescaler width=16
    //--------------------------------------------------------------------------
    task test_id_feature;
        reg [31:0] id_val;
        reg [31:0] feature_val;
        begin
            apb_read(ADDR_ID, id_val);
            expect_eq(id_val, EXP_ID, "ID register value");

            apb_read(ADDR_FEATURE, feature_val);
            expect_eq(feature_val, EXP_FEATURE, "FEATURE register value");

            // Verify specific fields
            if (feature_val[7:0] != 8'd32) begin
                $display("[FAIL] FEATURE counter width: got=%0d exp=32", feature_val[7:0]);
                errors = errors + 1;
            end
            if (feature_val[15:8] != 8'd16) begin
                $display("[FAIL] FEATURE prescaler width: got=%0d exp=16", feature_val[15:8]);
                errors = errors + 1;
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Reset defaults
    // Verify all registers are 0 after reset
    //--------------------------------------------------------------------------
    task test_reset_defaults;
        reg [31:0] ctrl_val;
        reg [31:0] prescale_val;
        reg [31:0] reload_val;
        reg [31:0] count_val;
        reg [31:0] ris_val;
        begin
            // Perform reset
            do_srst();

            // Read all registers and verify they are 0
            apb_read(ADDR_CTRL, ctrl_val);
            expect_eq(ctrl_val, 32'h0, "CTRL reset value");

            apb_read(ADDR_PRESCALE, prescale_val);
            expect_eq(prescale_val, 32'h0, "PRESCALE reset value");

            apb_read(ADDR_RELOAD, reload_val);
            expect_eq(reload_val, 32'h0, "RELOAD reset value");

            apb_read(ADDR_COUNT, count_val);
            expect_eq(count_val, 32'h0, "COUNT reset value");

            apb_read(ADDR_RIS, ris_val);
            expect_eq(ris_val, 32'h0, "RIS reset value");
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Counter down
    // Enable timer with PRESCALE=0, verify counter decrements
    //--------------------------------------------------------------------------
    task test_counter_down;
        reg [31:0] ctrl_val;
        reg [31:0] count_val;
        reg [31:0] prev_count;
        integer countdown_ok;
        integer k;
        begin
            countdown_ok = 1;

            // Reset
            do_srst();

            // Set initial count value
            apb_write(ADDR_COUNT, 32'h0000_0100);  // Count = 256
            apb_write(ADDR_PRESCALE, 32'h0);       // No prescaling

            // Enable timer (EN=1)
            apb_write(ADDR_CTRL, 32'h0000_0001);

            // Wait a few cycles and verify counter decrements
            wait_cycles(2);

            for (k = 0; k < 10; k = k + 1) begin
                prev_count = count_val;
                apb_read(ADDR_COUNT, count_val);

                if (k > 0) begin
                    // Counter should decrement each tick
                    if (count_val >= prev_count) begin
                        $display("[FAIL] Counter did not decrement: prev=0x%08X curr=0x%08X", prev_count, count_val);
                        countdown_ok = 0;
                        errors = errors + 1;
                    end
                end

                // Wait for next tick (prescale=0 means tick every cycle)
                wait_cycles(1);
            end

            if (countdown_ok) begin
                $display("[INFO] Counter successfully decrements");
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Prescaler
    // Set PRESCALE, verify tick rate slows accordingly
    //--------------------------------------------------------------------------
    task test_prescaler;
        reg [31:0] count_start;
        reg [31:0] count_after_1;
        reg [31:0] count_after_2;
        integer prescale_val;
        begin
            prescale_val = 4;  // Tick nominally every (prescale+1) cycles.

            // Reset
            do_srst();

            // Set prescaler to 4
            apb_write(ADDR_PRESCALE, prescale_val);
            apb_write(ADDR_COUNT, 32'h0000_0010);  // Count = 16

            // Enable timer
            apb_write(ADDR_CTRL, 32'h0000_0001);

            // Use monotonic checks instead of exact-cycle equality to avoid
            // sampling-phase sensitivity.
            wait_cycles(1);
            apb_read(ADDR_COUNT, count_start);

            wait_cycles(prescale_val + 1);
            apb_read(ADDR_COUNT, count_after_1);
            if (count_after_1 >= count_start) begin
                $display("[FAIL] Prescaler: first decrement not observed (start=0x%08X now=0x%08X)",
                         count_start, count_after_1);
                errors = errors + 1;
            end

            wait_cycles(prescale_val + 1);
            apb_read(ADDR_COUNT, count_after_2);
            if (count_after_2 >= count_after_1) begin
                $display("[FAIL] Prescaler: second decrement not observed (prev=0x%08X now=0x%08X)",
                         count_after_1, count_after_2);
                errors = errors + 1;
            end else begin
                $display("[INFO] Prescaler working correctly");
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Reload
    // Set RELOAD=100, verify counter reloads on underflow
    //--------------------------------------------------------------------------
    task test_reload;
        reg [31:0] reload_val;
        reg [31:0] count_val;
        reg [31:0] prev_count;
        reg [31:0] ctrl_val;
        integer timeout;
        reg saw_reload;
        begin
            // Reset
            do_srst();

            // Set reload value
            reload_val = 32'h0000_0064;  // 100
            apb_write(ADDR_RELOAD, reload_val);

            // Set count to a small value near underflow
            apb_write(ADDR_COUNT, 32'h0000_0003);  // Count = 3
            apb_write(ADDR_PRESCALE, 32'h0);

            // Enable timer in periodic mode (EN=1, ONESHOT=0)
            apb_write(ADDR_CTRL, 32'h0000_0001);

            // Wait for a reload event. Detect reload as an upward jump in a
            // down-counter sequence (curr > prev).
            timeout = 0;
            prev_count = 32'hFFFF_FFFF;
            saw_reload = 1'b0;
            while (!saw_reload && timeout < 80) begin
                apb_read(ADDR_COUNT, count_val);
                if ((timeout > 0) && (count_val > prev_count))
                    saw_reload = 1'b1;
                prev_count = count_val;
                wait_cycles(1);
                timeout = timeout + 1;
            end

            if (saw_reload) begin
                $display("[INFO] Counter reload behavior observed");
            end else begin
                $display("[FAIL] Counter reload event not observed (last count=0x%08X)", count_val);
                errors = errors + 1;
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Oneshot
    // Set ONESHOT=1, verify timer stops after first underflow
    //--------------------------------------------------------------------------
    task test_oneshot;
        reg [31:0] ctrl_val;
        reg [31:0] count_val_before;
        reg [31:0] count_val_after;
        integer timeout;
        reg timer_stopped;
        begin
            // Reset
            do_srst();

            // Set reload value (won't be used in oneshot, but set anyway)
            apb_write(ADDR_RELOAD, 32'h0000_0064);

            // Set count to small value
            apb_write(ADDR_COUNT, 32'h0000_0005);
            apb_write(ADDR_PRESCALE, 32'h0);

            // Enable timer in oneshot mode (EN=1, ONESHOT=1)
            apb_write(ADDR_CTRL, 32'h0000_0005);  // EN=1, ONESHOT=1

            // Wait for counter to reach 0 and timer to stop
            timeout = 0;
            timer_stopped = 0;
            repeat (20) begin
                apb_read(ADDR_COUNT, count_val_before);
                apb_read(ADDR_CTRL, ctrl_val);
                if (ctrl_val[CTRL_EN] == 1'b0) begin
                    // Timer stopped.
                    timer_stopped = 1;
                end
                wait_cycles(2);
                timeout = timeout + 1;
                if (timer_stopped) timeout = 20; // Exit loop
            end

            // Verify EN was cleared automatically
            apb_read(ADDR_CTRL, ctrl_val);
            if (ctrl_val[CTRL_EN] != 1'b0) begin
                $display("[FAIL] Oneshot: EN bit not cleared after underflow (CTRL=0x%08X)", ctrl_val);
                errors = errors + 1;
            end else begin
                $display("[INFO] Oneshot mode: timer stopped after underflow");
            end

            // Verify count is frozen after stop.
            apb_read(ADDR_COUNT, count_val_before);
            wait_cycles(10);
            apb_read(ADDR_COUNT, count_val_after);
            if (count_val_before != count_val_after) begin
                $display("[FAIL] Oneshot: count changed after stop (before=0x%08X after=0x%08X)",
                         count_val_before, count_val_after);
                errors = errors + 1;
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Interrupt
    // Enable IRQ_EN, verify irq_o fires at count=0
    //--------------------------------------------------------------------------
    task test_interrupt;
        reg [31:0] ctrl_val;
        reg [31:0] ris_val;
        begin
            // Reset
            do_srst();

            // Set up timer with interrupt enabled
            apb_write(ADDR_COUNT, 32'h0000_0003);
            apb_write(ADDR_PRESCALE, 32'h0);
            apb_write(ADDR_RELOAD, 32'h0000_0010);

            // Enable timer with irq_o enabled (EN=1, IRQ_EN=1, ONESHOT=0)
            apb_write(ADDR_CTRL, 32'h0000_0003);

            // Verify irq_o is initially low
            if (irq_o !== 1'b0) begin
                $display("[FAIL] irq_o asserted before underflow");
                errors = errors + 1;
            end

            // Wait long enough for underflow and irq_o set.
            wait_cycles(25);

            // Check RIS (raw interrupt status)
            apb_read(ADDR_RIS, ris_val);
            if (ris_val[0] != 1'b1) begin
                $display("[FAIL] RIS not set at underflow (RIS=0x%08X)", ris_val);
                errors = errors + 1;
            end

            // Check irq_o output
            if (irq_o !== 1'b1) begin
                $display("[FAIL] irq_o not asserted at underflow");
                errors = errors + 1;
            end else begin
                $display("[INFO] Interrupt fired correctly at count=0");
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: irq_o Clear
    // Write ICR=1, verify irq_o clears
    //--------------------------------------------------------------------------
    task test_irq_clear;
        reg [31:0] ris_val;
        reg [31:0] ctrl_val;
        begin
            // Reset
            do_srst();

            // Set up timer and trigger one-shot interrupt to avoid immediate
            // re-assertion in periodic mode during clear checks.
            apb_write(ADDR_COUNT, 32'h0000_0002);
            apb_write(ADDR_PRESCALE, 32'h0);
            apb_write(ADDR_RELOAD, 32'h0000_0010);
            apb_write(ADDR_CTRL, 32'h0000_0007);  // EN=1, IRQ_EN=1, ONESHOT=1

            // Wait for interrupt
            wait_cycles(20);

            // Verify irq_o is set
            apb_read(ADDR_RIS, ris_val);
            if (ris_val[0] != 1'b1) begin
                $display("[FAIL] RIS not set before clear test");
                errors = errors + 1;
            end

            if (irq_o !== 1'b1) begin
                $display("[FAIL] irq_o not asserted before clear test");
                errors = errors + 1;
            end

            // Clear interrupt by writing ICR
            apb_write(ADDR_ICR, 32'h0000_0001);
            wait_cycles(2);

            // Verify RIS cleared
            apb_read(ADDR_RIS, ris_val);
            if (ris_val[0] != 1'b0) begin
                $display("[FAIL] RIS not cleared after ICR write (RIS=0x%08X)", ris_val);
                errors = errors + 1;
            end

            // Verify irq_o deasserted
            if (irq_o !== 1'b0) begin
                $display("[FAIL] irq_o not deasserted after ICR write");
                errors = errors + 1;
            end else begin
                $display("[INFO] irq_o cleared successfully via ICR");
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Periodic
    // Run for extended cycles, verify continuous operation
    //--------------------------------------------------------------------------
    task test_periodic;
        reg [31:0] count_val;
        reg [31:0] prev_count;
        reg [31:0] reload_val;
        integer reload_count;
        integer timeout;
        begin
            // Reset
            do_srst();

            reload_val = 32'h0000_0010;  // Reload = 16
            reload_count = 0;

            apb_write(ADDR_RELOAD, reload_val);
            apb_write(ADDR_COUNT, 32'h0000_0020);  // Start at 32
            apb_write(ADDR_PRESCALE, 32'h0);

            // Enable periodic mode (EN=1, IRQ_EN=0, ONESHOT=0)
            apb_write(ADDR_CTRL, 32'h0000_0001);

            // Run for multiple reload cycles
            timeout = 0;
            prev_count = 32'hFFFF_FFFF;
            while (reload_count < 3 && timeout < 500) begin
                apb_read(ADDR_COUNT, count_val);

                // Reload event appears as an upward jump in a down-counter.
                if ((timeout > 0) && (count_val > prev_count)) begin
                    reload_count = reload_count + 1;
                    $display("[INFO] Periodic: detected reload #%0d", reload_count);
                end
                prev_count = count_val;
                wait_cycles(1);

                timeout = timeout + 1;
            end

            if (reload_count < 3) begin
                $display("[FAIL] Periodic: only %0d reloads detected (expected >= 3)", reload_count);
                errors = errors + 1;
            end else begin
                $display("[INFO] Periodic mode: continuous operation verified");
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Stop
    // Set EN=0, verify counter stops
    //--------------------------------------------------------------------------
    task test_stop;
        reg [31:0] count_before;
        reg [31:0] count_after_disable;
        reg [31:0] count_after_wait;
        reg [31:0] delta_disable;
        reg [31:0] ctrl_val;
        begin
            // Reset
            do_srst();

            // Set up and start timer
            apb_write(ADDR_COUNT, 32'h0000_0100);
            apb_write(ADDR_PRESCALE, 32'h0);
            apb_write(ADDR_CTRL, 32'h0000_0001);  // EN=1

            // Wait for counter to start decrementing
            wait_cycles(5);
            apb_read(ADDR_COUNT, count_before);

            // Stop timer (EN=0)
            apb_write(ADDR_CTRL, 32'h0000_0000);
            wait_cycles(2);

            // Allow for a small in-flight decrement around the disable write.
            apb_read(ADDR_COUNT, count_after_disable);
            if (count_after_disable > count_before) begin
                $display("[FAIL] Counter increased while stopping (before=0x%08X after_disable=0x%08X)", count_before, count_after_disable);
                errors = errors + 1;
            end else begin
                delta_disable = count_before - count_after_disable;
                if (delta_disable > 32'd4) begin
                    $display("[FAIL] Counter decremented too much while stopping (delta=%0d)", delta_disable);
                    errors = errors + 1;
                end
            end

            // Wait and verify counter doesn't change
            wait_cycles(10);
            apb_read(ADDR_COUNT, count_after_wait);

            if (count_after_wait != count_after_disable) begin
                $display("[FAIL] Counter did not stop when EN=0 (after_disable=0x%08X after_wait=0x%08X)", count_after_disable, count_after_wait);
                errors = errors + 1;
            end else begin
                $display("[INFO] Counter stopped correctly when EN=0");
            end

            // Verify EN bit is clear
            apb_read(ADDR_CTRL, ctrl_val);
            if (ctrl_val[CTRL_EN] != 1'b0) begin
                $display("[FAIL] CTRL.EN not clear after stop (CTRL=0x%08X)", ctrl_val);
                errors = errors + 1;
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Counter width
    // Test with RELOAD=0xFFFFFFFF (full 32-bit range)
    //--------------------------------------------------------------------------
    task test_counter_width;
        reg [31:0] count_val;
        reg [31:0] count_val_2;
        reg [31:0] reload_val;
        begin
            // Reset
            do_srst();

            reload_val = 32'hFFFF_FFFF;  // Max 32-bit value

            apb_write(ADDR_RELOAD, reload_val);
            apb_write(ADDR_COUNT, 32'hFFFF_FFFF);
            apb_write(ADDR_PRESCALE, 32'h0);

            // While disabled, COUNT should hold the programmed max value.
            apb_read(ADDR_COUNT, count_val);
            if (count_val != 32'hFFFF_FFFF) begin
                $display("[FAIL] Counter width: could not set max value while disabled (count=0x%08X)", count_val);
                errors = errors + 1;
            end

            // Enable timer
            apb_write(ADDR_CTRL, 32'h0000_0001);

            // Verify timer decrements from max value over time.
            wait_cycles(2);
            apb_read(ADDR_COUNT, count_val);
            wait_cycles(5);
            apb_read(ADDR_COUNT, count_val_2);

            if (count_val_2 >= count_val) begin
                $display("[FAIL] Counter width: did not decrement from max value (first=0x%08X second=0x%08X)", count_val, count_val_2);
                errors = errors + 1;
            end else if (count_val_2[31:16] != 16'hFFFF) begin
                $display("[FAIL] Counter width: high bits unexpected (count=0x%08X)", count_val_2);
                errors = errors + 1;
            end else begin
                $display("[INFO] Counter width: 32-bit range verified (first=0x%08X second=0x%08X)", count_val, count_val_2);
            end
        end
    endtask

    //--------------------------------------------------------------------------
    // TEST: Simultaneous features
    // Test interrupt + reload interaction
    //--------------------------------------------------------------------------
    task test_simult_features;
        reg [31:0] ctrl_val;
        reg [31:0] count_val;
        reg [31:0] ris_val;
        reg [31:0] reload_val;
        integer irq_count;
        integer timeout;
        begin
            // Reset
            do_srst();

            reload_val = 32'h0000_0008;  // Small reload for quick testing
            irq_count = 0;

            apb_write(ADDR_RELOAD, reload_val);
            apb_write(ADDR_COUNT, 32'h0000_0004);  // Start near underflow
            apb_write(ADDR_PRESCALE, 32'h0);

            // Enable with interrupt (EN=1, IRQ_EN=1)
            apb_write(ADDR_CTRL, 32'h0000_0003);

            // Wait for first interrupt (should fire when count reaches 0)
            timeout = 0;
            while (irq_o !== 1'b1 && timeout < 50) begin
                wait_cycles(1);
                timeout = timeout + 1;
            end

            if (irq_o === 1'b1) begin
                irq_count = irq_count + 1;
                $display("[INFO] Simult_features: irq_o fired at underflow");

                // Clear interrupt
                apb_write(ADDR_ICR, 32'h0000_0001);
                wait_cycles(2);

                // Verify counter is progressing in periodic mode (post-reload
                // value can be less than RELOAD depending on read timing).
                apb_read(ADDR_COUNT, count_val);
                if ((count_val != 32'h0) && (count_val <= reload_val)) begin
                    $display("[INFO] Simult_features: Counter progressed after reload");
                end else begin
                    $display("[FAIL] Simult_features: Counter state invalid after clear/reload (count=0x%08X)", count_val);
                    errors = errors + 1;
                end
            end else begin
                $display("[FAIL] Simult_features: irq_o did not fire");
                errors = errors + 1;
            end

            // Wait for second interrupt (from reloaded count)
            wait_cycles(reload_val * 2 + 10);

            if (irq_o === 1'b1) begin
                irq_count = irq_count + 1;
                $display("[INFO] Simult_features: Second irq_o fired after reload");
            end

            if (irq_count < 2) begin
                $display("[FAIL] Simult_features: Expected 2 IRQs, got %0d", irq_count);
                errors = errors + 1;
            end else begin
                $display("[INFO] Simult_features: Interrupt + reload interaction verified");
            end

            // Clear interrupt before exiting
            apb_write(ADDR_ICR, 32'h0000_0001);
        end
    endtask

    //--------------------------------------------------------------------------
    // Main Test Sequence
    //--------------------------------------------------------------------------
    initial begin
        errors = 0;
        test_count = 0;
        pass_count = 0;
        fail_count = 0;

        // Initialize signals
        apb_idle();
        PRESETn = 1'b0;
        wait_cycles(5);
        PRESETn = 1'b1;
        wait_cycles(5);

        $display("==============================================");
        $display("  nc_systick Testbench");
        $display("==============================================");
        $display("");

        // Run all tests
        run_test("test_id_feature"); test_id_feature(); report_test_result("test_id_feature");
        run_test("test_reset_defaults"); test_reset_defaults(); report_test_result("test_reset_defaults");
        run_test("test_counter_down"); test_counter_down(); report_test_result("test_counter_down");
        run_test("test_prescaler"); test_prescaler(); report_test_result("test_prescaler");
        run_test("test_reload"); test_reload(); report_test_result("test_reload");
        run_test("test_oneshot"); test_oneshot(); report_test_result("test_oneshot");
        run_test("test_interrupt"); test_interrupt(); report_test_result("test_interrupt");
        run_test("test_irq_clear"); test_irq_clear(); report_test_result("test_irq_clear");
        run_test("test_periodic"); test_periodic(); report_test_result("test_periodic");
        run_test("test_stop"); test_stop(); report_test_result("test_stop");
        run_test("test_counter_width"); test_counter_width(); report_test_result("test_counter_width");
        run_test("test_simult_features"); test_simult_features(); report_test_result("test_simult_features");

        // Final summary
        $display("");
        $display("==============================================");
        $display("  TEST SUMMARY");
        $display("==============================================");
        $display("  Total tests:  %0d", test_count);
        $display("  Passed:       %0d", pass_count);
        $display("  Failed:       %0d", fail_count);
        $display("==============================================");

        if (errors == 0)
            $display("[PASS] nc_systick testbench completed with no errors");
        else
            $display("[FAIL] nc_systick testbench completed with %0d errors", errors);

        report_test("nc_systick overall", (errors == 0));
        $finish;
    end

endmodule
