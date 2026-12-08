module montgomery #(
    parameter WIDTH = 381
) (
    input  wire clk,
    input  wire resetn,
    input  wire start,
    input  wire [WIDTH-1:0] in_a,
    input  wire [WIDTH-1:0] in_b,
    input  wire [WIDTH-1:0] in_m,
    output reg  [WIDTH-1:0] result,
    output reg  done
);

    // Combinational adder/subtractor  
    reg              add_sub;
    reg  [WIDTH+3:0] add_a, add_b;
    wire [WIDTH+4:0] add_res = add_sub ? 
                               ({1'b0, add_a} - {1'b0, add_b}) :
                               ({1'b0, add_a} + {1'b0, add_b});

    localparam [2:0]
        IDLE     = 3'd0,
        PREBM    = 3'd1,
        SETUP    = 3'd2,
        LOOP     = 3'd3,
        FINAL    = 3'd4,
        FINAL2   = 3'd5,
        CPA      = 3'd6;

    reg [2:0]       state;
    reg [WIDTH+3:0] C;        // in LOOP: sum vector of C in carry-save form (OPT-04)
    reg [WIDTH+3:0] Cc;       // in LOOP: carry vector; the value of C is C + Cc
    reg [WIDTH+3:0] B_plus_M;
    reg [8:0]       counter;
    reg [WIDTH-1:0] diff;     // C - M, registered (OPT-02)
    reg             borrow;   // C < M
    reg [WIDTH-1:0] A_sr;     // A, shifted right once per iteration (OPT-03)
    
    // OPT-04: one loop step is C + Cc + operand through a 3:2 compressor (one LUT level per
    // bit, no carry chain), then a shift. q only needs bit 0 of the true sum, C[0] ^ Cc[0].
    // The shared adder is used once at the end (CPA) to resolve C + Cc.
    wire [WIDTH+3:0] cs_sum   = C ^ Cc ^ add_b;
    wire [WIDTH+3:0] cs_carry = (C & Cc) | (C & add_b) | (Cc & add_b);
    wire [WIDTH+3:0] C_shifted = {1'b0, cs_sum[WIDTH+3:1]};  // cs_sum is even
    wire next_c0 = cs_sum[1] ^ cs_carry[0];                   // bit 0 of C_shifted + cs_carry
    wire [8:0] next_counter = counter + 1'b1;
    // OPT-03: bits of A come from a shift register. in_a[counter] was a 381-to-1 mux
    // driven by the counter, the module's critical path (~80% routing delay).
    wire next_ai = A_sr[1];
    
    // Current iteration q computation
    wire current_ai = A_sr[0];
    wire ai_and_b0 = current_ai & in_b[0];
    wire q = C[0] ^ Cc[0] ^ ai_and_b0;

    // Current O_sel selection (combinational)
    wire [WIDTH+3:0] O_sel = (current_ai & q)  ? B_plus_M :
                             (current_ai & !q) ? {{3{1'b0}}, in_b} :
                             (!current_ai & q) ? {{3{1'b0}}, in_m} :
                             {(WIDTH+4){1'b0}};
    
    // Next iteration q computation (for setting up next add_b)
    wire next_ai_and_b0 = next_ai & in_b[0];
    wire next_q = next_c0 ^ next_ai_and_b0;
    
    // Next O_sel (for next iteration setup)
    wire [WIDTH+3:0] next_O_sel = (next_ai & next_q)  ? B_plus_M :
                                  (next_ai & !next_q) ? {{3{1'b0}}, in_b} :
                                  (!next_ai & next_q) ? {{3{1'b0}}, in_m} :
                                  {(WIDTH+4){1'b0}};

    // Only the control registers (state, done) are reset, synchronously like the rest of the
    // design. The datapath is always loaded before it is read (IDLE -> PREBM -> SETUP), so it
    // needs no reset; leaving it out keeps the reset net off ~1,930 flip-flops per instance.
    always @(posedge clk) begin
        done <= 1'b0;

        case (state)
            IDLE: begin
                if (start) begin
                    C       <= {(WIDTH+4){1'b0}};
                    Cc      <= {(WIDTH+4){1'b0}};
                    counter <= 9'd0;
                    A_sr    <= in_a;
                    // Precompute B+M
                    add_a   <= {{3{1'b0}}, in_b};
                    add_b   <= {{3{1'b0}}, in_m};
                    add_sub <= 1'b0;
                    state   <= PREBM;
                end
            end

            PREBM: begin
                // Store B+M
                B_plus_M <= add_res[WIDTH+3:0];
                counter  <= 9'd0;
                state    <= SETUP;
            end

            SETUP: begin
                // Now B_plus_M is available, set up first iteration (C = Cc = 0)
                add_b    <= O_sel;  // O_sel can now use B_plus_M if needed
                state    <= LOOP;
            end

            LOOP: begin
                // add_b holds this iteration's operand; no adder in the loop
                C  <= C_shifted;
                Cc <= cs_carry;

                if (counter == WIDTH - 1) begin
                    // Resolve C + Cc on the shared adder
                    add_a   <= C_shifted;
                    add_b   <= cs_carry;
                    add_sub <= 1'b0;
                    state   <= CPA;
                end else begin
                    counter <= next_counter;
                    A_sr    <= A_sr >> 1;
                    // Setup next iteration using pre-computed next_O_sel
                    add_b   <= next_O_sel;  // Use next iteration's O_sel
                    state   <= LOOP;
                end
            end

            CPA: begin
                // C = C + Cc, then the final subtraction C - M
                C       <= add_res[WIDTH+3:0];
                add_a   <= add_res[WIDTH+3:0];
                add_b   <= {{3{1'b0}}, in_m};
                add_sub <= 1'b1;
                state   <= FINAL;
            end

            FINAL: begin
                // OPT-02: register C - M and its borrow; selecting in the same cycle put the
                // 385-bit carry chain in series with a 381-bit mux (the critical path).
                diff   <= add_res[WIDTH-1:0];
                borrow <= add_res[WIDTH+4];
                state  <= FINAL2;
            end

            FINAL2: begin
                result <= borrow ? C[WIDTH-1:0] : diff;   // keep C if C < M
                done   <= 1'b1;
                state  <= IDLE;
            end

            default: state <= IDLE;
        endcase

        // Last assignment wins: reset overrides the control registers only.
        if (!resetn) begin
            state <= IDLE;
            done  <= 1'b0;
        end
    end

endmodule
