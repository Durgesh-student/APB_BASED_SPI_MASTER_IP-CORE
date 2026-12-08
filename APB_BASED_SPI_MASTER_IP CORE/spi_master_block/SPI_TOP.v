module SPI_TOP
#(parameter WIDTH=8,
parameter ADDR_WIDTH=3)
(
input                   PCLK,
input                   PRESETn,

input                   PWRITE_I,
input                   PSEL_I,
input                   PENABLE_I,
input  [WIDTH-1:0]      PWDATA_I,
input  [ADDR_WIDTH-1:0] PADDR_I,
output [WIDTH-1:0]      PRDATA_O,
output                  PREADY_O,
output                  PSLVERR_O,
output                  SPI_INTERRUPT_RQST_O,

output                  SCLK_O,
output                  MOSI_O,
input                   MISO_I,
output                  SS_O
);
    wire [WIDTH-1:0] DATA_MOSI;
    wire [WIDTH-1:0] DATA_MISO;
    wire        CPOL, CPHA, LSBFE, SPISWAI, MSTR;
    wire [2:0]  SPR, SPPR;
    wire [1:0]  SPI_MODE;
    wire        SEND_DATA;
    wire        RECEIVE_DATA;
    wire        TIP;
    wire [11:0] BAUDRATEDIVISOR;
    wire        MISO_RCV_SCLK, MISO_RCV_SCLK0, MOSI_SEND_SCLK, MOSI_SEND_SCLK0;
	
	baudrate_generator bg(
.pclk(PCLK),
.preset_n(PRESETn),
.spi_mode_i(SPI_MODE),
.spiswai_i(SPISWAI),
.sppr_i(SPPR),
.spr_i(SPR),
.cpha_i(CPHA),
.cpol_i(CPOL),
.ss_i(SS_O),
.sclk_o(SCLK_O),
.BaudrateDivisor_o(BAUDRATEDIVISOR),
.miso_receive_sclk0_o(MISO_RCV_SCLK0),
.miso_receive_sclk_o(MISO_RCV_SCLK),
.mosi_send_sclk0_o(MOSI_SEND_SCLK0),
.mosi_send_sclk_o(MOSI_SEND_SCLK));

 shift_register shifter
    (
        .pclk(PCLK),
        .preset_n(PRESETn),
        .ss_i(SS_O),
        .send_data_i(SEND_DATA),
        .lsbfe_i(LSBFE),
        .cpha_i(CPHA),
        .cpol_i(CPOL),
        .miso_receive_sclk_i(MISO_RCV_SCLK),
        .miso_receive_sclk0_i(MISO_RCV_SCLK0),
        .mosi_send_sclk_i(MOSI_SEND_SCLK),
        .mosi_send_sclk0_i(MOSI_SEND_SCLK0),
        .data_mosi_i(DATA_MOSI),
        .miso_i(MISO_I),
        .receive_data_i(RECEIVE_DATA),
        .mosi_o(MOSI_O),
        .data_miso_o(DATA_MISO)
    );
	
	apb_slave9 #(.WIDTH(WIDTH),.addr_width(ADDR_WIDTH)) apb (
	 .pclk(PCLK), .preset_n(PRESETn),
        .PADDR_i(PADDR_I), .PWRITE_i(PWRITE_I),
        .PSEL_i(PSEL_I), .PENABLE_i(PENABLE_I),
        .PWDATA_i(PWDATA_I), .ss_i(SS_O), .data_miso_i(DATA_MISO),
        .receive_data_i(RECEIVE_DATA), .tip_i(TIP),
        .PRDATA_o(PRDATA_O), .mstr_o(MSTR),
        .cpol_o(CPOL), .cpha_o(CPHA), .lsbfe_o(LSBFE),
        .spiswai_o(SPISWAI), .spr_o(SPR), .sppr_o(SPPR),
        .spi_interrupt_request_o(SPI_INTERRUPT_RQST_O),
        .PREADY_o(PREADY_O), .PSLVERR_o(PSLVERR_O),
        .send_data_o(SEND_DATA), .data_mosi_o(DATA_MOSI),
        .spi_mode_o(SPI_MODE)
    );
	
	spi_slave_control_select ssc(       .PRESET_n(PRESETn),
				.PCLK(PCLK),
				.spi_mode_i(SPI_MODE),
				.mstr_i(MSTR),
				.spiswai_i(SPISWAI),
				.BaudRateDivisor_i(BAUDRATEDIVISOR),
				.ss_o(SS_O),
				.send_data_i(SEND_DATA),
				.receive_data_o(RECEIVE_DATA),
				.tip_o(TIP)
				);
endmodule