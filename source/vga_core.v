`timescale 1ns / 1ps

module vga_core(
    input wire clk,
    input wire rst_n,          // 25 MHz for 640x480@60Hz
    output wire hsync,
    output wire vsync,
    output reg  video_on,
    output wire [11:0] pixel_x,
    output wire [11:0] pixel_y,
    output reg  [18:0] pixel_count
);

    // 640x480 @ 60 Hz timing
    localparam HD   = 640;  // horizontal display
    localparam HR   = 16;   // right border
    localparam HRet = 96;   // hsync
    localparam HL   = 48;   // left border

    localparam VD   = 480;  // vertical display
    localparam VB   = 10;   // bottom border
    localparam VRet = 2;    // vsync
    localparam VT   = 33;   // top border

    reg [11:0] hctr_q = 0;
    reg [11:0] vctr_q = 0;

    reg hsync_q = 1;
    reg vsync_q = 1;

    //---------------------------------------
    // Counters
    //---------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hctr_q <= 0;
            vctr_q <= 0;
        end else begin
            if (hctr_q == HD+HR+HRet+HL-1) begin
                hctr_q <= 0;
                if (vctr_q == VD+VB+VRet+VT-1)
                    vctr_q <= 0;
                else
                    vctr_q <= vctr_q + 1;
            end else begin
                hctr_q <= hctr_q + 1;
            end
        end
    end

    //---------------------------------------
    // Video on region
    //---------------------------------------
    always @(posedge clk) begin
        video_on <= (hctr_q < HD) && (vctr_q < VD);
    end

    //---------------------------------------
    // Memory address generation
    //---------------------------------------
    always @(posedge clk) begin
        if (video_on)
            pixel_count <= (vctr_q * HD) + hctr_q;
        else
            pixel_count <= 19'd0;
    end

    //---------------------------------------
    // Sync signals
    //---------------------------------------
    always @(posedge clk) begin
        hsync_q <= ~((hctr_q >= HD+HR) && (hctr_q < HD+HR+HRet));
        vsync_q <= ~((vctr_q >= VD+VB) && (vctr_q < VD+VB+VRet));
    end

    assign hsync = hsync_q;
    assign vsync = vsync_q;

    assign pixel_x = hctr_q;
    assign pixel_y = vctr_q;

endmodule
