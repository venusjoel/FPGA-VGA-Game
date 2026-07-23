// game controller dudy Febriary 2020
// (c) Technion IIT, Department of Electrical Engineering 2021 
// updated --Eyal Lev 2021

module game_controller (
    input  logic clk,
    input  logic resetN,
    input  logic startOfFrame,           // short pulse every start of frame 30Hz 
    input  logic drawing_request_smiley,
    input  logic drawing_request_boarders,
    input  logic enterIsPressed,

    // #1 - number/box drawing request
    input  logic drawing_request_number,

    output logic collision,              // active in case of collision between two objects
    output logic SingleHitPulse,         // single pulse per frame on collision
    output logic arrowFreeze             // NEW: control arrow freeze
);

    // ----------------------------------------------------
    // Collision flags
    // ----------------------------------------------------
    logic flag;                    // semaphore: only once per frame
    logic collision_smiley_number; // smiley vs number

    assign collision_smiley_number = drawing_request_smiley && drawing_request_number;

    // any collision
    assign collision = (drawing_request_smiley && drawing_request_boarders)
                       || collision_smiley_number;

    // ----------------------------------------------------
    // Simple state machine for arrow
    // ----------------------------------------------------
    logic [1:0] state;
    localparam STATE_AIM  = 2'b00;   // arrow swings
    localparam STATE_LOCK = 2'b01;   // arrow frozen

    // enter key edge detection
    logic enter_d;
    wire  enter_rise;

    assign enter_rise = enterIsPressed & ~enter_d;

    // ----------------------------------------------------
    // Main sequential block
    // ----------------------------------------------------
    always_ff @(posedge clk or negedge resetN) begin
        if (!resetN) begin
            flag           <= 1'b0;
            SingleHitPulse <= 1'b0;
            enter_d        <= 1'b0;
            state          <= STATE_AIM;
            arrowFreeze    <= 1'b0;   // start with arrow moving
        end else begin
            // latch enter for edge detection
            enter_d <= enterIsPressed;

            // ------------ state machine ------------
            case (state)
                STATE_AIM: begin
                    arrowFreeze <= 1'b0;   // arrow swings
                    if (enter_rise) begin
                        state <= STATE_LOCK;   // freeze when Enter is pressed
                    end
                end

                STATE_LOCK: begin
                    arrowFreeze <= 1'b1;   // arrow frozen

                    if (enter_rise) begin
                         state <= STATE_AIM;
                    end
                end

                default: state <= STATE_AIM;
            endcase
            // ---------------------------------------

            // -------- SingleHitPulse logic --------
            SingleHitPulse <= 1'b0;   // default

            if (startOfFrame)
                flag <= 1'b0;         // reset once per frame

            if (collision_smiley_number && (flag == 1'b0)) begin
                flag           <= 1'b1;
                SingleHitPulse <= 1'b1; 
            end
            // --------------------------------------
        end
    end

endmodule
