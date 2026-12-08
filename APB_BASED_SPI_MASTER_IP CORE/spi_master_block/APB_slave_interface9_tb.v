module APB_slave_interface9_tb;

    parameter WIDTH      = 8;
    parameter ADDR_WIDTH = 3;

    // register addresses
    localparam ADDR_CR1 = 3'b000;
    localparam ADDR_CR2 = 3'b001;
    localparam ADDR_BR  = 3'b010;
    localparam ADDR_SR  = 3'b011;
    localparam ADDR_DR  = 3'b101;

    reg pclk, preset_n;
    reg PWRITE_i, PSEL_i, PENABLE_i;
    reg [WIDTH-1:0]      PWDATA_i;
    reg [ADDR_WIDTH-1:0] PADDR_i;
    reg ss_i, receive_data_i;
    reg [WIDTH-1:0]      data_miso_i;

    // tip_i just follows ss_i: ss_i is active-low, so whenever the
    // slave is selected (ss_i = 0), tip_i = 1 (transfer in progress).
    wire tip_i = ~ss_i;

    wire [WIDTH-1:0] PRDATA_o;
    wire mstr_o, cpol_o, cpha_o, lsbfe_o, spiswai_o;
    wire [ADDR_WIDTH-1:0] spr_o, sppr_o;
    wire spi_interrupt_request_o;
    wire PREADY_o, PSLVERR_o;
    wire send_data_o;
    wire [WIDTH-1:0] data_mosi_o;
    wire [1:0] spi_mode_o;

    //------------------------------------------------------------------
    apb_slave9 #(.WIDTH(WIDTH),. addr_width(ADDR_WIDTH)) apb (
	 .pclk(pclk), .preset_n(preset_n),
        .PADDR_i(PADDR_i), .PWRITE_i(PWRITE_i),
        .PSEL_i(PSEL_i), .PENABLE_i(PENABLE_i),
        .PWDATA_i(PWDATA_i), .ss_i(ss_i), .data_miso_i(data_miso_i),
        .receive_data_i(receive_data_i), .tip_i(tip_i),
        .PRDATA_o(PRDATA_o), .mstr_o(mstr_o),
        .cpol_o(cpol_o), .cpha_o(cpha_o), .lsbfe_o(lsbfe_o),
        .spiswai_o(spiswai_o), .spr_o(spr_o), .sppr_o(sppr_o),
        .spi_interrupt_request_o(spi_interrupt_request_o),
        .PREADY_o(PREADY_o), .PSLVERR_o(PSLVERR_o),
        .send_data_o(send_data_o), .data_mosi_o(data_mosi_o),
        .spi_mode_o(spi_mode_o)
    );

    always #5 pclk = ~pclk;

    //------------------------------------------------------------------
    task reset;
        begin
            pclk     = 1'b0;
            preset_n = 1'b0;
            @(negedge pclk);
            preset_n = 1'b1;
        end
    endtask

    task initialize;
        begin
            PADDR_i        = 3'b000;
            PWRITE_i       = 1'b0;
            PSEL_i         = 1'b0;
            PENABLE_i      = 1'b0;
            PWDATA_i       = 8'b0;
            ss_i           = 1'b1;   // deselected -> tip_i = 0
            receive_data_i = 1'b0;
            data_miso_i    = 8'b0;
        end
    endtask

    // one APB write transaction: IDLE -> SETUP -> ENABLE
    task apb_write(input [2:0] addr, input [7:0] wdata);
        begin
            @(negedge pclk);
            PADDR_i   = addr;
            PWRITE_i  = 1'b1;
            PSEL_i    = 1'b1;
            PENABLE_i = 1'b0;
            PWDATA_i  = wdata;

            @(negedge pclk);          // SETUP phase
            PENABLE_i = 1'b1;

            @(negedge pclk);          // ENABLE phase, write happens here

            PSEL_i    = 1'b0;
            PENABLE_i = 1'b0;
        end
    endtask

    // one APB read transaction: IDLE -> SETUP -> ENABLE
    task apb_read(input [2:0] addr);
        begin
            @(negedge pclk);
            PADDR_i   = addr;
            PWRITE_i  = 1'b0;
            PSEL_i    = 1'b1;
            PENABLE_i = 1'b0;

            @(negedge pclk);          // SETUP phase
            PENABLE_i = 1'b1;

            @(negedge pclk);          // ENABLE phase, PRDATA_o valid here
            $display("[%0t] Read addr=%0d -> PRDATA_o = %b (%0d)", $time, addr, PRDATA_o, PRDATA_o);

            PSEL_i    = 1'b0;
            PENABLE_i = 1'b0;
        end
    endtask

    //------------------------------------------------------------------
    initial begin
        reset;
        initialize;
        #10;

        // 1) write CR1: SPIE=1,SPE=1,SPTIE=1,MSTR=1,CPOL=0,CPHA=0,SSOE=0,LSBFE=0
        apb_write(ADDR_CR1, 8'b1111_0000);
        #10;

        // 2) write CR2 (only bits 1 and 4 are actually kept, due to the mask)
        apb_write(ADDR_CR2, 8'b1100_0010);
        #10;

        // 3) write BR
        apb_write(ADDR_BR, 8'b0010_0111);
        #10;

        // 4) write DR (byte to transmit) - should auto-shift to data_mosi_o
        //    one clock cycle after the write.
        apb_write(ADDR_DR, 8'b1100_1111);
        #10;
        $display("[%0t] After DR write: send_data_o=%b, data_mosi_o=%b",
                   $time, send_data_o, data_mosi_o);

        // wait a few extra clock cycles so the TX pulse fully settles
        // back to 0 before we start the RX side - keeps TX and RX
        // clearly separated in time instead of back-to-back.
        #30;
        $display("[%0t] TX settled: send_data_o=%b (expect 0)", $time, send_data_o);

        // 5) begin a transfer: pull ss_i low -> tip_i (=~ss_i) goes high
        ss_i = 1'b0;
        #10;
        $display("[%0t] ss_i=%b, tip_i=%b (expect tip_i=1)", $time, ss_i, tip_i);

        // a couple more cycles before the RX byte actually lands, so
        // "transfer started" and "byte received" are visibly separate
        #20;

        // 6) simulate SPI receiving a byte from the slave
        data_miso_i    = 8'hFF;
        receive_data_i = 1'b1;
        #10;
        receive_data_i = 1'b0;
        #10;

        $display("[%0t] After receive: spi_interrupt_request_o=%b", $time, spi_interrupt_request_o);

        // 7) end the transfer: ss_i high -> tip_i goes low again
        ss_i = 1'b1;
        #10;
        $display("[%0t] ss_i=%b, tip_i=%b (expect tip_i=0)", $time, ss_i, tip_i);
        #10;

        // -----------------------------------------------------------------
        // 8) Final read-back pass, in strict ascending address order, so the
        //    PADDR_i waveform reads cleanly as 0 -> 1 -> 2 -> 3 -> 5.
        //    All writes/stimulus above have already completed, so this pass
        //    also shows the final settled contents of every register
        //    (SR/DR reflect the post-transfer state, i.e. SPIF set, DR=0xFF).
        // -----------------------------------------------------------------
        $display("---- Final ascending-address readback pass ----");
        apb_read(ADDR_CR1);   // addr 0
        #10;
        apb_read(ADDR_CR2);   // addr 1
        #10;
        apb_read(ADDR_BR);    // addr 2
        #10;
        apb_read(ADDR_SR);    // addr 3  (SPIF should be set here)
        #10;
        apb_read(ADDR_DR);    // addr 5  (should return 8'hFF, also clears SPIF)
        #10;

        #50;
        $finish;
    end

 
endmodule