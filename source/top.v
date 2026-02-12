module ieee_cass_mmu(
    // OV7670
	input wire [7:0] CMOS_DB,

    input wire CMOS_PCLK,
    input wire CMOS_VSYNC,
    input wire CMOS_HSYNC,

    output wire CMOS_XCLK,
    output wire CMOS_PDWN,
    output wire CMOS_RET,

    inout wire CMOS_SCL,
    inout wire CMOS_SDA,
    
    input wire CLOCK_50,
	// VGA
	output wire [7:0] VGA_R, VGA_G, VGA_B,
	output wire VGA_HS, VGA_VS,
	output wire VGA_SYNC_N, VGA_BLANK_N, // Connected to ADV7123
	output wire VGA_CLK, // Clock for ADV7123

	// Debugging
	input wire [2:0] SW,
	input wire [3:0] KEY,
	output wire [8:0] LEDG,

	output wire [6:0] HEX0,
    output wire [6:0] HEX1,
    output wire [6:0] HEX2,
    output wire [6:0] HEX3,
    output wire [6:0] HEX4
);

    wire rst, clk_25, clk_24, clk_100;

	wire [18:0] r_addr, w_addr;
	wire [15:0] r_data, w_data;
	wire wr_en;
	
	assign CMOS_XCLK = clk_24;
	
	assign VGA_CLK = clk_25;
	assign VGA_SYNC_N = 0;

    assign rst = ~KEY[0];

    clock_24_25	m0(
	    .areset (rst),
	    .inclk0 (CLOCK_50),
	    .c0 (clk_24),
	    .c1 (clk_25),
	    .locked ()
	);

	clock_100 m1(
		.areset (rst),
		.inclk0 (CLOCK_50),
		.c0 (clk_100),
		.locked ()
	);

	memory m2 (
		.r_clk(clk_25),
		.r_address_19(r_addr),
		.r_data_out(r_data),

		.w_clk(clk_100),
		.w_en(wr_en),
		.w_data(w_data),
		.w_address_19(w_addr)
	);

	camera_interface m3 //control logic for retrieving data from camera, storing data to asyn_fifo, and  sending data to sdram
	(
		.clk_100(clk_100),
		.rst_n(~rst),
		.key(KEY[3:1]),
		//asyn_fifo IO
		.wr_en(wr_en),
		.w_addr(w_addr),
		.dout(w_data),
		//camera pinouts
		.cmos_pclk(CMOS_PCLK),
		.cmos_href(CMOS_HSYNC),
		.cmos_vsync(CMOS_VSYNC),
		.cmos_db(CMOS_DB),
		.cmos_sda(CMOS_SDA),
		.cmos_scl(CMOS_SCL), 
		.cmos_rst_n(CMOS_RET),
		.cmos_pwdn(CMOS_PDWN),
		//Debugging
		.led(LEDG[3:0])
    );

	vga_interface m4 //control logic for retrieving data from sdram, storing data to asyn_fifo, and sending data to vga
	 (
		.clk(clk_25),
		.rst_n(~rst),
		//asyn_fifo IO
		.din(r_data),
		.r_addr(r_addr),
		//VGA output
		.vga_out_r(VGA_R[7:3]),
		.vga_out_g(VGA_G[7:2]),
		.vga_out_b(VGA_B[7:3]),
		.vga_out_vs(VGA_VS),
		.vga_out_hs(VGA_HS),
		.vga_out_blank(VGA_BLANK_N)
    );
	 

	// assign r_addr = 18'd0;

	binary_to_7seg h0 (
		.bcd(r_data[3:0]),
		.display(HEX0)
	);

endmodule

module mux_5x16 (
    input  [15:0] in0,
    input  [15:0] in1,
    input  [15:0] in2,
    input  [15:0] in3,
    input  [15:0] in4,
    input  [2:0]  sel,
    output reg [15:0] out
);

    always @(*) begin
        case(sel)
            3'd0: out = in0;
            3'd1: out = in1;
            3'd2: out = in2;
            3'd3: out = in3;
            3'd4: out = in4;
            default: out = 16'b0;
        endcase
    end
endmodule

module mux_5x1 (
	input wire in,
    input wire [2:0] sel,
    output reg [4:0] out
);
    always @(*) begin
		out = 0;
        case(sel)
            3'd0: out[0] = in;
            3'd1: out[1] = in;
            3'd2: out[2] = in;
            3'd3: out[3] = in;
            3'd4: out[4] = in;
        endcase
    end
endmodule

module addr_decoder_19to16 (
	input wire [18:0] addr_in_19,
	output reg [15:0] addr_out_16,
	output reg [2:0] mem_sel
);
	always @(*) begin
		if (addr_in_19 < 19'd65536) begin
			addr_out_16 = addr_in_19[15:0];
			mem_sel = 3'd0;
		end 
		else if (addr_in_19 < 19'd131072) begin
			addr_out_16  = addr_in_19-65536;
			mem_sel = 3'd1;
		end 
		else if (addr_in_19 < 19'd196608) begin
			addr_out_16  = addr_in_19-131072;
			mem_sel = 3'd2;
		end
		else if (addr_in_19 < 19'd262144) begin
			addr_out_16  = addr_in_19-196608; 
			mem_sel = 3'd3;
		end 
		else if (addr_in_19 < 19'd327680) begin
			addr_out_16  = addr_in_19-262144;
			mem_sel = 3'd4;
		end 
		else begin
			addr_out_16 = 16'b0;
			mem_sel = 3'b111;
		end
	end
endmodule

module memory (
	input wire r_clk,
	input wire [18:0] r_address_19,
	output wire [15:0] r_data_out,

	input wire w_clk,
	input wire w_en,
	input wire [15:0] w_data,
	input wire [18:0] w_address_19
);

	wire [15:0] r_address;
	wire [15:0] r_data [4:0];
	wire [2:0] r_sel;
	reg [2:0] r_sel_d;
	reg [15:0] r_address_q;

	wire [15:0] w_address;
	wire [2:0] w_sel;
	wire [4:0] w_en_5;

	addr_decoder_19to16 read_decoder (
		.addr_in_19(r_address_19),
		.addr_out_16(r_address),
		.mem_sel(r_sel)
	);
	
	// register read bank select and read address together to align RAM rdaddress and mux select
	always @(posedge r_clk) begin
		r_sel_d <= r_sel;
		r_address_q <= r_address;
	end

	addr_decoder_19to16 write_decoder (
		.addr_in_19(w_address_19),
		.addr_out_16(w_address),
		.mem_sel(w_sel)
	);

	mux_5x1 write_en_mux (
		.in(w_en),
		.sel(w_sel),
		.out(w_en_5)
	);

	mux_5x16 r_data_out_mux (
		.in0(r_data[0]),
		.in1(r_data[1]),
		.in2(r_data[2]),
		.in3(r_data[3]),
		.in4(r_data[4]),
		.sel(r_sel_d),
		.out(r_data_out)
	);

	ram	r0 (
		.data (w_data),
		.rdaddress (r_address_q),
		.rdclock (r_clk),
		.wraddress (w_address),
		.wrclock (w_clk),
		.wren (w_en_5[0]),
		.q (r_data[0])
	);
	ram	r1 (
		.data (w_data),
		.rdaddress (r_address_q),
		.rdclock (r_clk),
		.wraddress (w_address),
		.wrclock (w_clk),
		.wren (w_en_5[1]),
		.q (r_data[1])
	);
	ram	r2 (
		.data (w_data),
		.rdaddress (r_address_q),
		.rdclock (r_clk),
		.wraddress (w_address),
		.wrclock (w_clk),
		.wren (w_en_5[2]),
		.q (r_data[2])
	);
	ram	r3 (
		.data (w_data),
		.rdaddress (r_address_q),
		.rdclock (r_clk),
		.wraddress (w_address),
		.wrclock (w_clk),
		.wren (w_en_5[3]),
		.q (r_data[3])
	);
	ram	r4 (
		.data (w_data),
		.rdaddress (r_address_q),
		.rdclock (r_clk),
		.wraddress (w_address),
		.wrclock (w_clk),
		.wren (w_en_5[4]),
		.q (r_data[4])
	);
endmodule