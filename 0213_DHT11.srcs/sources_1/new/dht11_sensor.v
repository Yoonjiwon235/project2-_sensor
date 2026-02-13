`timescale 1ns / 1ps

module dht11_controller (

    input         clk,
    input         reset,
    input         start,
    output [15:0] humidity,
    output [15:0] temperature,
    output        dht11_done,
    output        dht11_vaild,
    output [ 3:0] debug,
    inout         dhtio


);

    wire tick_10u;
    tick_gen_10u U_TICK_10u (

        .clk(clk),
        .reset(reset),
        .tick_10u(tick_10u)
    );

    // state
    parameter IDLE =0, START =1, WAIT = 2,SYNC_L= 3,SYNC_H=4, DATA_SYNC=5, DATA_C=6, STOP=7;
    reg [2:0] current_state, next_state;

    reg dhtio_reg, dhtio_next;
    reg io_sel_reg, io_sel_next;  // 조합 논리로 

    // 19msec count by 10usec tick // 여유를 주기 위해 18이 아닌 19m
    reg [$clog2(1900)-1:0]
        tick_cnt_reg, tick_cnt_next;  //f/f구조러 가야함 무조건

    assign dhtio = (io_sel_reg) ? dhtio_reg : 1'bz;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            current_state <= 3'b000;
            dhtio_reg <= 1'b1;
            io_sel_reg <= 1'b1;
            tick_cnt_reg <= 0;
        end else begin
            current_state <= next_state;
            dhtio_reg <= dhtio_next;
            io_sel_reg <= io_sel_next;
            tick_cnt_reg <= tick_cnt_next;
        end
    end

    always @(*) begin
        next_state = current_state;
        dhtio_next = dhtio_reg;
        io_sel_next = io_sel_reg;
        tick_cnt_next = tick_cnt_reg;
        case (current_state)
            IDLE: begin
                if (start) begin
                    next_state = START;
                end
            end
            START: begin
                dhtio_next = 1'b0;
                if (tick_10u) begin
                    tick_cnt_next = tick_cnt_reg + 1;
                    if (tick_cnt_reg == 1900) begin  // 19msec 지연
                        tick_cnt_next = 0;
                        next_state = WAIT;
                    end

                end
            end
            WAIT: begin
                dhtio_next = 1'b1;
                if (tick_10u) begin
                    tick_cnt_next = tick_cnt_reg + 1;
                    if (tick_cnt_reg == 3) begin  // 30u 만큼 지연
                        // for output to high-z
                        next_state  = SYNC_L;
                        io_sel_next = 1'b0;  // 출력 끊은것
                    end
                end
            end
            SYNC_L: begin  // synconizer 설치하면 좋음
                if (tick_10u) begin
                    if (dhtio == 1) begin
                        next_state = SYNC_H;
                    end
                end
            end
            SYNC_H: begin
                if (tick_10u) begin
                    if (dhtio == 0) begin
                        next_state = DATA_SYNC;
                    end
                end
            end
            DATA_SYNC: begin
                if (tick_10u) begin
                    if (dhtio == 1) begin
                        next_state = DATA_C;
                    end

                end

            end
            DATA_C: begin  // 여기 부분 완성해야함
                if (tick_10u) begin
                    if (dhtio == 1) begin
                        tick_cnt_next = tick_cnt_reg + 1;
                    end
                    next_state = STOP;
                end
            end
            STOP: begin
                if (tick_10u) begin
                    tick_cnt_next = tick_cnt_reg + 1;
                    if (tick_cnt_reg == 5) begin
                        dhtio_next  = 1'b1;
                        io_sel_next = 1'b1;
                        next_state  = IDLE;
                    end
                end
            end



        endcase

    end


endmodule



module tick_gen_10u (

    input      clk,
    input      reset,
    output reg tick_10u
);

    //100_000_000/100_000
    parameter F_count = 100_000_000 / 100_000;
    reg [$clog2(F_count)-1:0] counter_reg;

    always @(posedge clk, posedge reset) begin
        if (reset) begin
            counter_reg <= 0;
            tick_10u <= 1'b0;
        end else begin
            counter_reg <= counter_reg + 1;
            if (counter_reg == F_count - 1) begin
                counter_reg <= 0;
                tick_10u <= 1'b1;

            end else begin
                tick_10u <= 1'b0;
            end
        end

    end
endmodule
