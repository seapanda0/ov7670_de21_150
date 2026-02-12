`timescale 1ns / 1ps

module vga_interface(
	input wire clk,rst_n,
	//asyn_fifo IO
	// input wire empty_fifo,
	output wire [18:0] r_addr,
	input wire[15:0] din,
	//VGA output
	output reg[4:0] vga_out_r,
	output reg[5:0] vga_out_g,
	output reg[4:0] vga_out_b,
	output wire vga_out_vs,vga_out_hs,
	output wire vga_out_blank
    );
	 //FSM state declarations
	//  localparam delay=0,
	// 				idle=1,
	// 				display=2;
					
	//  reg[1:0] state_q,state_d;
	 wire[11:0] pixel_x,pixel_y;
	 wire video_on;
	 assign vga_out_blank = video_on;
	 //register operations
	//  always @(posedge clk_out,negedge rst_n) begin
	// 	if(!rst_n) begin
	// 		state_q<=delay;
	// 	end
	// 	else begin
	// 		state_q<=state_d;
	// 	end
	//  end
	 
	 //FSM next-state logic
	//  always @* begin
	//  state_d=state_q;
	//  vga_out_r=0;
	//  vga_out_g=0;
	//  vga_out_b=0;
	// 	case(state_q)
	// 	  delay: if(pixel_x==1 && pixel_y==1) state_d=idle; //delay of one frame(33ms) needed to start up the camera
	// 		idle:  if(pixel_x==1 && pixel_y==0 && !empty_fifo) begin //wait for pixel-data coming from asyn_fifo 
	// 						vga_out_r=din[15:11]; 
	// 						vga_out_g=din[10:5];
	// 						vga_out_b=din[4:0];
	// 						rd_en=1;	
	// 						state_d=display;
	// 				end
	// 	display: if(pixel_x>=1 && pixel_x<=640 && pixel_y<480) begin //we will continue to read the asyn_fifo as long as current pixel coordinate is inside the visible screen(640x480) 
	// 					vga_out_r=din[15:11]; 
	// 					vga_out_g=din[10:5];
	// 					vga_out_b=din[4:0];
	// 					rd_en=1;	
	// 				end
	// 		idle: state_d=delay;
	// 	endcase
	//  end

	 always @(*) begin
		if(video_on) begin
			vga_out_r=din[15:11]; 
			vga_out_g=din[10:5];
			vga_out_b=din[4:0];
		end
		else begin
			vga_out_r=0;
	 		vga_out_g=0;
	 		vga_out_b=0;
		end
	 end	 
	 	
	//module instantiations
	vga_core m0
	(
		.clk(clk), //clock must be 25MHz for 640x480
		.rst_n(rst_n),  
		.hsync(vga_out_hs),
		.vsync(vga_out_vs),
		.video_on(video_on),
		.pixel_x(pixel_x),
		.pixel_y(pixel_y),
		.pixel_count(r_addr)
	);	

endmodule
