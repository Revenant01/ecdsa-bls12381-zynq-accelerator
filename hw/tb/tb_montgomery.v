`timescale 1ns / 1ps

`define RESET_TIME 25
`define CLK_PERIOD 10
`define CLK_HALF 5

module tb_montgomery# (
    parameter WIDTH = 381
)();

    reg          clk;
    reg          resetn;
    reg  [WIDTH-1:0] in_a;
    reg  [WIDTH-1:0] in_b;
    reg  [WIDTH-1:0] in_m;
    reg              start;
    wire [WIDTH-1:0] result;
    wire         done;

    reg  [380:0] expected;
    reg          result_ok;
    

    // Instantiating adder
    montgomery dut (
        .clk      (clk     ),
        .resetn   (resetn  ),
        .start    (start   ),
        .in_a     (in_a    ),
        .in_b     (in_b    ),
        .in_m     (in_m    ),
        .result   (result  ),
        .done     (done    ));

    // Generate Clock
    initial begin
        clk = 0;
        forever #`CLK_HALF clk = ~clk;
    end

    // Initialize signals to zero
    initial begin
        in_a     <= 0;
        in_b     <= 0;
        start    <= 0;
    end

    // Reset the circuit
    initial begin
        resetn = 0;
        #`RESET_TIME
        resetn = 1;
    end

    integer cycle_count;
    integer start_cycle;
    integer end_cycle;
    always @(posedge clk or negedge resetn) begin
        if (!resetn)
            cycle_count <= 0;
        else
            cycle_count <= cycle_count + 1;
    end

    // Test data
    initial begin

        #`RESET_TIME
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h01b8a552b0f9f0ec9a380d9663d7e16cd96fe122a8b4f1e212c00772de94d88c20060be12d6c3abb0a05600685e8916a;
        in_b           <= 381'h0d0701fec5b8695ee00b13b98bfb7aa172c5f3f5702915d66a6ab12f5f5fb7048142eb8c8837de3d99f8364b9bbd7275;
        in_m           <= 381'h108fdf5201b93e63e66c6e844aed030c61606436db4ffcbb6eec116e1df61006ae2ab0260b537e7c7a65f0407a6e75f5;
        expected       <= 381'h0491d0a6d5d908239837691e8b0db0ec9e20394d914bcbaa42fb56716b7a983e6070bb8e01d56ce9283332206408310f;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD; 
        
        $display("------------------------------------------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h023443e64203909dc9f9ffc6874952b1cad9abc6ec603e8de034a7ab9442f4018392b3dafc43d5938ef999a92eff1ddc;
        in_b           <= 381'h08b5ad0e72db6a8686d6ca71214a5b6c77910eab25f02802d7289114c905baf481e777bd10e61f40df1559bdb77be59c;
        in_m           <= 381'h1f5371e9461b07f3fff31920d41e006a24d80a813a52331072df3e44c619aca5dae464f00bdbfb2df4bab1c19d62926b;
        expected       <= 381'h04eb043cdafc5d4079dee6fd4289fa44cb4c0d521b5144e32a3c3e5741568b9419d79af8167dad8f10826adebfa37a2b;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;
        
        $display("----------------------SEED2025.1----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h0c7dd299492e6d49ae498abc635830999d8815dded0cf9a8e30f1bfc3b33055f2b0a534644ee8fdfe169faecb19c3346;
        in_b           <= 381'h0b7811201907f1e0be32ba6edf23d720f074f53445db307ac4640a72bd38b3704d3f48ac6b3c160efc604033dbefde80;
        in_m           <= 381'h11e6e69fd8104d10b9d78211e1aa66e3fec09fb471f69a293d72e5403b1f02625c0d0e39e1a2635a100be6126a5fc059;
        expected       <= 381'h0514f3724e15c9610ae5f987f887b5065dc198f7d8df3cd789321f1d0594080dd7162a9f64d7e2ef35cef5e112a9997f;
        start<=1;
        start_cycle = cycle_count;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        end_cycle = cycle_count;
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        $display("----------------------SEED2025.2----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h029909cdc6613dfe0e51ea18f5c7fb5c48cda3368b03c5581ab90055a92ae5a48d501af4abc1fbd0eaefc9068f9c2f5b;
        in_b           <= 381'h07eb89ca017326e7f3011609418734cb2d283b94330341dab9ae98853356d30cc94b1faf0527fcd5ac24f408ce7130e8;
        in_m           <= 381'h128a0f2e9ecc5b1abde67bb243d185d5eda32d956d474319a000c29d425f4d074a7ce5c69503de29086dea36298739d9;
        expected       <= 381'h03bde35d2793aca251fe35b7a7cba5af0f608f601df200521821841f9e98e70fee7e0ecbb213e3d10e3f7496703d6707;
        start<=1;
        #`CLK_PERIOD;
        start<=0; 
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        
        $display("----------------------SEED2025.3----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h17b171fd9a31d67b7373725edf485661719eabd344090fde443d1a470009bbc389ea8a280c86227a330f949727b0626e;
        in_b           <= 381'h0be7734db7ac405990d7af99db91834786770e0f945f252911ed74c3b8fb64458e56ee1aaeebf78ce7e42b51ace72c40;
        in_m           <= 381'h1c94e0171066fa09a7f091c4cee45045c4dce811f48140a3da249e005110aee4c0b0d57e990c0df0eb9128d7ad111f7b;
        expected       <= 381'h0bdd39a9c3c502a2a9e850180338850f93399e142fda3fc78d17bf230f2b842f430c83af5f70e7d714cecaa1b0c5ab77;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        
        $display("----------------------SEED2025.4----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h04e9ccd7044bfb3bf2210e15d6bb87c631faa9d43db624d7e551e3d4334dec85fb4d16a34d249f46937eb6e6b93fc1a7;
        in_b           <= 381'h1190ef1f651caddff4d3948a95c049028a88c552a014c576a6957269396c69047c5564ba9125cb18a07370c3b57c53ff;
        in_m           <= 381'h126502969c38bf1ab2a7e9c151844ffe1c92aa0f217ad4f658d64459a000c02d027513b239f2e35a616fb4f9ee9742db;
        expected       <= 381'h09dede9fe5f9d6dd03653e3a18b910e19c711af38cd44f8ba66c13628b392a5e944b66609cabd6cf7b9541f1f872eac7;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        
        $display("----------------------SEED2025.5----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h0d9cb53261c0bcf67212c81fa84a01a3823913c1d1379fe90752428e0313cfbc0ff6131d8afd739dc35074ff8b7e646e;
        in_b           <= 381'h176978f5efd585381d6c0cbf537c6beedc6a7e540ce34fb83c9fb3b6e0963a9c23142d2662951fdc8fd8025600a261c6;
        in_m           <= 381'h1b9f61a6c277ca4592362ebd2be7ec83cf4c5f3bd4a27b1bb5e18328b59aa58b094de6b0a7857f12741ab43024d5c039;
        expected       <= 381'h0be664ebf162e930f5db52742aaf1aa454e28308d85b1d2f48513f6221ffa1b9bd45a50964fe46848d92a004d580b6bd;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        
        $display("----------------------SEED1----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h05a4d29788238c819614dd4815b13dfbae2704ce9c42f6b334fb558640587bf2f52e31a3bc3f64b1d20bc26dfb7b22e7;
        in_b           <= 381'h10b3f9d7340da80195bb5df5628106a679a41d142d6702994e37a29b61f67d644118ff24cf49a814f61ab403d167b08d;
        in_m           <= 381'h11374a6b945c260cefbe26536a09d989d5912dc8c9cfb7081e9d9987a7ea36928652010446f8cbbab45b0649a1f6677d;
        expected       <= 381'h0ecccbfbf687b829bbbc11c7151be0b6c9eb97b2c7824d03fa2e0ef817cdc3ad39e2924eabb93a256f8aeae74cf89672;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        
        
        $display("----------------------SEED2----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h0d433eec06c3ab53a81730920642e848cff4137d9f45eaef4b07033fca737da14dd230aca9bcbb91ffd56df3c0554d51;
        in_b           <= 381'h03b6d957876f621f9103b9c704159d920ab855eed6f5e35e335602e6b75c9ccc861b938d96d03aa145560bbd45104c5a;
        in_m           <= 381'h110f8a09c9a0e7118f9dba2160584cd7db0679901fb07ccac0b7a81810882617cc0bd33545a5dce05386dcdd54d925c5;
        expected       <= 381'h05857de09a4d44252a2b73f3573b1d07ad3e301d5b5df6e70f9d75b44f4ad3e90fb040e6a73f95826269570219fcce47;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        
        
        $display("----------------------SEED30----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h0347db749a9ac22e78b6ff9bce6db8c4418e16b7c24515d1bed36b9802058bbd264be15fd5786c64afe395a8a25e8eb4;
        in_b           <= 381'h0efac6b5a12ffe86afb8021aeea0e50c2f588ac758dffbd1692be95967c48d25ff77ffe046271f88d03e95056cf78b1f;
        in_m           <= 381'h1a723414a7b0e4ed59673daf79a9ee711deb21feea00c39cd72ba81d04ab7c9db64e6ff4d937938f446a400ab7b6c7af;
        expected       <= 381'h1873a94e23786fe3929fdc1fdcca8c99e8dfdc549173a52e9f316ec7040fffbe0888101e99a9d3671cc42f6d8b8f1cd0;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        
        $display("----------------------SEED10----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h0cd31d3d48b349b8562253cacc625f8f174cb95e9a649b678a1525d5ddfd3523b74feb21d21cdb15398e7af6772aa251;
        in_b           <= 381'h10339300e7b51d63541a2a04b352034c4c2b1e49437b5de40444bb5cf86b46a1c6904d818e370e7a8a930103f1a92c91;
        in_m           <= 381'h1b0bf765d2e9a5f8c0b79b61b64dc885efe6eb9b08a54fcfedd9d3eced5ab5df493debd658ae323ab6ec8795dd68be91;
        expected       <= 381'h08adf85d1c08f3b857f9c838a820b32745167be392a8c597ba5a4eab40ad8c774eaec42d4209971b6a11f6b57cb7baa1;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        
        
        $display("----------------------SEED42----------------------------");
        
        // You can generate your own with test vector generator python script
        in_a           <= 381'h1722c546a576c4055e87029bb1dcc6f527458a5638c9af5e25e6b462157225b885bdb3f5e31cafa8b950f93cba3d4453;
        in_b           <= 381'h150721e922a195b478e471022002ba0e52a0137d5cc9203379b72d0279d46c9b88b815b073df4864895623cb05e3e775;
        in_m           <= 381'h1ef050b733c2a153b9393dc97ec1338dd21208123707643495a82dedd7c39913d9fa2cad0dfd395dd2facb841d1230e7;
        expected       <= 381'h0280a504612f50d096866a7ed95f8e05adefe9c862350ffdd25d3f35db9ece3072403d9e1e1b9ee3d430c492546d334c;
        start<=1;
        #`CLK_PERIOD;
        start<=0;
        
        wait (done==1);
        
        $display("result calculated=%x", result);
        $display("result expected  =%x", expected);
        $display("error            =%x", expected-result);
        result_ok = (expected==result);
        #`CLK_PERIOD;  
        
        
        $display("cycles for 2025.1 = %0d", end_cycle - start_cycle);
        
        $finish;
    end

endmodule
