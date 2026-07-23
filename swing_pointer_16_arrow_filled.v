module swing_pointer_16_arrow_filled #(
    parameter integer cx         = 320,          // base X
    parameter integer cy         = 40,          // base Y
    parameter integer L          = 80,           // shaft length
    parameter integer T          = 3,            // shaft thickness
    parameter integer AH_LEN     = 18,           // arrowhead length
    parameter integer AH_WID     = 10,           // arrowhead half-width
    parameter [7:0]  ARROW_COLOR = 8'b1110_0000  // arrow RGB color
)(
    input  wire        clk,          // slow update clock (not pixel clock!)
    input  wire [10:0]  x,            // current VGA pixel X
    input  wire [10:0]  y,            // current VGA pixel Y
    input  wire        freeze,       // 1 = stop swing
    output wire        ArrowDrawingRequest,    // 1 = draw arrow on this pixel
    output wire [7:0]  arrowRGB      // arrow color
);

    localparam SHIFT = 8;

    // ------------------------------------------------------
    // 16-state LUT for 0°..180° (fixed point: *256)
    // ------------------------------------------------------
    reg signed [15:0] dx_lut [0:15];
    reg signed [15:0] dy_lut [0:15];

    initial begin
        dx_lut[0]  =  256; dy_lut[0]  =   0;   //   0°
        dx_lut[1]  =  250; dy_lut[1]  =  53;   //  12°
        dx_lut[2]  =  234; dy_lut[2]  = 104;   //  24°
        dx_lut[3]  =  207; dy_lut[3]  = 150;   //  36°
        dx_lut[4]  =  171; dy_lut[4]  = 190;   //  48°
        dx_lut[5]  =  128; dy_lut[5]  = 222;   //  60°
        dx_lut[6]  =   79; dy_lut[6]  = 243;   //  72°
        dx_lut[7]  =   27; dy_lut[7]  = 255;   //  84°
        dx_lut[8]  =  -27; dy_lut[8]  = 255;   //  96°
        dx_lut[9]  =  -79; dy_lut[9]  = 243;   // 108°
        dx_lut[10] = -128; dy_lut[10] = 222;   // 120°
        dx_lut[11] = -171; dy_lut[11] = 190;   // 132°
        dx_lut[12] = -207; dy_lut[12] = 150;   // 144°
        dx_lut[13] = -234; dy_lut[13] = 104;   // 156°
        dx_lut[14] = -250; dy_lut[14] =  53;   // 168°
        dx_lut[15] = -256; dy_lut[15] =   0;   // 180°
    end


    // ------------------------------------------------------
    // Swing controller: dir = 0..15..0..15...
    // ------------------------------------------------------
    reg [4:0]  dir    = 0;
    reg        dir_up = 1;
    reg [19:0] step_cnt = 20'd0;   // clock divider

    // 25 MHz / 16,500,000
    localparam integer STEP_DIV = 20'd16500000;

    always @(posedge clk) begin
        if (!freeze) begin
            if (step_cnt == STEP_DIV - 1) begin
                step_cnt <= 20'd0;

                // update direction only once per STEP_DIV cycles
                if (dir_up) begin
                    if (dir == 5'd15) begin
                        dir_up <= 1'b0;
                        dir    <= 5'd14;
                    end else begin
                        dir    <= dir + 5'd1;
                    end
                end else begin
                    if (dir == 5'd0) begin
                        dir_up <= 1'b1;
                        dir    <= 5'd1;
                    end else begin
                        dir    <= dir - 5'd1;
                    end
                end
            end else begin
                step_cnt <= step_cnt + 20'd1;
            end
        end
    end


    // ------------------------------------------------------
    // Get direction vector and endpoint (ex, ey)
    // ------------------------------------------------------
    wire signed [15:0] dx = dx_lut[dir];
    wire signed [15:0] dy = dy_lut[dir];

    wire signed [15:0] ex = cx + ((dx * L) >>> SHIFT);
    wire signed [15:0] ey = cy + ((dy * L) >>> SHIFT);

    // ------------------------------------------------------
    // Arrowhead side points (ax,ay) and (bx,by)
    // ------------------------------------------------------
    wire signed [15:0] ux = dx;
    wire signed [15:0] uy = dy;
    wire signed [15:0] px = -uy;
    wire signed [15:0] py =  ux;

    wire signed [15:0] ax =
        ex - ((ux * AH_LEN) >>> SHIFT) + ((px * AH_WID) >>> SHIFT);
    wire signed [15:0] ay =
        ey - ((uy * AH_LEN) >>> SHIFT) + ((py * AH_WID) >>> SHIFT);

    wire signed [15:0] bx =
        ex - ((ux * AH_LEN) >>> SHIFT) - ((px * AH_WID) >>> SHIFT);
    wire signed [15:0] by =
        ey - ((uy * AH_LEN) >>> SHIFT) - ((py * AH_WID) >>> SHIFT);

    // ------------------------------------------------------
    // Cast current pixel to signed for math
    // ------------------------------------------------------
    wire signed [15:0] xs = x;
    wire signed [15:0] ys = y;

    // ------------------------------------------------------
    // 1) Shaft: distance-to-line test between (cx,cy) and (ex,ey)
    // ------------------------------------------------------
    wire signed [15:0] svx = ex - cx;
    wire signed [15:0] svy = ey - cy;
    wire signed [15:0] swx = xs - cx;
    wire signed [15:0] swy = ys - cy;

    wire signed [31:0] s_proj     = svx*swx + svy*swy;
    wire signed [31:0] s_seg_len2 = svx*svx + svy*svy;

    wire s_on_seg = (s_proj >= 0) && (s_proj <= s_seg_len2);
	 
	 wire signed [31:0] s_area2_tmp = svx*swy - svy*swx;
    wire signed [31:0] s_area2     = (s_area2_tmp < 0) ? -s_area2_tmp : s_area2_tmp;

    // simpler thickness control: distance ≈ |area2| <= T * L
    wire signed [31:0] L_ext = L;
    wire s_thick = (s_area2 <= (T * L_ext));

    wire shaft_on = s_on_seg && s_thick;


    // ------------------------------------------------------
    // 2) Filled triangle arrowhead: point-in-triangle test
    //    Triangle vertices: v0=(ex,ey), v1=(ax,ay), v2=(bx,by)
    // ------------------------------------------------------
    // Edge 0: v0 -> v1
    wire signed [15:0] e0x = ax - ex;
    wire signed [15:0] e0y = ay - ey;
    wire signed [15:0] p0x = xs - ex;
    wire signed [15:0] p0y = ys - ey;

    wire signed [31:0] c0 = e0x*p0y - e0y*p0x;

    // Edge 1: v1 -> v2
    wire signed [15:0] e1x = bx - ax;
    wire signed [15:0] e1y = by - ay;
    wire signed [15:0] p1x = xs - ax;
    wire signed [15:0] p1y = ys - ay;

    wire signed [31:0] c1 = e1x*p1y - e1y*p1x;

    // Edge 2: v2 -> v0
    wire signed [15:0] e2x = ex - bx;
    wire signed [15:0] e2y = ey - by;
    wire signed [15:0] p2x = xs - bx;
    wire signed [15:0] p2y = ys - by;

    wire signed [31:0] c2 = e2x*p2y - e2y*p2x;

    wire tri_pos = (c0 >= 0) && (c1 >= 0) && (c2 >= 0);
    wire tri_neg = (c0 <= 0) && (c1 <= 0) && (c2 <= 0);

    wire tri_on = tri_pos || tri_neg;

    // ------------------------------------------------------
    // Final outputs
    // ------------------------------------------------------
    assign ArrowDrawingRequest = shaft_on || tri_on;
    assign arrowRGB = ARROW_COLOR;

endmodule
