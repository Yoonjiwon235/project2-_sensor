`timescale 1ns / 1ps

module tb_dht11 ();

    reg clk;
    reg reset;
    reg start;
    reg dht11_sensor_io, sensor_io_sel;
    wire dhtio;

    assign dhtio = (sensor_io_sel) ? 1'bz : dht11_sensor_io;

    dht11_controller U_DHT11_CONTROLLER (

        .clk(clk),
        .reset(reset),
        .start(start),
        .humidity(),
        .temperature(),
        .dht11_done(),
        .dht11_vaild(),
        .debug(),
        .dhtio(dhtio)  // wire 이어야함 why? inout 포트 이기 때문에
    );

    always #5 clk = ~clk;

    initial begin
        #0;
        clk             = 0;
        reset           = 1;
        start           = 0;
        dht11_sensor_io = 1'b0;
        sensor_io_sel   = 1'b1;

        //reset
        #20;
        reset = 0;

        #20;
        start = 1;

        #20;
        start = 0;

        //19msec+30usec
        #((1900*10*1000)+30_000);
        sensor_io_sel = 0;

        #1000;
        $stop;

    end
endmodule
