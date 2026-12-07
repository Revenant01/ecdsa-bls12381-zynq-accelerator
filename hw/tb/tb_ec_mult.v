`timescale 1ns / 1ps

`define RESET_TIME 25
`define CLK_PERIOD 10
`define CLK_HALF 5

module tb_ec_mult();

    reg          clk;
    reg          resetn;
    reg  [380:0] i_p;
    reg  [380:0] i_Xp;
    reg  [380:0] i_Yp;
    reg  [380:0] i_Zp;
    reg  [254:0] i_k;
    reg          i_start;
    wire [380:0] o_Xr;
    wire [380:0] o_Yr;
    wire [380:0] o_Zr;
    wire         o_done;
    wire         o_busy;

    reg  [380:0] expected_Xr;
    reg  [380:0] expected_Yr;
    reg  [380:0] expected_Zr;
    reg          result_ok;

    // Projective points (X:Y:Z) and (X':Y':Z') are equal when the cross products match
    // (X*Z' = X'*Z, Y*Z' = Y'*Z, X*Y' = X'*Y mod p). Many coordinate triples describe the
    // same point, e.g. any (0:Y:0) with Y != 0 is the point at infinity.
    function same_point(input [380:0] X1, Y1, Z1, X2, Y2, Z2, p);
        reg [761:0] x1, y1, z1, x2, y2, z2, m;
        begin
            {x1, y1, z1, x2, y2, z2, m} = {{381'd0, X1}, {381'd0, Y1}, {381'd0, Z1},
                                           {381'd0, X2}, {381'd0, Y2}, {381'd0, Z2}, {381'd0, p}};
            same_point = ((x1 * z2) % m == (x2 * z1) % m) && ((y1 * z2) % m == (y2 * z1) % m) &&
                         ((x1 * y2) % m == (x2 * y1) % m) && ({X1, Y1, Z1} != 0);
        end
    endfunction
    

    // Instantiate EC multiplier
    ec_mult #(
        .WIDTH_p(381),
        .WIDTH_k(255)
    ) dut (
        .clk     (clk     ),
        .resetn  (resetn  ),
        .i_start (i_start ),
        .i_p     (i_p     ),
        .i_Xp    (i_Xp    ),
        .i_Yp    (i_Yp    ),
        .i_Zp    (i_Zp    ),
        .i_k     (i_k     ),
        .o_Xr    (o_Xr    ),
        .o_Yr    (o_Yr    ),
        .o_Zr    (o_Zr    ),
        .o_done  (o_done  ),
        .o_busy  (o_busy  )
    );

    // Generate Clock
    initial begin
        clk = 0;
        forever #`CLK_HALF clk = ~clk;
    end
    
    
    integer cycle_count;
    integer start_cycle;
    always @(posedge clk or negedge resetn) begin
        if (!resetn)
            cycle_count <= 0;
        else
            cycle_count <= cycle_count + 1;
    end

    // Initialize signals to zero
    initial begin
        i_p      <= 0;
        i_Xp     <= 0;
        i_Yp     <= 0;
        i_Zp     <= 0;
        i_k      <= 0;
        i_start  <= 0;
    end

    // Reset the circuit
    initial begin
        resetn = 0;
        #`RESET_TIME
        resetn = 1;
    end
    
    task apply_reset; 
        begin
            resetn = 0;
            #`RESET_TIME
            resetn = 1;
        end
    endtask

    task perform_ec_mult;
        input [380:0] p;
        input [380:0] Xp;
        input [380:0] Yp;
        input [380:0] Zp;
        input [254:0] k;
        output integer cycles;
        begin
            i_p     <= p;
            i_Xp    <= Xp;
            i_Yp    <= Yp;
            i_Zp    <= Zp;
            i_k     <= k;
            i_start <= 1'd1;
            start_cycle = cycle_count;
            #`CLK_PERIOD;
            i_start <= 1'd0;
            wait (o_done==1);
            cycles = cycle_count - start_cycle;
        end
    endtask
    
    
    // In your testbench, add a monitor
//    always @(posedge dut.o_ec_adder_done) begin
//        if (dut.o_ec_adder_done) begin
//            $display("%0t After EC op: R = (%h, %h, %h), bit_idx=%d, bit_val=%b", $time,
//                     dut.o_ec_adder_Xr, dut.o_ec_adder_Yr, dut.o_ec_adder_Zr, dut.bit_idx_q, dut.k_reg[dut.bit_idx_q]);
//        end
//    end

    initial begin

    #`RESET_TIME


    /*************TEST EC MULTIPLICATION*************/    

    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.1");
    $display("========================================");
    #`CLK_PERIOD;
    
    
    

    expected_Xr        <= 381'h07d161262b32a28cd847d5a119eaa733a4ccd803d0b65c63126d8c7086361458423b55dce89041f79c50cbc564044557;
    expected_Yr        <= 381'h1068412c27c4ede38f2a690e8dd7f07705e106b0e0a86ce3f992477bb91ee68692878789d53f859a4d71cb5a698a3fa5;
    expected_Zr        <= 381'h0a0e5459b26c9a87b64b22ddb725397282c0fc68909e518ed0689d7f496050a17ec9603569074b1c8165b9408ce8f822;  
        
    
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h08cb21b8ed796ac17db878f9759a0aa468dc4224fc8ac49501e820545e6429ec6f43d8cdd9ee4e8f1050e1fc545ebcc1,
        381'h15cc02f4d7390f632da715f3c8438aa2a4adcc6530f17149e4ae47a3acc41c8af5e31b721752a20460567983e66dd3ee,
        381'h106550b5ebf328471fb316ca079029563849739b4a157fe61060ac9c3cde90c062932c3f9347693656b183a828e21857,
        255'h50b815d2dd3a6a9e566fed6a7c7a5fc30b4cbcb3efd91a7fdfea270fc04b3e51,
        cycle_count
    );
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count); 
       
    
    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.2");
    $display("========================================");
    #`CLK_PERIOD;
    
    
    expected_Xr        <= 381'h019d723d5f07d9887e89dea85c3bc0e2311e3d61b3fc1875603688acd0e520a1e0e118c894b966127949ed9ba8b0811d;
    expected_Yr        <= 381'h01fb4e82a66bd617e59b11aa452fbc09432acb854bf81511f9fe957c7b0d33beccb19a690901ef2076386778a0d6f406;
    expected_Zr        <= 381'h0662f56fc61a09540acfeb3339c948312f83d474d08de91d2ec58a6e15cb4f968904b9ce1d1380969d71c09772feb919;
    
    // Test with k=3
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h02e3e31c4e656d4d6c06bbb305e9911e0a8a8a3d954c509d9b47ced7b5dae8dd41694ce3ab1fdaeaaf6a84862a0b7cb0,
        381'h0d88b9d236c9a3bf2e3d6c54e8977661ffe10f1217d60a245c1f3d38e4551f98846447ea9d7858ade2800a8e7ad40109,
        381'h11ae2990e7e3b13efb5e63d42c174fa71158ceeafc0d5295bd467211ed746004dad89c29b01f2010272bac7ad1fbf5fd,
        255'h627b1c7dc98e8ad1da1f9a4e1c23451c74a7cee109597b244be6c51debe68c37,
        cycle_count
    );
   
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count);  
    
    
    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.3");
    $display("========================================");
    #`CLK_PERIOD;
    
    expected_Xr        <= 381'h01d8f8ae781c1b5e684fa26c59afd1059037615cf07b43401efe71906d0ca7703680f5983650c8e773ad810a24c4a0d8;
    expected_Yr        <= 381'h03d684514cca601f1ef8ddd0c328bddd34040dccd42cc10ddb136eef25771841596d90341343ae368a89c7a81e2f5908;
    expected_Zr        <= 381'h03d76d7a13555c9af4da7f6acdd81c1639d9d84122208e51cd3b0e5677288d1140bcf167e7ecef732715d2e276f2e760;
    
    // Test with k=255
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h0326870a329fa32793de992ac52daf1a7aa7cda961efef9dd1ccf2698421ef05e4c209e1a3ac584987f12b91849921c3,
        381'h16044fe14ea36a47895991d59acad42561f5c1603b7908e35583d6072084fc471890e8abbf14cfb105d95f832d01ab1c,
        381'h0fabfe26c3a5ff017bf4035bae7d4ce217d1b8566e10345af689de7e301baef13c5929c7e85fd06b656a47f16eb4209c,
        255'h488b54668b4893967be8eb73a2bd7e11ddd85575da4d965289c2d5e3bd306cb2,
        cycle_count
    );
    
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count); 
    

    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.4");
    $display("========================================");
    #`CLK_PERIOD;
    
    expected_Xr        <= 381'h07be93d8259e29f7cd8e25b25c4b398c6ef8bf2ddf1b11ecd560748ab8f908ce4973c2afe5a47b686af5051257f49d6d;
    expected_Yr        <= 381'h1632b55f7bd766c58e29534501e35fc46bd60e73604e6658e7022880cf296b328cdb740eda8ebb4241aa46ae0360e574;
    expected_Zr        <= 381'h0f7f556f9f63c29649efb1d5e63c4c6b7f594f6dea12690089d9097df8aadefca35f8b548e21aef9684074db497c1a49;
    
    
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h070d55aef62f6eaf6d6f67d5afd61c002f7083c332f87fc42823568b477d7e140e2434e8e9cf6be9ae73efebd49f1c67,
        381'h022c2cc910d44001f00359c5c85a507f7a3080cdcebf483dc61c9bc9b6c05ebca0dfe3f9b1d8ab9d03f671b6bbb7f48d,
        381'h197e0babfbed66dde5508cdd0024f52b802fb0d31862d62fbfe81676a296b1463652f32605c7eafd7f6bd85424a09fce,
        255'h50e92328d2e0d8a9d2cfc549d5c182a2d042b049ebfa967da4f715cfd38a8999,
        cycle_count     
    );
    
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count); 
    

    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.5");
    $display("========================================");
    #`CLK_PERIOD;
    
    expected_Xr        <= 381'h13f6287317574cf1abc1929419f491a955eaa04c0bbbe2292217d71045062c5ae73554cca3dcd26d02a04288dd1a9bbc;
    expected_Yr        <= 381'h0a72cd487d14d37e0c6e807f82cb1235b08ce48805876f07ada42e7329f36277ba7994167149d6de77e9689fc0a5a4ad;
    expected_Zr        <= 381'h0a48d2e1acb79450828b568be742b7dd4993bc813b7ebf0b285bcdd1e77b509e577c06eee94359ef691b7c8a8bd5f0fb;
    
    // Test with k=1 (identity - should return P)
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h137a0eda5bf18308048dfae132880d8bfda2a90c1001ecb279f74cfd6e41fdeb94e403d9a4340c7ffc9fb284310df6f7,
        381'h041ee3cee34d51415d4275eb39b77fa33c0f23b56cbc46e197eb88bad4e0aa3e6530703b9240c6eee8e27a75ad7ac477,
        381'h16c28eed09b31f20d620415f4acc5e5b4168f0543f319b4f852699ba7228cffba3ed37d7c85e323b693db7e1d907da84,
        255'h0943b09b9abc56c56020f7a045360319779b209d5737ac9f160b6c0ab987a59c,
        cycle_count    
    );
   
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count);
    
    
    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.6");
    $display("========================================");
    #`CLK_PERIOD;
    
    expected_Xr        <= 381'h04898ee389243d9bb4694ec0255eaf995b6cf7cf0e81700008dea2d6addf1575742bba2896e32f4949f27e37b0b1154d;
    expected_Yr        <= 381'h182a2034db22052917f408ecdb3fcebc97a8eba6e700ede777b3f0773dd737d4d6a75c50099843971657f5c2972d466e;
    expected_Zr        <= 381'h1653ef69681cc8bb86f6dfa217e6705cb29a6e33ed777139a43ac0bcd47add082ea5a1c29fc4a8a14f8cfbf23b66833c;
    
    
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h0b420a00a8b6fbbb10af10640d0212c7e2d4f730dc899393d05cc6b7233ef461f19314552f2cadd66ac22cd48d052ab3,
        381'h15b2d1e0f09023010b3ea6c4715528b83f28ea1950c990f6fd08ff8ca409ac226e86436bfd6876c13af27306a27a90c8,
        381'h0d3d6186511a31e05a2d5ee1dfc9e6a389560b763347faf138dba8f9d8f5f1d7e97959d824149cbae5c48ef7ed9e571c,
        255'h5be152db319307da5a3def1980532042adaeab762ca3098312bf386a4ba42c6c,
        cycle_count    
    );
   
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count); 
    
  
    
    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.7");
    $display("========================================");
    #`CLK_PERIOD;
    
    expected_Xr        <= 381'h016c6ba1929c6c16cc960a01561178bd2b86a72e6a19f246c146be3c5a4ec379c44e71082312e053bce0ef4391571dde;
    expected_Yr        <= 381'h0492996f67a1fd3b81bc5c2754b1435372a4c0a7f5d47fee378d08f464ae48cbdf3545a14228a5137ebddb033ed8be81;
    expected_Zr        <= 381'h03f4b4abe9c21c32b57a0f493ff7b66a6e75709ef8bf4f07ee4101a7f8d717f16e3a9af6fbbfd1fd3e9e472592df6c65;
    
    
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h0dedc2e838aef99f3fa1c41d90a6664baa73cc757ad94eda932fbd7cc88195668d232957495b91e6c3fc0d6347ff6033,
        381'h0de1cec4f49448a5c6c1c0e588444a2508979d42d603e015dea04d74702be35b7d8ed40578463c2b6f0f77b427863cc7,
        381'h16eb2890885c191928a056cf97dc7b51c8a817f69f8f7456dff2a8f84feb74411f20ad00648a29e304bbbfc8eaa32cd2,
        255'h0a5c40a2c507cba527457af9024a16f4e48a560b33074ad18e21388c1430272a,
        cycle_count    
    );
   
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count); 
    
    
    
    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.8");
    $display("========================================");
    #`CLK_PERIOD;
    
    expected_Xr        <= 381'h03a609989d0dda03b8e6712e1ebdbc2cef0ba9e8dc261dd80fe39df064ac22af6d19d5d224587faf1091ba46a310a4da;
    expected_Yr        <= 381'h01d97f6efd73504b36c0f04fd27bbe419678c9aae59eb48b074edb3174886b56d3b9d7ab092bd70151b1c4dadd5f99b1;
    expected_Zr        <= 381'h0328878b75b260f80cb9a15d5d6137964eeb7f37eba52a988cd9b7680d3489d918402ba24a10192bd2bcb98334516101;
    
    // Test with k=1 (identity - should return P)
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h022e4329edb316cdc8839d969e3321d3fa4b91f49b9000d7edcd7aa49c966435aa2bf07adb26d7ff0d8460e804b4763d,
        381'h0ee7033ac5b9e06e6aedaca4c392cbdb81c7c661d3b798bc0a6d715d811cbb561281a5031057448dd3e32610e4bc089f,
        381'h071549e22d2e017695ba06d06f802d7b2687ea565621f967ae2210e177421cd0669a29cc1db9be768cf4d324cf2a9432,
        255'h56dd2de056927f8c51dc8d3e2671ff336d1a55964255881fdc19dd1b7e55f4e8,
        cycle_count    
    );
   
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count); 
       
    
    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.9");
    $display("========================================");
    #`CLK_PERIOD;
    
    expected_Xr        <= 381'h147d6f69ca361ad545617517f2dbc40a9749af5872d3c0c9a6805d71c416c330f077c823b68e0d0241907c048c8dad21;
    expected_Yr        <= 381'h0a0385847c9d192f41eb0fc513275db8e7c45a4d62d24cd44be1e68149d75bafa4649271e2655dfcb8bb919f22633a4e;
    expected_Zr        <= 381'h17c57415a0615c724c0cccab4b900d86134a9e6a8955c58dfc94defccfd6b78ed6131863d21158f4a6336ce1a4841464;
    
    
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h11a8b463c3ccab2e4ed11d2e77ad1d25594dbc8d29d08d45ba76b3755f291399d4222f36d927203aba5e9d151691831b,
        381'h0391fa1816358cf537de4da4647fa16de857e1f9e6cfb608c32fedd9d25df37883024382ccbcfea3a7ec9b0dc9a2d4a7,
        381'h192ecfbb738bab4de4672d1253c065dbefd4a53048cf278418d0e4e48e65903cdf8f900ac856b99d1f6088267f4bae16,
        255'h6499577ce43e7a032b425fb80af2189a22df35aaf05f4aebaa1a5207b955603f,
        cycle_count    
    );
   
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count); 
     
    
    $display("\n========================================");
    $display("EC Multiplication with testvector 2025.10");
    $display("========================================");
    #`CLK_PERIOD;
    
    expected_Xr        <= 381'h02d71895366b7d38631f699a9289b6ad00613196280167284787397d5290073c9344ee1cf1bfab4b28c31d5853475c0b;
    expected_Yr        <= 381'h0471392fa3cdb4df3274e2e60bd814fdeaab7d9fcf418912c717b4ff0083e87e94a07243f350d6e17fc81abe49c309be;
    expected_Zr        <= 381'h0039f90c51f48f645edb93f067b62a7517700c904aaa62c5b02cce60eb48f52c306a089db163732a6814ef2213324f25;
    
    
    perform_ec_mult(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h0684b5010a961fe244cf06c60810b931d7c8e3fe52618297482e4a2c7c5c91df9c4f26d2235aaee9c871dfac6273b6fc,
        381'h1280923aeca091c81583678030434b6bb4f2ed665e5bc0882ed97a35536bcd6a133b12933b8b86cbd59157b7851256b4,
        381'h185b934d58f4f1ded30a6790dd7feec0a2bae789ac0e39a36c2e329f7d8bdd4535241593d31dd184236bdcfe91fcf66a,
        255'h616d9c734867488769158e6c477a0942176c792135999afd51348fe9502af4fc,
        cycle_count    
    );
   
    
    wait (o_done==1);
    result_ok = same_point(o_Xr, o_Yr, o_Zr, expected_Xr, expected_Yr, expected_Zr, i_p);
    
    $display("Result Xr calculated = %x", o_Xr);
    $display("Result Xr expected   = %x", expected_Xr);
    $display("Error Xr             = %x", expected_Xr - o_Xr);
    $display("");
    $display("Result Yr calculated = %x", o_Yr);
    $display("Result Yr expected   = %x", expected_Yr);
    $display("Error Yr             = %x", expected_Yr - o_Yr);
    $display("");
    $display("Result Zr calculated = %x", o_Zr);
    $display("Result Zr expected   = %x", expected_Zr);
    $display("Error Zr             = %x", expected_Zr - o_Zr);
    $display("");
    
    if (result_ok)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");
        
    $display("cycles: = %d", cycle_count);  
    
    $display("\n========================================");
    $display("ALL TESTS COMPLETED");
    $display("========================================");
    
   $finish;

    end

endmodule