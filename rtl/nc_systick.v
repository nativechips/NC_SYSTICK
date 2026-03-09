`timescale 1ns/1ps
`default_nettype none

// Lightweight system tick timer (APB3)
module nc_systick (
    input  wire        PCLK,
    input  wire        PRESETn,
    input  wire [11:0] PADDR,
    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [31:0] PWDATA,
    output wire [31:0] PRDATA,
    output wire        PREADY,
    output wire        PSLVERR,
    output wire        irq_o
);

    // Register map
    localparam [11:0] ADDR_CTRL     = 12'h000;
    localparam [11:0] ADDR_PRESCALE = 12'h004;
    localparam [11:0] ADDR_RELOAD   = 12'h008;
    localparam [11:0] ADDR_COUNT    = 12'h00C;
    localparam [11:0] ADDR_RIS      = 12'h010;
    localparam [11:0] ADDR_ICR      = 12'h014;
    localparam [11:0] ADDR_FEATURE  = 12'hFF8;
    localparam [11:0] ADDR_ID       = 12'hFFC;

    wire apb_write = PSEL & PENABLE & PWRITE;
    wire apb_read  = PSEL & PENABLE & ~PWRITE;

    reg [2:0]  ctrl_reg;      // [0]=enable, [1]=irq_en, [2]=oneshot
    reg [15:0] prescale_reg;
    reg [15:0] prescale_cnt;
    reg [31:0] reload_reg;
    reg [31:0] count_reg;
    reg        irq_pending;

    // Tick occurs when prescaler counts to prescale_reg
    // When prescale_reg=0, tick every cycle (prescaler bypass)
    wire tick = (prescale_cnt == prescale_reg) || (prescale_reg == 16'h0);

    // Prescaler
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            prescale_cnt <= 16'b0;
        end else if (!ctrl_reg[0]) begin
            prescale_cnt <= 16'b0;
        end else if (tick) begin
            prescale_cnt <= 16'b0;
        end else begin
            prescale_cnt <= prescale_cnt + 16'b1;
        end
    end

    // Registers and counter
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            ctrl_reg     <= 3'b000;
            prescale_reg <= 16'b0;
            reload_reg   <= 32'b0;
            count_reg    <= 32'b0;
            irq_pending  <= 1'b0;
        end else begin
            // APB writes
            if (apb_write && (PADDR == ADDR_CTRL))
                ctrl_reg <= PWDATA[2:0];
            if (apb_write && (PADDR == ADDR_PRESCALE))
                prescale_reg <= PWDATA[15:0];
            if (apb_write && (PADDR == ADDR_RELOAD))
                reload_reg <= PWDATA;
            if (apb_write && (PADDR == ADDR_COUNT))
                count_reg <= PWDATA;

            // Clear IRQ pending
            if (apb_write && (PADDR == ADDR_ICR) && PWDATA[0])
                irq_pending <= 1'b0;

            // Timer tick
            if (ctrl_reg[0] && tick) begin
                if (count_reg == 32'b0) begin
                    // Counter underflow - set IRQ and reload
                    irq_pending <= 1'b1;
                    if (ctrl_reg[2]) begin
                        ctrl_reg[0] <= 1'b0; // oneshot: stop after underflow
                    end
                    count_reg <= reload_reg; // reload for next period
                end else begin
                    count_reg <= count_reg - 32'b1; // normal decrement
                end
            end
        end
    end

    // Read mux (ID/FEATURE checked first to ensure they work)
    assign PRDATA = apb_read ? (
        (PADDR == 12'hFFC)       ? 32'h53595354 :  // ID "SYST"
        (PADDR == 12'hFF8)       ? 32'h00001020 :  // FEATURE [15:8]=16, [7:0]=32
        (PADDR == ADDR_CTRL)     ? {29'b0, ctrl_reg} :
        (PADDR == ADDR_PRESCALE) ? {16'b0, prescale_reg} :
        (PADDR == ADDR_RELOAD)   ? reload_reg :
        (PADDR == ADDR_COUNT)    ? count_reg :
        (PADDR == ADDR_RIS)      ? {31'b0, irq_pending} :
        32'b0
    ) : 32'b0;

    assign irq_o   = irq_pending & ctrl_reg[1];
    assign PREADY  = 1'b1;
    assign PSLVERR = 1'b0;

endmodule

`default_nettype wire
