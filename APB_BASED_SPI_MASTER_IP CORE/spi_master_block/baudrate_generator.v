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
always@(posedge pclk or negedge preset_n)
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
always@(posedge pclk or negedge preset_n)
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









