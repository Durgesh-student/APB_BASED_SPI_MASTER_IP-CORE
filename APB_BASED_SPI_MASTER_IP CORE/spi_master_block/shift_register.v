
module shift_register #(
    parameter DATA_WIDTH = 8
)(
    input pclk,
    input preset_n,
    input ss_i,
    input send_data_i,
    input lsbfe_i,
    input cpha_i,
    input cpol_i,
    input miso_receive_sclk_i,
    input miso_receive_sclk0_i,
    input mosi_send_sclk_i,
    input mosi_send_sclk0_i,
    input [DATA_WIDTH-1:0] data_mosi_i,
    input miso_i,
    input receive_data_i,
    output mosi_o,
    output [DATA_WIDTH-1:0] data_miso_o
);

reg [DATA_WIDTH-1:0] shift_reg;
reg [DATA_WIDTH-1:0] temp_reg;

reg [logb2(DATA_WIDTH):0] count1, count2;

reg Tx_status, Rx_status;

// OUTPUT LOGIC
assign mosi_o = lsbfe_i ? shift_reg[0] : shift_reg[DATA_WIDTH-1];

assign data_miso_o = receive_data_i ? temp_reg : {DATA_WIDTH{1'b0}};


// LOG2 FUNCTION
function integer logb2;
    input integer value;
    integer temp;
    integer i;
    begin
        temp = value - 1;
        for (i = 0; temp > 0; i = i + 1)
            temp = temp >> 1;
        logb2 = i;
    end
endfunction


// BITWISE INCREMENT FUNCTION
function [logb2(DATA_WIDTH):0] increment_count;
    input [logb2(DATA_WIDTH):0] value;
    reg carry;
    integer i;
    begin
        carry = 1'b1;

        for (i = 0; i <= logb2(DATA_WIDTH); i = i + 1)
        begin
            increment_count[i] = value[i] ^ carry;
            carry = value[i] & carry;
        end
    end
endfunction


////////////////////////////////////////////////////////
// TRANSMIT MOSI LOGIC
always @(posedge pclk or negedge preset_n)
begin
    if (!preset_n)
    begin
        shift_reg <= {DATA_WIDTH{1'b0}};
        count1 <= 0;
        Tx_status <= 1'b0;
    end
    else
    begin
        if (send_data_i)
        begin
            shift_reg <= data_mosi_i;
            count1 <= 0;
            Tx_status <= 1'b0;
        end
        else
        begin
            if (ss_i)
            begin
                Tx_status <= 1'b0;
                count1 <= 0;
            end
            else
            begin
                // POSEDGE SAMPLING
                if (cpha_i == cpol_i)
                begin
                    if (lsbfe_i)
                    begin
                        if (mosi_send_sclk_i)
                        begin
                            if (count1 < DATA_WIDTH)
                            begin
                                shift_reg <= shift_reg >> 1;
                                count1 <= increment_count(count1);
                            end

                            if (count1 == DATA_WIDTH-2)
                                Tx_status <= 1'b1;
                        end
                    end
                    else
                    begin
                        if (mosi_send_sclk_i)
                        begin
                            if (count1 < DATA_WIDTH)
                            begin
                                shift_reg <= shift_reg << 1;
                                count1 <= increment_count(count1);
                            end

                            if (count1 == DATA_WIDTH-2)
                                Tx_status <= 1'b1;
                        end
                    end
                end

                // NEGEDGE SAMPLING
                else
                begin
                    if (lsbfe_i)
                    begin
                        if (mosi_send_sclk0_i)
                        begin
                            if (count1 < DATA_WIDTH-1)
                            begin
                                shift_reg <= shift_reg >> 1;
                                count1 <= increment_count(count1);
                            end

                            if (count1 == DATA_WIDTH-2)
                                Tx_status <= 1'b1;
                        end
                    end
                    else
                    begin
                        if (mosi_send_sclk0_i)
                        begin
                            if (count1 < DATA_WIDTH-1)
                            begin
                                shift_reg <= shift_reg << 1;
                                count1 <= increment_count(count1);
                            end

                            if (count1 == DATA_WIDTH-2)
                                Tx_status <= 1'b1;
                        end
                    end
                end
            end
        end
    end
end


////////////////////////////////////////////////////////
// RECEIVE MISO LOGIC
always @(posedge pclk or negedge preset_n)
begin
    if (!preset_n)
    begin
        temp_reg <= {DATA_WIDTH{1'b0}};
        count2 <= 0;
        Rx_status <= 1'b0;
    end
    else
    begin
        if (ss_i)
        begin
            Rx_status <= 1'b0;
            count2 <= 0;
        end
        else
        begin
            // POSEDGE SAMPLING
            if (cpha_i == cpol_i)
            begin
                if (lsbfe_i)
                begin
                    if (miso_receive_sclk_i)
                    begin
                        if (count2 < DATA_WIDTH)
                        begin
                            temp_reg <= {miso_i, temp_reg[DATA_WIDTH-1:1]};
                            count2 <= increment_count(count2);
                        end

                        if (count2 == DATA_WIDTH-1)
                            Rx_status <= 1'b1;
                    end
                end
                else
                begin
                    if (miso_receive_sclk_i)
                    begin
                        if (count2 < DATA_WIDTH)
                        begin
                            temp_reg <= {temp_reg[DATA_WIDTH-2:0], miso_i};
                            count2 <= increment_count(count2);
                        end

                        if (count2 == DATA_WIDTH-1)
                            Rx_status <= 1'b1;
                    end
                end
            end

            // NEGEDGE SAMPLING
            else
            begin
                if (lsbfe_i)
                begin
                    if (miso_receive_sclk0_i)
                    begin
                        if (count2 < DATA_WIDTH)
                        begin
                            temp_reg <= {miso_i, temp_reg[DATA_WIDTH-1:1]};
                            count2 <= increment_count(count2);
                        end

                        if (count2 == DATA_WIDTH-1)
                            Rx_status <= 1'b1;
                    end
                end
                else
                begin
                    if (miso_receive_sclk0_i)
                    begin
                        if (count2 < DATA_WIDTH)
                        begin
                            temp_reg <= {temp_reg[DATA_WIDTH-2:0], miso_i};
                            count2 <= increment_count(count2);
                        end

                        if (count2 == DATA_WIDTH-1)
                            Rx_status <= 1'b1;
                    end
                end
            end
        end
    end
end

endmodule
