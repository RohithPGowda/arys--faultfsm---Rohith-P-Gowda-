//=====================================================
// Fault Detection FSM
// States: NORMAL -> WARNING -> FAULT -> SHUTDOWN
// Inputs: cell_voltage, current, temp_flags
// Features: debounce, persistence, masking, priority
//=====================================================

module fault_fsm #(
    parameter PERSIST_CYCLES = 4
)(
    input  wire        clk,
    input  wire        reset_n,
    input  wire [11:0] cell_voltage,
    input  wire [11:0] current,
    input  wire [1:0]  temp_flags,   // [0]=overtemp, [1]=undertemp
    input  wire [2:0]  mask,         // [0]=voltage, [1]=current, [2]=temp
    output reg  [1:0]  state         // 00=Normal, 01=Warning, 10=Fault, 11=Shutdown
);

    // FSM States
    localparam NORMAL   = 2'b00;
    localparam WARNING  = 2'b01;
    localparam FAULT    = 2'b10;
    localparam SHUTDOWN = 2'b11;

    // Thresholds (example values)
    localparam VOLT_MAX = 12'd4000;
    localparam VOLT_MIN = 12'd3000;
    localparam CURR_MAX = 12'd2000;

    reg [1:0] curr_state, next_state;
    reg [$clog2(PERSIST_CYCLES+1)-1:0] persist_cnt;
    reg fault_detected;

    // Fault detection with masking
    always @(*) begin
        fault_detected = 1'b0;
        if (!mask[0] && (cell_voltage > VOLT_MAX || cell_voltage < VOLT_MIN))
            fault_detected = 1'b1;
        if (!mask[1] && (current > CURR_MAX))
            fault_detected = 1'b1;
        if (!mask[2] && (temp_flags != 2'b00))
            fault_detected = 1'b1;
    end

    // Persistence counter
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            persist_cnt <= 0;
        else if (fault_detected)
            if (persist_cnt < PERSIST_CYCLES)
                persist_cnt <= persist_cnt + 1;
            else
                persist_cnt <= persist_cnt;
        else
            persist_cnt <= 0;
    end

    // State register
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            curr_state <= NORMAL;
        else
            curr_state <= next_state;
    end

    // Next state logic
    always @(*) begin
        next_state = curr_state;
        case (curr_state)
            NORMAL: begin
                if (persist_cnt > 0 && persist_cnt < PERSIST_CYCLES)
                    next_state = WARNING;
                else if (persist_cnt == PERSIST_CYCLES)
                    next_state = FAULT;
            end

            WARNING: begin
                if (persist_cnt == 0)
                    next_state = NORMAL;
                else if (persist_cnt == PERSIST_CYCLES)
                    next_state = FAULT;
            end

            FAULT: begin
                if (persist_cnt == 0)
                    next_state = NORMAL;
                else if (fault_detected && persist_cnt == PERSIST_CYCLES)
                    next_state = SHUTDOWN;  // escalate to shutdown
            end

            SHUTDOWN: begin
                next_state = SHUTDOWN; // latched until reset
            end
        endcase
    end

    // Output assignment
    always @(*) begin
        state = curr_state;
    end

endmodule
`timescale 1ns/1ps

module tb_fault_fsm();

    reg clk, reset_n;
    reg [11:0] cell_voltage;
    reg [11:0] current;
    reg [1:0]  temp_flags;
    reg [2:0]  mask;
    wire [1:0] state;

    // Instantiate DUT
    fault_fsm #(.PERSIST_CYCLES(4)) dut (
        .clk(clk),
        .reset_n(reset_n),
        .cell_voltage(cell_voltage),
        .current(current),
        .temp_flags(temp_flags),
        .mask(mask),
        .state(state)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to print state
    task show_state;
        begin
            $display("Time=%0t | Voltage=%0d | Current=%0d | Temp=%b | State=%b",
                      $time, cell_voltage, current, temp_flags, state);
        end
    endtask

    initial begin
        // VCD dump for waveform
        $dumpfile("fault_fsm_tb.vcd");
        $dumpvars(0, tb_fault_fsm);

        // Init
        clk = 0;
        reset_n = 0;
        cell_voltage = 12'd3500;
        current = 12'd1000;
        temp_flags = 2'b00;
        mask = 3'b000;

        #20 reset_n = 1;

        // Case 1: Normal operation
        repeat(5) begin
            @(posedge clk); show_state();
        end

        // Case 2: Transient spike (should trigger WARNING only, then recover)
        cell_voltage = 12'd4500; // overvoltage
        repeat(2) @(posedge clk); show_state();
        cell_voltage = 12'd3500; // back to normal
        repeat(5) @(posedge clk); show_state();

        // Case 3: Persistent fault (should escalate to FAULT)
        current = 12'd2500; // overcurrent
        repeat(6) @(posedge clk); show_state();
        current = 12'd1000; // back to normal
        repeat(6) @(posedge clk); show_state();

        // Case 4: Critical persistent fault (should go to SHUTDOWN)
        temp_flags = 2'b01; // overtemp
        repeat(8) @(posedge clk); show_state();

        // Case 5: Masking check (ignore voltage faults)
        mask = 3'b001; // mask voltage
        cell_voltage = 12'd4500; // overvoltage, should be ignored
        repeat(6) @(posedge clk); show_state();

        $finish;
    end
endmodule

