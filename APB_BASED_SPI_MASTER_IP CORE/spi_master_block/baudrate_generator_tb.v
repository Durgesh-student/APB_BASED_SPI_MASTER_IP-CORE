module baudrate_generator_tb();
reg pclk;
reg preset_n;
reg [1:0]spi_mode_i;
reg spiswai_i;
reg [2:0] sppr_i;
reg [2:0]spr_i;
reg cpol_i;
reg cpha_i;
reg ss_i;
wire sclk_o;
wire [11:0] BaudrateDivisor_o;
wire miso_receive_sclk_o;
wire miso_receive_sclk0_o;
wire mosi_send_sclk_o;
wire mosi_send_sclk0_o;

//dut
baudrate_generator bg(.pclk(pclk),
.preset_n(preset_n),
.spi_mode_i(spi_mode_i),
.spiswai_i(spiswai_i),
.sppr_i(sppr_i),
.spr_i(spr_i),
.cpha_i(cpha_i),
.cpol_i(cpol_i),
.ss_i(ss_i),
.sclk_o(sclk_o),
.BaudrateDivisor_o(BaudrateDivisor_o),
.miso_receive_sclk0_o(miso_receive_sclk0_o),
.miso_receive_sclk_o(miso_receive_sclk_o),
.mosi_send_sclk0_o(mosi_send_sclk0_o),
.mosi_send_sclk_o(mosi_send_sclk_o));

//pclk
initial pclk=0;
always #5 pclk=~pclk;

//task for initialize
task initialize;
begin 
spi_mode_i=2'b0;
sppr_i=3'b0;
spr_i=3'b0;
cpha_i=1'b0;
cpol_i=1'b0;
ss_i=1'b1;
spiswai_i=1'b0;
preset_n=1'b0;
end
endtask
// reset
task reset;
begin

    preset_n = 1'b0;

    // Keep reset active for 2 clock cycles
    repeat(2) @(negedge pclk);

    // Release reset cleanly
    preset_n = 1'b1;

    @(negedge pclk);

end
endtask

task baud_gen(input [2:0]a,b,input i,j);
begin
  // First deselect slave
    ss_i = 1'b1;

    @(posedge pclk);
    #1;

spi_mode_i=2'b01;
sppr_i=a;
spr_i=b;
cpol_i=i;
cpha_i=j;
spiswai_i=1'b0;

    // Allow configuration to settle
    @(posedge pclk);
    #1;

    // Select slave and start SCLK
    ss_i = 1'b0;

end 
endtask

initial
begin
initialize;
#10;
reset;

baud_gen(3'd4,3'd0,1'b0,1'b1);

 repeat(40) @(posedge pclk);


    //--------------------------------------------------
    // STOP SCLK
    //--------------------------------------------------

    ss_i = 1'b1;

    repeat(5) @(posedge pclk);
baud_gen(3'd2,3'd1,1'b1,1'b1);

 repeat(50) @(posedge pclk);


    //--------------------------------------------------
    // STOP SCLK
    //--------------------------------------------------

    ss_i = 1'b1;

    repeat(5) @(posedge pclk);


spiswai_i=1'b1;
#1000;
$finish();
end
endmodule






