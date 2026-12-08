module spi_slave_control_select_tb();
    reg PCLK = 1'b0;
    reg PRESETn;
    reg [1:0] spi_mode;
    reg mstr;
    reg spiswai;

    reg send_data;
    reg [11:0] BaudRateDivisor;

    wire ss;
    wire receive_data;
    wire tip;

    spi_slave_control_select ssc(       .PRESET_n(PRESETn),
				.PCLK(PCLK),
				.spi_mode_i(spi_mode),
				.mstr_i(mstr),
				.spiswai_i(spiswai),
				.BaudRateDivisor_i(BaudRateDivisor),
				.ss_o(ss),
				.send_data_i(send_data),
				.receive_data_o(receive_data),
				.tip_o(tip)
				);
    always #5 PCLK = ~PCLK;
    task reset;
	begin
	    #10;
	    PRESETn = 1'b0;
	    #10;
	    PRESETn = 1'b1;
	end
    endtask

    task ss_generation;
	begin
	    spi_mode = 2'b00;
	    send_data = 1'b1;
	    mstr = 1'b1;
	    spiswai = 1'b0;
	    BaudRateDivisor = 12'h6;
		 @(posedge PCLK);      // pulse for exactly one clock
        send_data = 1'b0;

	end
    endtask

    //slave is deselected in stopmode
    task ss_generation_stop;
	begin
	    spi_mode = 2'b10;
	    send_data = 1'b0;
	end
    endtask

    initial 
	begin
	    reset;
	    #10;
	    ss_generation;
	    #400;
	    ss_generation_stop;
	    #200 $finish();
	end

endmodule




























				