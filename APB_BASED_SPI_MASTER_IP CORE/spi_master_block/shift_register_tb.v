module baudrate_generator(
input pclk,
input preset_n,
input  [1:0] spi_mode_i,
input spiswai_i,
input [2:0]sppr_i,
input [2:0]spr_i,
input cpol_i,
input cpha_i,
input ss_i,
output reg sclk_o,
output reg miso_receive_sclk_o,
output reg miso_receive_sclk0_o,
output reg mosi_send_sclk_o,
output reg mosi_send_sclk0_o,
output [11:0]BaudrateDivisor_o);
//
wire pre_sclk;
reg [11:0] count;


//Baudrate
assign BaudrateDivisor_o=((sppr_i+1)*(2**(spr_i+1)));

//pre_sclk
assign pre_sclk=cpol_i?1'b1:1'b0;


//sclk
always@(posedge pclk)
begin
if(!preset_n)
begin
sclk_o<=pre_sclk;
count<=0;
end
else
if((~ss_i)&&(~spiswai_i)&&(spi_mode_i==2'b00||spi_mode_i==2'b01))
begin
  if(count==(BaudrateDivisor_o/2)-1'b1)
begin
sclk_o<=~sclk_o;
count<=0;
end
else
begin
count<=count+1;
end
end
else if(ss_i)
begin
sclk_o<=pre_sclk;
count<=0;
end 
end 



//flag to receive (miso)
always@(posedge pclk)
begin
if(!preset_n)
begin
miso_receive_sclk_o<=0;
miso_receive_sclk0_o<=0;
end
else 
begin
 //Make both flags 0 every PCLK cycle
        miso_receive_sclk_o  <= 0;
        miso_receive_sclk0_o <= 0;
//negedge of sclk
 if((!cpha_i&&cpol_i)||(cpha_i&&!cpol_i))
begin
if(sclk_o)
if(count==(BaudrateDivisor_o/2)-2'b01)
miso_receive_sclk0_o<=1;// if count is equal to baudrate then flag high ,sclk_o=1
else
miso_receive_sclk0_o<=0;// flag is low,sclk_o=1
else
miso_receive_sclk0_o<=0;//flag is low,sclk_o=0
end
else
begin
//posedge of sclk
if(~sclk_o)
if(count==BaudrateDivisor_o/2-2'b01)
miso_receive_sclk_o<=1;
else
miso_receive_sclk_o<=0;
else
miso_receive_sclk_o<=0;
end
end
end


//flag to send(mosi)
always@(posedge pclk or negedge preset_n)
begin
if(!preset_n)
begin
mosi_send_sclk0_o<=0;
mosi_send_sclk_o<=0;
end
else
begin 
//Make both flags 0 every PCLK cycle
        mosi_send_sclk_o  <= 0;
        mosi_send_sclk0_o <= 0;
//negedge of sclk
 if((!cpha_i&&cpol_i)||(cpha_i&&!cpol_i))
begin
if(sclk_o)
if(count==BaudrateDivisor_o/2-2'b10)
mosi_send_sclk0_o<=1;
else
mosi_send_sclk0_o<=0;
else
mosi_send_sclk0_o<=0;
end
else
begin
//posedge of sclk
if(~sclk_o)
if(count==BaudrateDivisor_o/2-2'b10)
mosi_send_sclk_o<=1;
else
mosi_send_sclk_o<=0;
else
mosi_send_sclk_o<=0;
end
end
end
endmodule
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////

module shift_register_tb;

     parameter DATA_WIDTH = 8;

    reg         pclk, preset_n;
    reg  [1:0]  spi_mode_i;
    reg        spiswai_i;
    reg  [2:0]  sppr_i, spr_i;
    reg         cpol_i, cpha_i, ss_i;

    reg         send_data_i, lsbfe_i, receive_data_i;
    reg  [DATA_WIDTH-1:0] data_mosi_i;
    reg         miso_i;

    wire      sclk_o;
    wire       miso_receive_sclk_o,miso_receive_sclk0_o,mosi_send_sclk0_o, mosi_send_sclk_o;
    wire [11:0]BaudrateDivisor_o;
    wire [DATA_WIDTH-1:0]data_miso_o;
    wire        mosi_o;
    //--------------------------------------------------
    // BAUDRATE GENERATOR
    //--------------------------------------------------

    baudrate_generator BAUD_GEN_INST
    (
        .pclk(pclk),
        .preset_n(preset_n),

        .spi_mode_i(spi_mode_i),
        .spiswai_i(spiswai_i),

        .sppr_i(sppr_i),
        .spr_i(spr_i),

        .cpol_i(cpol_i),
        .cpha_i(cpha_i),

        .ss_i(ss_i),

        .sclk_o(sclk_o),

        .miso_receive_sclk_o(miso_receive_sclk_o),
        .miso_receive_sclk0_o(miso_receive_sclk0_o),

        .mosi_send_sclk_o(mosi_send_sclk_o),
        .mosi_send_sclk0_o(mosi_send_sclk0_o),

        .BaudrateDivisor_o(BaudrateDivisor_o)
    );


    //--------------------------------------------------
    // SHIFT REGISTER
    //--------------------------------------------------

    shift_register shifter
    (
        .pclk(pclk),

        .preset_n(preset_n),

        .ss_i(ss_i),

        .send_data_i(send_data_i),

        .lsbfe_i(lsbfe_i),

        .cpha_i(cpha_i),
        .cpol_i(cpol_i),

        .miso_receive_sclk_i(miso_receive_sclk_o),
        .miso_receive_sclk0_i(miso_receive_sclk0_o),

        .mosi_send_sclk_i(mosi_send_sclk_o),
        .mosi_send_sclk0_i(mosi_send_sclk0_o),

        .data_mosi_i(data_mosi_i),

        .miso_i(miso_i),

        .receive_data_i(receive_data_i),

        .mosi_o(mosi_o),

        .data_miso_o(data_miso_o)
    );


    //--------------------------------------------------
    // PCLK GENERATION
    //--------------------------------------------------

    initial
    begin
        pclk = 1'b0;
    end

    always
    begin
        #5 pclk = ~pclk;
    end


    //--------------------------------------------------
    // RESET TASK
    //--------------------------------------------------

    task reset;
    begin

        preset_n  = 1'b0;
     

        repeat(2)
            @(posedge pclk);

        preset_n  = 1'b1;
      

        @(posedge pclk);

    end
    endtask


    //--------------------------------------------------
    // INITIALIZE TASK
    //--------------------------------------------------

    task initialize;
    begin

        preset_n       = 1'b1;
       

        ss_i           = 1'b1;

        spi_mode_i     = 2'b00;
        spiswai_i      = 1'b0;

        sppr_i         = 3'd0;
        spr_i          = 3'd2;

        lsbfe_i        = 1'b0;

        cpha_i         = 1'b0;
        cpol_i         = 1'b0;

        miso_i         = 1'b0;

        send_data_i    = 1'b0;
        receive_data_i = 1'b0;

        data_mosi_i    = 8'd0;

    end
    endtask


    //--------------------------------------------------
    // BAUD GENERATOR CONFIGURATION
    //--------------------------------------------------

    task baud_gen;

        input [2:0] i;
        input [2:0] j;

        input       m;
        input       n;

    begin

        spi_mode_i = 2'b00;

        sppr_i = i;
        spr_i  = j;

        cpol_i = m;
        cpha_i = n;

        spiswai_i = 1'b0;

        // Keep slave deselected here.
        // Sample task will start the transfer.
        ss_i = 1'b1;

    end
    endtask


    //--------------------------------------------------
    // SAMPLE POSITIVE EDGE
    //
    // CPOL = 0
    // CPHA = 0
    //
    // SCLK idle = 0
    // Sample at POSITIVE edge
    //--------------------------------------------------

    task Sample_posedge;

    begin

        //--------------------------------------------------
        // LOAD DATA
        //--------------------------------------------------

        @(posedge pclk);

        send_data_i = 1'b1;

        data_mosi_i = 8'b1000_0011;


        //--------------------------------------------------
        // KEEP SEND HIGH FOR ONE CLOCK
        //--------------------------------------------------

        @(posedge pclk);

        send_data_i = 1'b0;


        //--------------------------------------------------
        // CONFIGURE SPI
        //--------------------------------------------------

        cpol_i = 1'b0;
        cpha_i = 1'b0;

        lsbfe_i = 1'b1;


        //--------------------------------------------------
        // START TRANSFER
        //--------------------------------------------------

        @(posedge pclk);

        ss_i = 1'b0;


        //--------------------------------------------------
        // WAIT FOR 8 POSITIVE EDGES
        //--------------------------------------------------

        repeat (8)
        begin
            @(posedge sclk_o);
        end


        //--------------------------------------------------
        // END TRANSFER
        //--------------------------------------------------

        @(posedge pclk);

        receive_data_i = 1'b1;

        ss_i = 1'b1;


        @(posedge pclk);

        receive_data_i = 1'b0;

    end

    endtask


    //--------------------------------------------------
    // SAMPLE NEGATIVE EDGE
    //
    // CPOL = 1
    // CPHA = 0
    //
    // SCLK idle = 1
    // Sample at NEGATIVE edge
    //--------------------------------------------------

    task Sample_negedge;

    begin

        //--------------------------------------------------
        // LOAD DATA
        //--------------------------------------------------

        @(posedge pclk);

        send_data_i = 1'b1;

        data_mosi_i = 8'b1011_1011;


        @(posedge pclk);

        send_data_i = 1'b0;


        //--------------------------------------------------
        // CONFIGURE SPI
        //--------------------------------------------------

        cpol_i = 1'b1;
        cpha_i = 1'b0;

        lsbfe_i = 1'b0;


        //--------------------------------------------------
        // START TRANSFER
        //--------------------------------------------------

        @(posedge pclk);

        ss_i = 1'b0;


        //--------------------------------------------------
        // WAIT FOR 8 NEGATIVE EDGES
        //--------------------------------------------------

        repeat (8)
        begin
            @(negedge sclk_o);
        end


        //--------------------------------------------------
        // END TRANSFER
        //--------------------------------------------------

        @(posedge pclk);

        receive_data_i = 1'b1;

        ss_i = 1'b1;


        @(posedge pclk);

        receive_data_i = 1'b0;

    end

    endtask

/*
    //--------------------------------------------------
    // SEND MISO
    //
    // MISO CHANGES ON OPPOSITE EDGE
    // OF SAMPLING EDGE
    //--------------------------------------------------

    task send_miso_data;

        integer i;

    begin

        //--------------------------------------------------
        // WAIT UNTIL SLAVE SELECTED
        //--------------------------------------------------

        @(negedge ss_i);


        //--------------------------------------------------
        // MODE 0 / MODE 3
        // SAMPLE ON POSITIVE EDGE
        // CHANGE MISO ON NEGATIVE EDGE
        //--------------------------------------------------

        if ((cpol_i == cpha_i))
        begin

            for (i = 0; i < 8; i = i + 1)
            begin

                @(negedge sclk_o);

                miso_i = 1'b1;

            end

        end


        //--------------------------------------------------
        // MODE 1 / MODE 2
        // SAMPLE ON NEGATIVE EDGE
        // CHANGE MISO ON POSITIVE EDGE
        //--------------------------------------------------

        else
        begin

            for (i = 0; i < 8; i = i + 1)
            begin

                @(posedge sclk_o);

                miso_i = 1'b1;

            end

        end

    end

    endtask

*/


task send_miso_data(input [7:0] rx_byte);
    integer i;
    begin
        // Wait until slave is selected
        @(negedge ss_i);

        // Set FIRST bit before the first sampling edge
        if (lsbfe_i)
            miso_i = rx_byte[0];
        else
            miso_i = rx_byte[7];

        // Mode 0 and Mode 3: change data at negedge
        if (cpol_i == cpha_i)
        begin
            for (i = 1; i < 8; i = i + 1)
            begin
                @(negedge sclk_o);

                if (lsbfe_i)
                    miso_i = rx_byte[i];
                else
                    miso_i = rx_byte[7-i];
            end
        end

        // Mode 1 and Mode 2: change data at posedge
        else
        begin
            for (i = 1; i < 8; i = i + 1)
            begin
                @(posedge sclk_o);

                if (lsbfe_i)
                    miso_i = rx_byte[i];
                else
                    miso_i = rx_byte[7-i];
            end
        end
    end
endtask


    //--------------------------------------------------
    // MAIN TEST
    //--------------------------------------------------

    initial
    begin

        //--------------------------------------------------
        // INITIALIZE
        //--------------------------------------------------

        initialize;

        #10;


        //--------------------------------------------------
        // RESET
        //--------------------------------------------------

        reset;

        #10;


        //--------------------------------------------------
        // TEST 1
        //
        // CPOL = 0
        // CPHA = 0
        //
        // SAMPLE POSITIVE EDGE
        //--------------------------------------------------

        baud_gen
        (
            3'd0,
            3'd2,
            1'b0,
            1'b0
        );

        fork

            begin
                Sample_posedge;
            end

           begin
    send_miso_data(8'b01010101);
           end
        join


        #50;


        //--------------------------------------------------
        // TEST 2
        //
        // CPOL = 1
        // CPHA = 0
        //
        // SAMPLE NEGATIVE EDGE
        //--------------------------------------------------

        baud_gen
        (
            3'd0,
            3'd2,
            1'b1,
            1'b0
        );

        fork

            begin
                Sample_negedge;
            end

           begin
    send_miso_data(8'b10111011);
           end
        join


        //--------------------------------------------------
        // FINISH
        //--------------------------------------------------

        #200;

        $finish;

    end


    //--------------------------------------------------
    // MONITOR
    //--------------------------------------------------

    initial
    begin

        $monitor(
            "TIME=%0t | SCLK=%b | SS=%b | MOSI=%b | MISO=%b | DATA=%b | MOSI_SEND_POS=%b | MOSI_SEND_NEG=%b | MISO_REC_POS=%b | MISO_REC_NEG=%b",
            $time,

            sclk_o,
            ss_i,

            mosi_o,
            miso_i,

            data_miso_o,

            mosi_send_sclk_o,
            mosi_send_sclk0_o,

            miso_receive_sclk_o,
            miso_receive_sclk0_o
        );

    end

endmodule