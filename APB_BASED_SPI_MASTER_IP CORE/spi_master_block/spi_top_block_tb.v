`timescale 1ns/1ps

module spi_top_block_tb();
    reg         pclk;
    reg         preset_n;
    reg  [2:0]  paddr_i;
    reg         pwrite_i;
    reg         psel_i;
    reg         penable_i;
    reg  [7:0]  pwdata_i;
    wire [7:0]  prdata_o;
    wire        pready_o;
    wire        pslverr_o;
    wire        sclk_o;
    wire        mosi_o;
    wire        ss_o;
    reg         miso_i;
    wire        spi_int_req_o;

    // Instantiation updated to match SPI_TOP exactly:
    //  - module name: spi_top_block -> SPI_TOP
    //  - preset_n -> PRESETn (different name, not just case)
    //  - spi_int_req_o -> SPI_INTERRUPT_RQST_O (different name, not just case)
    //  - all other ports: same name, uppercase
    SPI_TOP DUT(
        .PCLK(pclk),
        .PRESETn(preset_n),
        .PADDR_I(paddr_i),
        .PWRITE_I(pwrite_i),
        .PSEL_I(psel_i),
        .PENABLE_I(penable_i),
        .PWDATA_I(pwdata_i),
        .PRDATA_O(prdata_o),
        .PREADY_O(pready_o),
        .PSLVERR_O(pslverr_o),
        .SCLK_O(sclk_o),
        .MOSI_O(mosi_o),
        .SS_O(ss_o),
        .MISO_I(miso_i),
        .SPI_INTERRUPT_RQST_O(spi_int_req_o)
    );

    integer i;

    initial begin
        pclk = 0;
        forever #5 pclk = ~pclk;
    end

    task initialize();
        begin
            @(negedge pclk)
            psel_i    = 0;
            penable_i = 0;
            pwrite_i  = 0;
            miso_i    = 0;
            paddr_i   = 0;
            pwdata_i  = 0;
        end
    endtask

    task reset();
        begin
            //	@(negedge pclk)
            preset_n  = 0;
            @(negedge pclk)
            preset_n = 1;
        end
    endtask

    task apb_write(input [2:0] addr, input [7:0] data);
        begin
            paddr_i   = addr;
            pwdata_i  = data;
            pwrite_i  = 1;
            psel_i    = 1;
            penable_i = 0;

            @(negedge pclk);
            penable_i = 1;

            @(negedge pclk);
            wait(pready_o);
            //  psel_i    = 0;
            penable_i = 0;
            //  pwrite_i  = 0;
            @(negedge pclk);

        end
    endtask

    task apb_read(input [2:0] addr);
        begin
            paddr_i   = addr;
            pwrite_i  = 0;
            psel_i    = 1;
            penable_i = 0;

            @(negedge pclk);
            penable_i = 1;

            @(negedge pclk);
            wait(pready_o);
            $display("READ @ %0d = %0h", addr, prdata_o);
            psel_i    = 0;
            penable_i = 0;
            @(negedge pclk);

        end
    endtask
/*
    task in_0(input [7:0]a);
        begin
            wait(!ss_o)
            //	@(negedge sclk_o)
            for(i=0; i<8; i=i+1)
                begin
                    @(negedge sclk_o);
                    miso_i=a[i];

                end
        end
    endtask
*/


task in_0(input [7:0] a);
    begin
        wait(!ss_o);

        // Send first bit before first rising edge
        miso_i = a[7];

        for(i=6; i>=0; i=i-1)
        begin
            @(negedge sclk_o);
            miso_i = a[i];
        end
    end
endtask



    task in_1(input [7:0]a);
        begin
            wait(!ss_o)
            //	miso_i=a[0];
            //    	@(posedge sclk_o);
            for(i=0; i<8; i=i+1)
                begin
                    @(posedge sclk_o);
                    miso_i<=a[i];

                end
        end
    endtask

    initial
        begin
            initialize();
            reset();

            apb_write(3'b000, 8'b01010000);  // CR1
            apb_write(3'b010, 8'b00000010);  // BR step
            apb_write(3'b101, 8'b10100101);        // Write data A5

            in_1(8'b01010101);

            /*#50 miso_i = 1;
            #40 miso_i = 0;
            #40 miso_i = 1;
            #40 miso_i = 1;
            #40 miso_i = 0;
            #40 miso_i = 0;
            #40 miso_i = 1;
            #40 miso_i = 0;*/

            #100 apb_read(3'b101);   // Should read received byte

            #200 $finish;
        end

endmodule