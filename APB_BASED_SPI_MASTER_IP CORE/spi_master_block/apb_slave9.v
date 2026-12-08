
module apb_slave9
#(
    parameter WIDTH = 8,
    parameter addr_width = 3
)
(
    input pclk,
    input preset_n,
    input [addr_width-1:0] PADDR_i,
    input PWRITE_i,
    input PSEL_i,
    input PENABLE_i,
    input [WIDTH-1:0] PWDATA_i,
    input ss_i,
    input [WIDTH-1:0] data_miso_i,
    input receive_data_i,
    input tip_i,

    output reg [WIDTH-1:0] PRDATA_o,
    output mstr_o,
    output cpol_o,
    output cpha_o,
    output lsbfe_o,
    output spiswai_o,
    output [addr_width-1:0] spr_o,
    output [addr_width-1:0] sppr_o,
    output spi_interrupt_request_o,
    output PREADY_o,
    output PSLVERR_o,
    output reg send_data_o,
    output reg [WIDTH-1:0] data_mosi_o,
    output reg [1:0] spi_mode_o
);

//--------------------------------------------------
// SPI CONTROL REGISTERS
//--------------------------------------------------

reg [7:0] SPI_CR_1;

wire spie;
wire spe;
wire sptie;
wire ssoe;

assign lsbfe_o = SPI_CR_1[0];
assign ssoe    = SPI_CR_1[1];
assign cpha_o  = SPI_CR_1[2];
assign cpol_o  = SPI_CR_1[3];
assign mstr_o  = SPI_CR_1[4];
assign sptie   = SPI_CR_1[5];
assign spe     = SPI_CR_1[6];
assign spie    = SPI_CR_1[7];

//--------------------------------------------------
// CR2
//--------------------------------------------------

reg [7:0] SPI_CR_2;

wire modfen;

assign spiswai_o = SPI_CR_2[1];
assign modfen    = SPI_CR_2[4];

//--------------------------------------------------
// BAUD RATE REGISTER
//--------------------------------------------------

reg [7:0] SPI_BR;

assign spr_o  = SPI_BR[2:0];
assign sppr_o = SPI_BR[6:4];

//--------------------------------------------------
// STATUS REGISTER
//--------------------------------------------------

wire [7:0] SPI_SR;
wire modf;

reg spif;
reg sptef;

assign modf = (~ss_i) && modfen && (mstr_o ^ ssoe);

assign SPI_SR = {spif, 1'b0, sptef, modf, 4'b0};

//--------------------------------------------------
// DATA REGISTER
//--------------------------------------------------

reg [7:0] SPI_DR;

//--------------------------------------------------
// SPI INTERRUPT
//--------------------------------------------------

assign spi_interrupt_request_o =
       (sptie && sptef) || (spie && (spif || modf));

//--------------------------------------------------
// MASKS
//--------------------------------------------------

localparam [7:0] cr2_mask = 8'b00011010;
localparam [7:0] br_mask  = 8'b01110111;

//--------------------------------------------------
// APB FSM STATES
//--------------------------------------------------

localparam IDLE   = 2'b00;
localparam SETUP  = 2'b01;
localparam ENABLE = 2'b10;

reg [1:0] APB_state;
reg [1:0] next_state;

//--------------------------------------------------
// SPI MODE FSM STATES
//--------------------------------------------------

localparam spi_run  = 2'b00;
localparam spi_wait = 2'b01;
localparam spi_stop = 2'b10;

reg [1:0] next_mode;

//--------------------------------------------------
// APB READ AND WRITE ENABLE
//--------------------------------------------------

wire wr_enb = PWRITE_i && (APB_state == ENABLE);
wire rd_enb = (!PWRITE_i) && (APB_state == ENABLE);

assign PREADY_o = (APB_state == ENABLE);

assign PSLVERR_o =
       (APB_state == ENABLE) && tip_i && PWRITE_i;

//--------------------------------------------------
// DATA REGISTER ADDRESS
//--------------------------------------------------

wire dr_write = wr_enb && (PADDR_i == 3'b101);
wire dr_read  = rd_enb && (PADDR_i == 3'b101);

reg dispatch_pending;

//--------------------------------------------------
// WRITE CR1, CR2 AND BR
//--------------------------------------------------

always @(posedge pclk or negedge preset_n)
begin
    if (!preset_n)
    begin
        SPI_CR_1 <= 8'b0;
        SPI_CR_2 <= 8'b0;
        SPI_BR   <= 8'b0;
    end
    else if (wr_enb)
    begin
        case (PADDR_i)

            3'b000:
                SPI_CR_1 <= PWDATA_i;

            3'b001:
                SPI_CR_2 <= PWDATA_i & cr2_mask;

            3'b010:
                SPI_BR <= PWDATA_i & br_mask;

            default:
                ;

        endcase
    end
end

//--------------------------------------------------
// SPI DATA REGISTER LOGIC
//--------------------------------------------------

always @(posedge pclk or negedge preset_n)
begin
    if (!preset_n)
    begin
        SPI_DR           <= 8'b0;
        send_data_o      <= 1'b0;
        sptef            <= 1'b1;
        data_mosi_o      <= {WIDTH{1'b0}};
        dispatch_pending <= 1'b0;
    end
    else if (dr_write)
    begin
        SPI_DR           <= PWDATA_i;
        sptef            <= 1'b0;
        send_data_o      <= 1'b0;
        dispatch_pending <= 1'b1;
    end
    else if (dispatch_pending && ss_i &&
             (spi_mode_o == spi_run || spi_mode_o == spi_wait))
    begin
        data_mosi_o      <= SPI_DR;
        send_data_o      <= 1'b1;
        sptef            <= 1'b1;
        dispatch_pending <= 1'b0;
    end
    else if (receive_data_i &&
             (spi_mode_o == spi_run || spi_mode_o == spi_wait))
    begin
        SPI_DR      <= data_miso_i;
        send_data_o <= 1'b0;
    end
    else
    begin
        send_data_o <= 1'b0;
    end
end

//--------------------------------------------------
// SPI FLAG LOGIC
//--------------------------------------------------

always @(posedge pclk or negedge preset_n)
begin
    if (!preset_n)
        spif <= 1'b0;

    else if (receive_data_i &&
             (spi_mode_o == spi_run || spi_mode_o == spi_wait))
        spif <= 1'b1;

    else if (dr_read)
        spif <= 1'b0;
end

//--------------------------------------------------
// APB READ LOGIC
//--------------------------------------------------

always @(*)
begin
    PRDATA_o = {WIDTH{1'b0}};

    if (rd_enb)
    begin
        case (PADDR_i)

            3'b000: PRDATA_o = SPI_CR_1;
            3'b001: PRDATA_o = SPI_CR_2;
            3'b010: PRDATA_o = SPI_BR;
            3'b011: PRDATA_o = SPI_SR;
            3'b101: PRDATA_o = SPI_DR;

            default: PRDATA_o = {WIDTH{1'b0}};

        endcase
    end
end

//--------------------------------------------------
// APB PRESENT STATE LOGIC
//--------------------------------------------------

always @(posedge pclk or negedge preset_n)
begin
    if (!preset_n)
        APB_state <= IDLE;
    else
        APB_state <= next_state;
end

//--------------------------------------------------
// APB NEXT STATE LOGIC
//--------------------------------------------------

always @(*)
begin
    next_state = IDLE;

    case (APB_state)

        IDLE:
        begin
            if (PSEL_i && !PENABLE_i)
                next_state = SETUP;
            else
                next_state = IDLE;
        end

        SETUP:
        begin
            if (PSEL_i && PENABLE_i)
                next_state = ENABLE;
            else if (PSEL_i && !PENABLE_i)
                next_state = SETUP;
            else
                next_state = IDLE;
        end

        ENABLE:
        begin
            if (!PSEL_i)
                next_state = IDLE;
            else if (!PENABLE_i)
                next_state = SETUP;
            else
                next_state = ENABLE;
        end

        default:
            next_state = IDLE;

    endcase
end

//--------------------------------------------------
// SPI MODE PRESENT STATE LOGIC
//--------------------------------------------------

always @(posedge pclk or negedge preset_n)
begin
    if (!preset_n)
        spi_mode_o <= spi_run;
    else
        spi_mode_o <= next_mode;
end

//--------------------------------------------------
// SPI MODE NEXT STATE LOGIC
//--------------------------------------------------

always @(*)
begin
    next_mode = spi_stop;

    case (spi_mode_o)

        spi_run:
        begin
            if (!spe)
                next_mode = spi_stop;
            else if (spiswai_o)
                next_mode = spi_wait;
            else
                next_mode = spi_run;
        end

        spi_wait:
        begin
            if (!spe)
                next_mode = spi_stop;
            else if (!spiswai_o)
                next_mode = spi_run;
            else
                next_mode = spi_wait;
        end

        spi_stop:
        begin
            if (spe && spiswai_o)
                next_mode = spi_wait;
            else if (spe)
                next_mode = spi_run;
            else
                next_mode = spi_stop;
        end

        default:
            next_mode = spi_stop;

    endcase
end

endmodule
