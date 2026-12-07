`timescale 1ns / 1ps

`define RESET_TIME 25
`define CLK_PERIOD 10
`define CLK_PERIOD2 20
`define CLK_HALF 5
`define WAIT_TEST 1000


module tb_ec_adder();

    reg          clk;
    reg          resetn;
    reg  [380:0] i_p;
    reg  [380:0] i_Xp;
    reg  [380:0] i_Yp;
    reg  [380:0] i_Zp;
    reg  [380:0] i_Xq;
    reg  [380:0] i_Yq;
    reg  [380:0] i_Zq;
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
    

    // Instantiate EC adder
    ec_adder_v3 #(
        .WIDTH_p(381)
    ) dut (
        .clk     (clk     ),
        .resetn  (resetn  ),
        .i_start (i_start ),
        .i_p     (i_p     ),
        .i_Xp    (i_Xp    ),
        .i_Yp    (i_Yp    ),
        .i_Zp    (i_Zp    ),
        .i_Xq    (i_Xq    ),
        .i_Yq    (i_Yq    ),
        .i_Zq    (i_Zq    ),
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
        i_Xq     <= 0;
        i_Yq     <= 0;
        i_Zq     <= 0;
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

    task perform_ec_add;
        input [380:0] p;
        input [380:0] Xp;
        input [380:0] Yp;
        input [380:0] Zp;
        input [380:0] Xq;
        input [380:0] Yq;
        input [380:0] Zq;
        output integer cycles;
        begin
            i_p     <= p;
            i_Xp    <= Xp;
            i_Yp    <= Yp;
            i_Zp    <= Zp;
            i_Xq    <= Xq;
            i_Yq    <= Yq;
            i_Zq    <= Zq;
            i_start <= 1'd1;
            start_cycle = cycle_count;
            #`CLK_PERIOD;
            i_start <= 1'd0;
            wait (o_done==1);
            cycles = cycle_count - start_cycle;
            //#`CLK_PERIOD;
        end
    endtask

    initial begin

    #`RESET_TIME


    /*************TEST EC ADDITION*************/    

    $display("\n========================================");
    $display("EC Addition with testvector 2025.1");
    $display("========================================");
    #`CLK_PERIOD;
    
    
    
    // Expected results (TODO: Replace with actual expected values)
    expected_Xr = 381'h01880f032ebc5ff9f8cdcea7f83a36410bfc3863d8cdf6ba38ecccf7b88136cbadead2c904af9cf8264f92812ce71558;
    expected_Yr = 381'h171efa6ad0cc5c89a1fb9ba10afaba328a4a7ab6008ea85ca17794f11453be35cfa0280b9bbeca1456f4142277c8114c;
    expected_Zr = 381'h18ae9488cbe2874695f284dd2e345123db90e4154e9b4cc78a2998559fef5f1851c5763c9d25ba63c5f8faf29f60035d;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,  // p (modulus)
        381'h08cb21b8ed796ac17db878f9759a0aa468dc4224fc8ac49501e820545e6429ec6f43d8cdd9ee4e8f1050e1fc545ebcc1,  // Xp
        381'h15cc02f4d7390f632da715f3c8438aa2a4adcc6530f17149e4ae47a3acc41c8af5e31b721752a20460567983e66dd3ee,  // Yp
        381'h106550b5ebf328471fb316ca079029563849739b4a157fe61060ac9c3cde90c062932c3f9347693656b183a828e21857,  // Zp
        381'h115f3e5db79a4293ca07824001df350d4e2bd215fb124800958b6682db1b51c68a0594496258e6ff652f07d318ee7e31,  // Xq
        381'h15b6b13bf8600c2c9731f564b754103cf3ba5cd302230f0d717c3ee6d9c94c75ea73b12a6b76a3a6a43a135baa390c63,  // Yq
        381'h0fa3d612766f263ec74d09c6cffe5601cceb7f494a2f17c5daae0c2316ef3f6850614b7fb4343c53fcefd5f3969e8421,   // Zq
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
    $display("EC Addition with testvector 2025.2");
    $display("========================================");
    #`CLK_PERIOD2;
    
    // Expected results (TODO: Replace with actual expected values)
    expected_Xr         <= 381'h0059d99fe973e9a714671aee24d4c3cb8534aee86b9c551d91a6c81ef32bcf0288d56a9787393f2c80075af8f2587a62;
    expected_Yr         <= 381'h0e486722afea2be91c251e922e9378276620565583747f2aa28b95bbb5eb9956f4871ade7a6d6567437bee5149bc2219;
    expected_Zr         <= 381'h106ebac64a99d727df5abefb6437dadafbdd8ce80122d7f0140a09b61fc68bd345753dbed80d4e8754edd413c990bc1d;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        
        381'h02e3e31c4e656d4d6c06bbb305e9911e0a8a8a3d954c509d9b47ced7b5dae8dd41694ce3ab1fdaeaaf6a84862a0b7cb0,
        381'h0d88b9d236c9a3bf2e3d6c54e8977661ffe10f1217d60a245c1f3d38e4551f98846447ea9d7858ade2800a8e7ad40109,
        381'h11ae2990e7e3b13efb5e63d42c174fa71158ceeafc0d5295bd467211ed746004dad89c29b01f2010272bac7ad1fbf5fd,
        
        381'h11dd55e22638e739e8d24ed1de118c2f7f0e88e7540156d4c3bafd3cdf5ebc5acf4df7c0935ef1d1153cb858ecb686bc,
        381'h0e2a16566789ea111874504443e704519d71e6d7d192fc68984df0ee128f647d8338b7389fc67b28c7dbfd9f662cf19e,
        381'h17517aef4caaeeb59383d5ef5849326a73f996808902d87006b2be0d53bac894d0bb5626c1954ca127e42c7ec44f0550,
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
    
    //#`CLK_PERIOD;
    
    
    expected_Xr         <= 381'h10c6e0949b4ed575c9895723f6426b5b2876aa116254ac271d8ee5708c864c675942b9b98352487403142b1a9e481b38;
    expected_Yr         <= 381'h14e92bfc17d5b6d09d49fa73e4ba9f527199abc5864d21faa3af6f52d756f8b3ff05b0fc4cbabfcdb8cd6f2b6832fceb;
    expected_Zr         <= 381'h01c7a2ce7436449b506c094561ff5d3d004590a808a9b1fef70508d7910939d3a4781c94bad96d89b7fcc1c10f8c7614;
    
    $display("\n========================================");
    $display("EC Addition with testvector 2025.3");
    $display("========================================");
    #`CLK_PERIOD2;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        
        381'h0326870a329fa32793de992ac52daf1a7aa7cda961efef9dd1ccf2698421ef05e4c209e1a3ac584987f12b91849921c3,
        381'h16044fe14ea36a47895991d59acad42561f5c1603b7908e35583d6072084fc471890e8abbf14cfb105d95f832d01ab1c,
        381'h0fabfe26c3a5ff017bf4035bae7d4ce217d1b8566e10345af689de7e301baef13c5929c7e85fd06b656a47f16eb4209c,
        
        381'h0723d0c456b4d45d4c1ee7a54e9cc03c0ee35f68d27780d8d7f369779673371bd3a55f388a5f7214faace544e6c9b43c,
        381'h00871c522fdf4bff39367985841f0eaba26fbf1a845bb1974e580632d565acd12794cdf5507c3df0fc703ea4557afb50,
        381'h0e68073f38ab5589477a3ad2460213b0ff1a46b1c20c55e326d2af84337ace9db96d1c198933fe0b20b30dd6eed69eaa,
        cycle_count
    );
    
    // Expected results (TODO: Replace with actual expected values)
    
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
    
    //#`CLK_PERIOD;
    
    // Expected results (TODO: Replace with actual expected values)
    expected_Xr         <= 381'h0171c2a39d41ec99215b5cbcbc6e25bbb54421425058dffcc9281cbd490a2100717679f37374f780a405ec0e92b4517d;
    expected_Yr         <= 381'h0b6d334a924604b6d52d61fa017b050351c9354c801d2922223ae8ed487df96b3c62c090c2bab5fb1ce1b1a44d14b72a;
    expected_Zr         <= 381'h031c09480b9c2a1422e511e0d99f9b6357f41a98084705feac7ebc0be2596bef55e5f8f285c3e28299e24d99b9293ae6;

    $display("\n========================================");
    $display("EC Addition with testvector 2025.4");
    $display("========================================");
    #`CLK_PERIOD2;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        
        381'h070d55aef62f6eaf6d6f67d5afd61c002f7083c332f87fc42823568b477d7e140e2434e8e9cf6be9ae73efebd49f1c67,
        381'h022c2cc910d44001f00359c5c85a507f7a3080cdcebf483dc61c9bc9b6c05ebca0dfe3f9b1d8ab9d03f671b6bbb7f48d,
        381'h197e0babfbed66dde5508cdd0024f52b802fb0d31862d62fbfe81676a296b1463652f32605c7eafd7f6bd85424a09fce,
        
        381'h19c00d4d7e653e1780a7e620d7f13a7c36c67370fc96b26fc674d25d6e18829c2da91e3f1c21f0fee1e28586187c0f36,
        381'h15718ee2ee2108ad79d916bd4d7ee76fb100546e17e97868a8e892e1d3a2409c560dcafbfc054dcad60b726f95f0cd99,
        381'h149ef217db8c4300472ee28c33fc48812bb6e24c56cebd788d61b03238cfbab311bfa7f31215bb0782611039380d0a0b,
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
    
   // #`CLK_PERIOD;
    
    
    // Expected results (TODO: Replace with actual expected values)
    expected_Xr         <= 381'h11fb77a1cda95dbfbe44b8fa5940cb80b1a45e93b26e042689e338e0f7f2648ac2f48922c539cc343e245747cf228dcb;
    expected_Yr         <= 381'h023e369042cf271e357b96dffafbc496cbd09cd956de27883163bf73b8a4d296f381a98c42f6d1b7e67c4ae6bcea5d68;
    expected_Zr         <= 381'h11ab704006e32e8c3f47b421c2b0b9cffb7b84144a38f8d4588b39b4caf422e03aeb0154aae209a1c7e30010f99b9eef;
    
    
    $display("\n========================================");
    $display("EC Addition with testvector 2025.5");
    $display("========================================");
    #`CLK_PERIOD2;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        
        381'h137a0eda5bf18308048dfae132880d8bfda2a90c1001ecb279f74cfd6e41fdeb94e403d9a4340c7ffc9fb284310df6f7,
        381'h041ee3cee34d51415d4275eb39b77fa33c0f23b56cbc46e197eb88bad4e0aa3e6530703b9240c6eee8e27a75ad7ac477,
        381'h16c28eed09b31f20d620415f4acc5e5b4168f0543f319b4f852699ba7228cffba3ed37d7c85e323b693db7e1d907da84,
        
        381'h16e87ca0fd732b27fafb57c675853167bc99987c912e281d76cd685b1f29cdbdeb7a6610556ecf87218b8f8497e725df,
        381'h03db76dd86ac08df8f2a998eec27c7ccf0bd6593783c1580ffb4d1139acf381c23642514a932b4fde3388f4ec9229843,
        381'h04c7812e18dfe8a2c1d856915a78995708b5ae06dd0373a26c1bb005d6890fbb3cd0b33d1b399a6430e7f1a2fe655616,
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
    $display("EC Addition with testvector 2025.6");
    $display("========================================");
    #`CLK_PERIOD2;
    
    expected_Xr         <= 381'h0df2523c678fe4b84958103bb52cae8d44022c21250cafb57a7609f9de1989e69484fe82175d7204141c69f63b70d299;
    expected_Yr         <= 381'h038ddbb11892351792243ca640add0b0b72c4176d5007f8bc7956fc6b954197d22fc76ff909e42498be96056842d772d;
    expected_Zr         <= 381'h018e396b84f617b90041fdf69c5165c318485cc6e9477bafabc5b05fa0cd446205733e1dab545318f0a0a7e1352e2772;
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h0b420a00a8b6fbbb10af10640d0212c7e2d4f730dc899393d05cc6b7233ef461f19314552f2cadd66ac22cd48d052ab3,
        381'h15b2d1e0f09023010b3ea6c4715528b83f28ea1950c990f6fd08ff8ca409ac226e86436bfd6876c13af27306a27a90c8,
        381'h0d3d6186511a31e05a2d5ee1dfc9e6a389560b763347faf138dba8f9d8f5f1d7e97959d824149cbae5c48ef7ed9e571c,
        381'h167c3deb93a31231b77377d35acb477a279e089dd471fac2717ea2fb4891b6cf3959f0ab6eeb55e131e614d95e25564e,
        381'h08e9ea3623ea816e0350c023e1dd03e00c3e1cb96cf2fbb9bf8d26a661b7e05565b2d4c31aeb36dd85cc704aba5a7fed,
        381'h15b1ec045913b17db867e3d65b66454a72a7a8927667654b41b4c6941479caefc51c1cb7abc40b914b3e0b6d6aa63c89,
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
    $display("EC Addition with testvector 0 + 0 ");
    $display("========================================");
    #`CLK_PERIOD2;
    
    

    expected_Xr         <= 381'd0;
    expected_Yr         <= 381'd1;
    expected_Zr         <= 381'd0;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        
        381'd0,
        381'd1,
        381'd0,
        
        381'd0,
        381'd1,
        381'd0,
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
    $display("EC Addition with testvector 0 + q ");
    $display("========================================");
    #`CLK_PERIOD2;
    
    

    expected_Xr         <= 381'h0684b5010a961fe244cf06c60810b931d7c8e3fe52618297482e4a2c7c5c91df9c4f26d2235aaee9c871dfac6273b6fc;
    expected_Yr         <= 381'h1280923aeca091c81583678030434b6bb4f2ed665e5bc0882ed97a35536bcd6a133b12933b8b86cbd59157b7851256b4;
    expected_Zr         <= 381'h185b934d58f4f1ded30a6790dd7feec0a2bae789ac0e39a36c2e329f7d8bdd4535241593d31dd184236bdcfe91fcf66a;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        
        381'd0,
        381'd1,
        381'd0,
                       
        381'h0684b5010a961fe244cf06c60810b931d7c8e3fe52618297482e4a2c7c5c91df9c4f26d2235aaee9c871dfac6273b6fc,
        381'h1280923aeca091c81583678030434b6bb4f2ed665e5bc0882ed97a35536bcd6a133b12933b8b86cbd59157b7851256b4,
        381'h185b934d58f4f1ded30a6790dd7feec0a2bae789ac0e39a36c2e329f7d8bdd4535241593d31dd184236bdcfe91fcf66a,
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
    $display("EC Addition with testvector 2025.7");
    $display("========================================");
    #`CLK_PERIOD2;

    expected_Xr         <= 381'h03f0073909558ffbe77dca36a5595a06e19928f8e08ec1d643345631a14a363026e0576968fcd47e3c049f88bb20dcb6;
    expected_Yr         <= 381'h15b2b3a1d93f81a18feb606567e73d5d7f3f1008a4bc3553e657129c90089276c75d10a7d7d2517ca61a366f6c807f1c;
    expected_Zr         <= 381'h0744a30dd7d1954c810dc03abbda2bfb76641412e452983b82115ff22f5549231a520767ac67a33e745229121149dbcd;
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h0dedc2e838aef99f3fa1c41d90a6664baa73cc757ad94eda932fbd7cc88195668d232957495b91e6c3fc0d6347ff6033,
        381'h0de1cec4f49448a5c6c1c0e588444a2508979d42d603e015dea04d74702be35b7d8ed40578463c2b6f0f77b427863cc7,
        381'h16eb2890885c191928a056cf97dc7b51c8a817f69f8f7456dff2a8f84feb74411f20ad00648a29e304bbbfc8eaa32cd2,
        381'h18345aad87d71dd2ff22890d11fe9ba455e04c00883a188e329a24cf83bf1996d380b29805136bd777405e8a79e84e77,
        381'h122d7f869129308a789674cffeb7783aad2e285721207a9a49c544bc774a29cb2fb3fd9e5794c74ea30557683aa33adb,
        381'h11a1ff5dd83f56b6c1278739d6e77171a89519ba7dd09b501ea4157ccd91180671040406c2c0bdf146dabb794b83ea9d,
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
    $display("EC Addition with testvector 2025.8");
    $display("========================================");
    #`CLK_PERIOD2;
    
    expected_Xr         <= 381'h171e4c1c253f4c495a383895245ac487e4f91e64909b7f5f411e157d957d56acc2e520c53ba886aad07b6fd4ebbde6cc;
    expected_Yr         <= 381'h19460fb67af9994c8ac508aed0c8997a5514f62cedb422f23bf0da50856440e041c1d40da85f82b47e0340a922837975;
    expected_Zr         <= 381'h093e5ffd1a441340549091157614f074d8088cbb636f47daa0ab959ffc331ac04ad145f796462a8ba22d85d04caf7528;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h022e4329edb316cdc8839d969e3321d3fa4b91f49b9000d7edcd7aa49c966435aa2bf07adb26d7ff0d8460e804b4763d,
        381'h0ee7033ac5b9e06e6aedaca4c392cbdb81c7c661d3b798bc0a6d715d811cbb561281a5031057448dd3e32610e4bc089f,
        381'h071549e22d2e017695ba06d06f802d7b2687ea565621f967ae2210e177421cd0669a29cc1db9be768cf4d324cf2a9432,
        381'h096f48c7b1374de36c04f6ac11a54b9970bf47e12383758b10471e571fb684f3e2339d03a6ed112b48407c48dda720e3,
        381'h0af861eabecf14d19e494966f9d9586cf93e2d77ecd4f0f6ecaf1def2f8b8294a91afad7942d12402cada6b28221e184,
        381'h0434effbeebcef8e84f4943250e048a4b46a6c9914dc5028a468a9398ab2c673b5200945a8c5aca388051144125b21b2,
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
    $display("EC Addition with testvector 2025.9");
    $display("========================================");
    #`CLK_PERIOD;
    
    
    expected_Xr         <= 381'h027f8c252f46610a172154a49f0b58767d056b9a3d1aa515f4da871af0cc38f25d1013a0ddc0479893e42193c44bf954;
    expected_Yr         <= 381'h01fd2174d33a88e67b281f6495a9100da85f32cfa9ef455cab429ae70e4bf3072ba26cc4e0b3e3f697bad070519440ff;
    expected_Zr         <= 381'h145c7452446f8aefac8723a3307f42ab50f05322d75d07786ec4756cb5d84fb309653f9260f7c28c63c4f3ecaadda50e;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h11a8b463c3ccab2e4ed11d2e77ad1d25594dbc8d29d08d45ba76b3755f291399d4222f36d927203aba5e9d151691831b,
        381'h0391fa1816358cf537de4da4647fa16de857e1f9e6cfb608c32fedd9d25df37883024382ccbcfea3a7ec9b0dc9a2d4a7,
        381'h192ecfbb738bab4de4672d1253c065dbefd4a53048cf278418d0e4e48e65903cdf8f900ac856b99d1f6088267f4bae16,
        381'h05f1c32befbb4c58571da190ebcad2e7d431d136589da88ba94e2b590da13c9f84092e8cffcf0c1765cb99a68794a1a4,
        381'h14cbefc8347469a9d22fb5175c7b4e79e84197e38fe5b13612ff59320c926271e98be928442b12a2959894ab05132df2,
        381'h0dc03dc426ba42dcd7a9fd048e2dc3d2d8c6330996b0752fabc9dacb04517f624005a694f7ea4e4bb79f03d1b96dec00,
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
    $display("EC Addition with testvector 2025.10");
    $display("========================================");
    #`CLK_PERIOD;
    
    

    expected_Xr         <= 381'h0dcf6c0b0c32e98a9fd8583a875f5e3b41dd81062a78bcb260954385f8a254ad45f01d67fef18546fa4d85ffab75a627;
    expected_Yr         <= 381'h0a7ec601090f09d87bea98d499296b460f8bab8d3bb0bc75780209e67c27e7c11ad1d78eec400426a990fc5435357715;
    expected_Zr         <= 381'h0afe4641ac746d954ee118b894720d9ca4fa742ce5a3b71ebc81975e70d4f1ce168ef7b4fd2a791bc29f6e252f5000ea;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        
        381'h0684b5010a961fe244cf06c60810b931d7c8e3fe52618297482e4a2c7c5c91df9c4f26d2235aaee9c871dfac6273b6fc,
        381'h1280923aeca091c81583678030434b6bb4f2ed665e5bc0882ed97a35536bcd6a133b12933b8b86cbd59157b7851256b4,
        381'h185b934d58f4f1ded30a6790dd7feec0a2bae789ac0e39a36c2e329f7d8bdd4535241593d31dd184236bdcfe91fcf66a,
        
        381'h06da399e7192a7613709cf9be774f4f1d66ae96c0c544da43368447f08490654c83086b1e72fd50ea1c72803a818bc28,
        381'h03eda4c6a89f359599de34a8236eb0ace0cc14e5df616ab2dc71668c64ef3e09a4d52dc9a9f798209295b96db1e2aeea,
        381'h10ebcb9e989552f2ddb629e8dcf89dcbaccda9e00d9a2a9158ba3cefc3c54f2f267aaaaf8429199a5aa4d6a042f7cb57,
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
    $display("EC Addition with testvector p + 0 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h0684b5010a961fe244cf06c60810b931d7c8e3fe52618297482e4a2c7c5c91df9c4f26d2235aaee9c871dfac6273b6fc;
    expected_Yr         <= 381'h1280923aeca091c81583678030434b6bb4f2ed665e5bc0882ed97a35536bcd6a133b12933b8b86cbd59157b7851256b4;
    expected_Zr         <= 381'h185b934d58f4f1ded30a6790dd7feec0a2bae789ac0e39a36c2e329f7d8bdd4535241593d31dd184236bdcfe91fcf66a;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        
        381'h0684b5010a961fe244cf06c60810b931d7c8e3fe52618297482e4a2c7c5c91df9c4f26d2235aaee9c871dfac6273b6fc,
        381'h1280923aeca091c81583678030434b6bb4f2ed665e5bc0882ed97a35536bcd6a133b12933b8b86cbd59157b7851256b4,
        381'h185b934d58f4f1ded30a6790dd7feec0a2bae789ac0e39a36c2e329f7d8bdd4535241593d31dd184236bdcfe91fcf66a,
        
        381'd0,
        381'd1,
        381'd0,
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
    $display("EC Addition with testvector 1 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h115d7d543a401317122299513a1848ba2e5cf79255785bcd0bff01f93f29fcc1875defc6808284d05a3c86bc08b1e4bc;
    expected_Yr         <= 381'h182e3708d2c3cf6433b72d55d3ba24b93f0204ad67acd0fe82fb47b0a6bc0c39ab4cc9d7a9fb607b9adad99b84026ddf;
    expected_Zr         <= 381'h0db43f381003feaad5cfd796efd5dd48c1bb62f7a86907c6303f8242987174a6dabfc926a0463f18746f325e335c553b;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h0d325a981798ac0b534910b416184eaa32c87232e32c2d017c36616fa58db5420e63584a14432d4bd47411585d19f86e,
        381'h0a37579de70f192f19603e683526754b96be16cf1413e52d07bfb0d81d3ed0a82c98884729d8e05a6ef9d467eeda8f2a,
        381'h00a81f0236f949ff8f00e053a229af5bc351eea8b196dd44ab74d3c07da0358f8574d10a082ac90da7cc8e0f74fdddaa,
        381'h0fe85a23b7023ea07e998026a12fa6391a00e677213abe16764f3637ecae67ec52eaf3a2759b170de7d0a2d8b0605235,
        381'h14681cd5b11689b991edc83ba0504caf2b08f74714cc9cf282bdbc3cbe3b1c5d8c4788a0fe7a2421b2371cea251b746f,
        381'h0143b4acc1641cba28575f377410a43d148f91a96a78c131a294af2411009a66728c8162e13ddc0b69f3c28b9d3596a8,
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
    $display("EC Addition with testvector 2 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h0be7c34af2b02c0f702b5bf992d6e86b835e56f06f267ee376cbf78bd1e7dd03d48e5e0a0b11b0213618286b951a4675;
    expected_Yr         <= 381'h12020a619b35c4db7781a94b27c22715ac107938e71635935e0fdcc16106d93e88668ba2723490fbb6b0dbe34dab0614;
    expected_Zr         <= 381'h1725989c51e819b6e27630efce5196e908f27f1f061c3020d8a83d3f80c46c58bd8e463fe4a92ab80b816d3cb51925b7;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h05de1e583bd7980a9c83766ad5a55750ad9dc04dbd1fe55e7091f340d7cd01f07de8c45a70fc6b7424a61fe64b46f968,
        381'h0f1171008382108ffb46c5db87bb02e268e517b60e2878b05f969a847786288348cc8b3be423767c1064d872014d65af,
        381'h0881e19f91c07f632223aecf9c884b43401db6fe261734c28ce4a9694987ca2a7d555cb9f89fe1f0ea2d9039e7d97305,
        381'h051560dec2cbcf8a9a0f2a1a199d9c33c3956cb69fa924e22c00ff06a16768cec1fc9382750f6f06828c288d2f6faacc,
        381'h05c4705a905d0615b534a80000b1bb5fdb92d1e5e198017cfce2f1a982fe9c8bee7b4b68bccde21d4ae35cdf559a563d,
        381'h168c4d3fb7c04fc0b3a33b8c8b4ed18730b97f6f30135a75f1c73d39ef92bb0ccb0daa358604b388143768b847aa4062,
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
    $display("EC Addition with testvector 5 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h130ed199129d1da5afb2e663bf21880469f17b7d31fb038e60b21675b49e115494dfd6b364f80ad5e8fc041790cb13bc;
    expected_Yr         <= 381'h0da8709bff011ff7046dd119fc3916279730397d5279bcb07ae1b5a18d40b60d648d59af7e7cfae43f22eb5d3733d0ef;
    expected_Zr         <= 381'h17b8566d7b897e6eb4440f8acee536c8089441933d22e16a0cf7d293b6b6b4309dcb97477ae797644a6ea0234d82c3f3;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h1856fdf69842d9dcdfb5b61b6de79adde8b93ef3e2118775607bdd63102223b975f37f2940f65586cd2a8927687fc32b,
        381'h0fdc8e85a0c7e735ba9ae4ea1fff9e7ca57a45397eb5e038c5cc6291b11ecd04dec9b3258df6093091722d2c0c20d5a2,
        381'h0310da0cafb48c69fc190418da4240e83404787a84e25269e1d7d67047f6a780b561caca645321b6035a861bedb714df,
        381'h15431a4a993d18c459ac07a0b2d89843614d38a41df46e249b21cf2fbc509e60815b94c6bd12eb41e38d7247cec10ff4,
        381'h013d4821deadbe689cc4f9a81c092dfbd01fbbfc737c2953edbc55f0b059f9450fd558dbedaa6e9c12ed71d1d5f77c1c,
        381'h12c906462b5d692dc490485eccacf73892ae8472acd18856a70ffdd37a5cd5d4f45c1f13c1942d7ca4f33cb7037522cb,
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
    $display("EC Addition with testvector 10 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h0e08f12a1c70b88403898c315320c0ba823c6c6dbec154f69acefbe0a873bb2a4be6a031e67233f58648d39a4a01f9ce;
    expected_Yr         <= 381'h16cd77e31450c309b56f24071d26f9b743f02d4dc2ce83c00fd7f7979d1c0111f37e224a0064a78b38fe7f999faf6314;
    expected_Zr         <= 381'h043b1838fe4fa732099842849debd4567d9073b0b111d6b6325fe572ef9e2895d726c3136fa6f92cfdadea29c6467c76;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h1872a3ab909a5c019fb22e4fd39471dc40eb3b3aab5f78f8099bcf4f392f1a90f0b249a8a103fa3723a01765ce598b32,
        381'h151492684d38db38adebef129eb066eba3992e19ee5cc7b20d8d490552d68e2724d7dd0c3b54c4710f4e8fc739c9505a,
        381'h148969b35778453c410168185729c817f861a9f900986c7ea548e155c2146eaa51a183fd2b9bce8f13862b6984b1ac98,
        381'h09452003fd3cac2edda400a2f61de4dc8610b59f96b31b0d64c838b10a80568850fbf14ab7e366b3f73ef002861ecc31,
        381'h04bfa59a58be20e66d336100e737671ec7cf8bc7658d1d07dd9d42c50535a4e6dcac5b08964e0d5502dc52d900163a55,
        381'h0cc5acf4fa0c08c07f47ace36302bb829d90e55391355e909a40b53fecae26022987f32f57c89f466d6e4387bdd14ebd,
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
    $display("EC Addition with testvector 30 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h05b18c0e1328a9f4e981ee87167656cc637e3f0450aa7496622fd9bf65876598c9cc2eb4d251db25457292573d63fe4c;
    expected_Yr         <= 381'h0b8e612724ad7ceaf3a5fce2938250a1c3f0101010a515d4772f0319184d88ee39554134062ac1ca1eded5ca9e3b18f3;
    expected_Zr         <= 381'h0f2f975d9f0110d20f98ebb7d17ea56e677d2088fc5b5a7e1d590165efca6522f5fc9ab87bd2c20f5d94f55b72b36b35;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h08d2512d8a55ee6f973b6fe949c14b8e5a1b89112060f36d3206a912c978e5ec0d1217d0b1f2834ab53a2dea5c39c5a8,
        381'h0068dcf845fca86e7c5284e9bbbae94b22c06636aaf405315b034dc6345866789fa55068787556bf28322894dd469d50,
        381'h0dc6672d155e98565843924a24adbe56ad9875f57c567c62bb824ba40485edf70bb9b6acca1b8e3e00ade88b810f98f0,
        381'h0e268e0d2d359c93c85af8651a2ab340db30ca555febae302b611ab46cdd16fe603e41bf81c30529b4b66a4f310465e5,
        381'h00abcc51a9ae5e3fb5f98a3733982c809fee55312a3d5c331b76168f72732d9576f46393dea305e4ea3ba0a12b332661,
        381'h115d948f260a0459f659c191868de3eeea372aab72496b3e3591a50dfce871fa5906acc754ef402e662694f20ca77d84,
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
    $display("EC Addition with testvector 32 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h0c27f53efce12b36c59e9039f78e68d597ae1c1ab21d1f0a265bf1fcc26fe3de13ad9c6f934a64f3dac96750d33837b0;
    expected_Yr         <= 381'h01d30560418b5b6deb0658e0571e89034a7d87c9662c81aa740058b6f031ba7a2be82e33438d9b7bc47c138609d7eca3;
    expected_Zr         <= 381'h0c4df316780c43e89cea036f706731f837b7558d6eb3238326443654930264d48519b7540d0434b8f70e0732fe63b44c;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h09aa351a30024af9c3ffe84560e68f4ddf564abd0b2afb269514bda18519d17d32175b3524e761f188ad3581b0be5dba,
        381'h130092153fe8ce82e22916af97bab0f39d56931ff5a1267d646231153b973fd70def84c9079b38201583c875c589df04,
        381'h072d12545ed77eaab4c114b212c3cfa25136244ea3bdbe5de13020398c61c2113fb85d8263a5742ede9462b2b55785e4,
        381'h05fff56536dacc85b26902530907724cf662f37e433020cab1106311a316b74c7ad62f8b260cde79326fc352fd4a29ff,
        381'h045b05d299510bb8637145031b3fd0d1f3a7bf8910a08fb0bbc275b701adb294f5e3bf0f9f694ab767082391635c886b,
        381'h03edc3a275959d14db63933dd55a5febc024a630d2445388bf112acef62381acc84ded4757eb552559225af448b49db2,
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
    $display("EC Addition with testvector 50 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h1761f5da7de29ad5216bb298ab293320dfcc87186e9a2e3a8451a0a11bfbf9de6ce6fa3a200170a0254a0e26c503b71a;
    expected_Yr         <= 381'h137c3a0b13482659dd28972cc6e95bef8ad201f9047bfba609dcf9b8643de91b7e349c99fec6d46ce33456d16f0a8c79;
    expected_Zr         <= 381'h19979583249dd810d3e3b4bad80f2692fbb55ab4ed413805e48ce66d78156e4871f7844f5875323099657ce2cdcde188;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h0b717ff520ba731fc2adcec90a9d404aaea254c115942b5b607a114c443a916b202f73c276a8536584c517d4866d9a7c,
        381'h13ea53d6f5dd5e0be1ade7e07f830260a61e686016eda3e9dcbfbbfc3325116216ad2008c6b157161f81c442985d0e30,
        381'h021d1823e1dc375ea714fb2ecedcba0e83b545918c61040e98e3fdbb3398de17c09e8aed3022804c74d658b2bec1740d,
        381'h0bdfd2b0c7ca15cddcee23bfa4aa399acbfe64f41c13411f0d760c9c5e48c43c57944382798086f3596d6cb261957e2b,
        381'h0ff77ac1522ee603ecb423be672a5e08309989c6d4f1a45ffccd163d139b34ec5b112f53fcb106a2b2907ff8518c6ebd,
        381'h05a8ab51652ed48f27fbdd54de9f60a8e0d3235cd6c30b3bf543363524aefccb557a7f432006c40df7b861aea859bc88,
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
    $display("EC Addition with testvector 1000 ");
    $display("========================================");
    #`CLK_PERIOD;
    

    expected_Xr         <= 381'h185dadabe07f8d7432d969aa4ffa55d319e9df59c4bc1a6b3eb9a75f1773e80296c620506a6fbf74e5677653fb66ac20;
    expected_Yr         <= 381'h0a67b881cdfb368d98b903b2f9f0a1f644b5ae93901fbe296e594f342d6da105e8bc28ae0c2e244e037d74d390ef1895;
    expected_Zr         <= 381'h112f108f505f29e469f1443e38ce94f0b07f9e27713f6f680eda41bdc11c5dcccf5efe4594a8fd57ab164439a1e47b39;
    
    // TODO: Replace with actual test vectors
    perform_ec_add(
        381'h1a0111ea397fe69a4b1ba7b6434bacd764774b84f38512bf6730d2a0f6b0f6241eabfffeb153ffffb9feffffffffaaab,
        381'h16b23e3f01f2a18c1ac2ab013bd79d0b1b4c8b1b10eade7022187e63bcc566b3270762aed17697346618bee99f3d58d9,
        381'h158704f03be112fb00d456f6579877df1ac5bfcf3ceaa5f8c3736a9fe59160e48256e7d73314e888c8bd490c586df041,
        381'h06e258e6cc7750708d77e7bd2938f18f41325e7a41c30b2a3f5520a70ebe0df28fc6d16e8d33ee555a08c843bab878dc,
        381'h08883b00dcfb77af55ff8ecede317d567c819848ec961ef2443feb262a34a5da2eb557978f639e18f780c961e134e74e,
        381'h1401b710858ae89cf6123e732f6b83d2ebd1bd682f777fd1e433d4c54fa069153d6b3ea6c2fa1f5285fe5217ee765de9,
        381'h0b2911b6dad0da6c3d0f58dfe3d67743855c4dd9e8147cf34d1c672060f859b40f0a5991c400f1615d9ae9a6836ddad2,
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