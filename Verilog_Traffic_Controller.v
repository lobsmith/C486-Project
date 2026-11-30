// VERILOG TRAFFIC CONTROLLER

`timescale 1ns / 1ps

/***********************************************************************************************************/
/*************************************** 1. MODULE DECLARATION & I/O ***************************************/
/***********************************************************************************************************/

// port declaration: define inputs and outputs
module traffic_controller(
    // INPUTS: clock and reset signals
    input  wire  clk,                        // FPGA clock signal
    input  wire  reset,                      // reset signal

    // INPUTS: 4 Hall sensors
    input  wire  blue_sensor_north,          // Blue Street, Northmost sensor (Southbound)
    input  wire  blue_sensor_south,          // Blue Street, Southmost sensor (Northbound)
    input  wire  purple_sensor_east,         // Purple Street, Eastmost sensor (Westbound)
    input  wire  purple_sensor_west,         // Purple Street, Westmost sensor (Eastbound)

    // OUTPUTS: 8 LEDs (2 red, 2 yellow, 2 green, 2 waiting indicators)
    output reg   blue_green,                 // BLUE: green;  PURPLE: red
    output reg   blue_yellow,                // BLUE: yellow; PURPLE: red
    output reg   blue_red,                   // BLUE: red;    PURPLE: red (before transition to PURPLE_GREEN)
    output reg   purple_green,               // BLUE: red;    PURPLE: green
    output reg   purple_yellow,              // BLUE: red;    PURPLE: yellow
    output reg   purple_red,                 // BLUE: red;    PURPLE: red (before transition to BLUE_GREEN)
    output reg   blue_waiting,               // blue waiting indicator
    output reg   purple_waiting,             // purple waiting indicator

    // OUTPUTS: 4 external Blue breadboard LEDs (bottom row of JXADC connector)
    output wire blue_red_external,           // JXADC(7)  - K3
    output wire blue_yellow_external,        // JXADC(8)  - M3
    output wire blue_green_external,         // JXADC(9)  - M1
    output wire blue_waiting_external,       // JXADC(10) - N1

    // OUTPUTS: 4 external Purple breadboard LEDs (bottom row of JA connector)
    output wire purple_red_external,         // JA(7)  - H1
    output wire purple_yellow_external,      // JA(8)  - K2
    output wire purple_green_external,       // JA(9)  - H2
    output wire purple_waiting_external,     // JA(10) - G3

    // OUTPUTS: four-digit seven-segment timer display
    output reg  [6:0] seg,                   // segments A through G
    output reg  [3:0] an,                    // digit enables
    output reg        dp                     // decimal point
);

    /***********************************************************************************************************/
    /********************************* 2. FSM STATE DEFINITIONS & ARCHITECTURE *********************************/
    /***********************************************************************************************************/

    // define unique binary encodings for each state; start state: ALL_RED_TO_BLUE
    parameter ALL_RED_TO_BLUE   = 3'b000;    // ALL_RED_TO_BLUE   = 0b000
    parameter BLUE_GREEN        = 3'b001;    // BLUE_GREEN        = 0b001
    parameter BLUE_YELLOW       = 3'b010;    // BLUE_YELLOW       = 0b010
    parameter ALL_RED_TO_PURPLE = 3'b011;    // ALL_RED_TO_PURPLE = 0b011
    parameter PURPLE_GREEN      = 3'b100;    // PURPLE_GREEN      = 0b100
    parameter PURPLE_YELLOW     = 3'b101;    // PURPLE_YELLOW     = 0b101

    // define state registers (3 bits wide for 6 states)
    reg [2:0] current_state;
    reg [2:0] next_state;

    /********** EXTERNAL LED DISPLAY (JA/JXADC CONNECTORS) ***********/

    // BLUE STREET (JXADC connector)
    assign blue_red_external       = blue_red;
    assign blue_yellow_external    = blue_yellow;
    assign blue_green_external     = blue_green;
    assign blue_waiting_external   = blue_waiting;
    
    // PURPLE STREET (JA connector)
    assign purple_red_external     = purple_red;
    assign purple_yellow_external  = purple_yellow;
    assign purple_green_external   = purple_green;
    assign purple_waiting_external = purple_waiting;

    /********************* ELAPSED TIMER DISPLAY *********************/

    // elapsed seconds in the current FSM phase
    reg [5:0] elapsed_seconds;

    // remember the previous FSM state to detect phase changes
    reg [2:0] previous_state;

    // counter used to refresh the four display digits
    reg [19:0] refresh_counter;

    // current digit being displayed
    reg [3:0] display_digit;

    // convert elapsed seconds into decimal digits
    wire [3:0] elapsed_ones;
    wire [3:0] elapsed_tens;

    assign elapsed_ones = elapsed_seconds % 10;
    assign elapsed_tens = (elapsed_seconds / 10) % 10;

    /***********************************************************************************************************/
    /**************************************** 3. TRAFFIC LIGHT TIMING ******************************************/
    /***********************************************************************************************************/
    
    /************************* CLOCK TIMER *************************/

    // Basys 3 runs on 100MHz clock (100 million cycles per second)
    // define the 100,000,000 cycle limit using 27 bits
    parameter CLOCK_MAX = 27'd100000000;

    // define internal timing register (27-bit register)
    reg [26:0] count;

    // generate a one-second timing tick (1-bit register)
    reg one_second_tick;

    // implement sequential timing logic (producing one pulse per second)
    // ALWAYS block executes when the clock has a rising edge or reset is activated
    always @(posedge clk or posedge reset) begin
        // IF reset has been activated
        if (reset) begin
            count           <= 27'd0;        // reset counter to 0
            one_second_tick <= 1'b0;         // one-second signal turned off (1'b0)
        end

        // NORMAL OPERATION: IF clock is on rising edge and reset is not activated
        else begin
            // DEFAULT: no one-second tick at the beginning of each clock cycle (1'b0)
            one_second_tick <= 1'b0;

            // IF count has reached the 100MHz limit (count == 99,999,999)
            if (count == CLOCK_MAX - 1) begin
                count           <= 27'd0;    // reset counter to 0
                one_second_tick <= 1'b1;     // produce one-second tick (1'b1)
            end
            
            // IF count has NOT reached the 100MHz limit (count != 99,999,999)
            else begin
                count <= count + 1'b1;       // add one cycle to the counter and continue
            end
        end
    end

    /*********************** YELLOW LIGHT TIMER ***********************/

    // define the 3-second yellow light limit using 2 bits
    parameter YELLOW_MAX = 2'd3;

    // define internal yellow light timer register (2-bit register)
    reg [1:0] yellow_count;

    // implement sequential yellow light timing logic (count by one-second intervals)
    always @(posedge clk or posedge reset) begin
        // IF reset has been activated
        if (reset) yellow_count <= 2'd0;                                 // reset counter to 0

        // IF the machine is currently in a yellow light state
        else if ((current_state == BLUE_YELLOW) || (current_state == PURPLE_YELLOW)) begin
            // IF one-second tick occurs
            if (one_second_tick) begin
                // IF count has reached the 3-second limit
                if (yellow_count == YELLOW_MAX) yellow_count <= 2'd0;    // reset counter to 0
                
                // IF count has NOT reached the 3-second limit
                else yellow_count <= yellow_count + 1'b1;                // add one second to the counter and continue
            end
        end

        // IF the machine is NOT in a yellow light state
        else yellow_count <= 2'd0;                                       // reset counter to 0
    end

    /************************* ALL-RED TIMER *************************/
    
    // define the 2-second all-red limit using 2 bits
    parameter ALL_RED_MAX = 2'd2;

    // define internal all-red timer register (2-bit register)
    reg [1:0] all_red_count;

    // implement sequential all-red timing logic (count by one-second intervals)
    always @(posedge clk or posedge reset) begin
        // IF reset has been activated
        if (reset) all_red_count <= 2'd0;                                  // reset counter to 0

        // IF the machine is currently in an all-red state
        else if ((current_state == ALL_RED_TO_BLUE) || (current_state == ALL_RED_TO_PURPLE)) begin
            // IF one-second tick occurs
            if (one_second_tick) begin
                // IF count has reached the 2-second limit
                if (all_red_count == ALL_RED_MAX) all_red_count <= 2'd0;   // reset counter to 0
                
                // IF count has NOT reached the 2-second limit
                else all_red_count <= all_red_count + 1'b1;                // add one second to the counter and continue
            end
        end

        // IF the machine is NOT in an all-red state
        else all_red_count <= 2'd0;                                        // reset counter to 0
    end

    /*********************** GREEN LIGHT TIMER ***********************/
    
    // define the 30-second green light limit using 6 bits
    parameter GREEN_MAX = 6'd30;

    // define internal timer registers for each street (6 bits each)
    reg [5:0] blue_green_count;
    reg [5:0] purple_green_count;

    // define signals indicating when each green timer expires
    wire blue_green_timer_done;
    wire purple_green_timer_done;
    assign blue_green_timer_done = (current_state == BLUE_GREEN) && (blue_green_count >= GREEN_MAX);
    assign purple_green_timer_done = (current_state == PURPLE_GREEN) && (purple_green_count >= GREEN_MAX);

    // implement sequential green light timing logic for Blue Street (count by one-second intervals)
    always @(posedge clk or posedge reset) begin
        // IF reset has been activated
        if (reset) blue_green_count <= 6'd0;                          // reset counter to 0

        // IF Blue Street is currently in the green state
        else if (current_state == BLUE_GREEN) begin
            // IF one-second tick occurs
            if (one_second_tick) begin
                // IF count has NOT reached the 30-second limit
                if (blue_green_count < GREEN_MAX)
                    blue_green_count <= blue_green_count + 1'b1;      // add one second to the counter and continue
            end
        end

        // IF Blue Street is NOT in the green state
        else blue_green_count <= 6'd0;                                // reset counter to 0
    end

    // implement sequential green light timing logic for Purple Street (count by one-second intervals)
    always @(posedge clk or posedge reset) begin
        // IF reset has been activated
        if (reset) purple_green_count <= 6'd0;                        // reset counter to 0
        
        // IF Purple Street is currently in the green state
        else if (current_state == PURPLE_GREEN) begin
            // IF one-second tick occurs
            if (one_second_tick) begin
                // IF count has NOT reached the 30-second limit
                if (purple_green_count < GREEN_MAX)
                    purple_green_count <= purple_green_count + 1'b1;  // add one second to the counter and continue
            end
        end
        
        // IF Purple Street is NOT in the green state
        else purple_green_count <= 6'd0;                              // reset counter to 0
    end
    
    /***********************************************************************************************************/
    /*************************************** 4. SENSOR AND WAITING LOGIC ***************************************/
    /***********************************************************************************************************/
    
    /************************* SENSOR DETECTION *************************/
    
    // determine whether Blue Street has vehicle detection from either direction
    wire blue_vehicle_detected;
    assign blue_vehicle_detected = ~(blue_sensor_north & blue_sensor_south);
    
    // determine whether Purple Street has vehicle detection from either direction
    wire purple_vehicle_detected;
    assign purple_vehicle_detected = ~(purple_sensor_east & purple_sensor_west);

    // Hall sensors are active-low, so results must be inverted
    // DeMorgan's Law: (~A | ~B) = ~(A & B)
    // Verilog does not have a built-in NAND operator
    
    /************************* SENSOR RELEVANCE *************************/
    
    // define Blue Street waiting condition (vehicle detected while Purple Street is green)
    wire blue_waiting_condition;
    assign blue_waiting_condition = blue_vehicle_detected && (current_state == PURPLE_GREEN);

    // define Purple Street waiting condition (vehicle detected while Blue Street is green)
    wire purple_waiting_condition;
    assign purple_waiting_condition = purple_vehicle_detected && (current_state == BLUE_GREEN);

    /************************ BLUE WAITING TIMER ************************/
    
    // define the 10-second Blue waiting limit using 4 bits
    parameter BLUE_WAITING_MAX = 4'd10;

    // define internal blue waiting timer register (4-bit register)
    reg [3:0] blue_waiting_count;

    // implement sequential blue waiting timing logic (count by one-second intervals)
    always @(posedge clk or posedge reset) begin
        // IF reset has been activated
        if (reset) blue_waiting_count <= 4'd0;                          // reset counter to 0

        // IF the Blue Street waiting condition is active
        else if (blue_waiting_condition) begin
            // IF one-second tick occurs
            if (one_second_tick) begin
                // IF count has NOT reached the 10-second limit
                if (blue_waiting_count < BLUE_WAITING_MAX)
                    blue_waiting_count <= blue_waiting_count + 1'b1;    // add one second to the counter and continue
                
                // once the counter reaches 10 sec, it is not assigned a new value
                // therefore, it will remain unchanged until blue_waiting_condition is false
            end
        end

        // IF the Blue Street waiting condition has NOT been met
        else blue_waiting_count <= 4'd0;                                // reset counter to 0
    end
    
    /*********************** PURPLE WAITING TIMER ***********************/
    
    // define the 10-second Purple waiting limit using 4 bits
    parameter PURPLE_WAITING_MAX = 4'd10;

    // define internal Purple waiting timer register (4-bit register)
    reg [3:0] purple_waiting_count;

    // implement sequential Purple waiting timing logic (count by one-second intervals)
    always @(posedge clk or posedge reset) begin
        // IF reset has been activated
        if (reset) purple_waiting_count <= 4'd0;                          // reset counter to 0

        // IF the Purple Street waiting condition is active
        else if (purple_waiting_condition) begin
            // IF one-second tick occurs
            if (one_second_tick) begin
                // IF count has NOT reached the 10-second limit
                if (purple_waiting_count < PURPLE_WAITING_MAX)
                    purple_waiting_count <= purple_waiting_count + 1'b1;  // add one second to the counter and continue
                
                // once the counter reaches 10 sec, it is not assigned a new value
                // therefore, it will remain unchanged until purple_waiting_condition is false
            end
        end

        // IF the Purple Street waiting condition has NOT been met
        else purple_waiting_count <= 4'd0;                                // reset counter to 0
    end
    
    /*********************** CONTINUOUS DETECTION ***********************/
    
    // Maintain continuous Blue Street detection while Purple Street is GREEN.
    // Reset Blue waiting timer if the Blue waiting condition is interrupted.
    
    // Maintain continuous Purple Street detection while Blue Street is GREEN.
    // Reset Purple waiting timer if the Purple waiting condition is interrupted.

    /***********************************************************************************************************/
    /***************************************** 5. FSM NEXT-STATE LOGIC *****************************************/
    /***********************************************************************************************************/

    always @(*) begin
        // DEFAULT: remain in the current state if no transition occurs
        next_state = current_state;

        case (current_state)
            // ALL-RED: allow 2 seconds before Blue Street turns green
            ALL_RED_TO_BLUE: begin
                if (all_red_count >= ALL_RED_MAX)
                    next_state = BLUE_GREEN;
            end

            // BLUE GREEN: switch when Purple Street has waited 10 seconds
            // OR Blue Street's 30-second green limit expires
            BLUE_GREEN: begin
                if ((purple_waiting_count >= PURPLE_WAITING_MAX) || blue_green_timer_done)
                    next_state = BLUE_YELLOW;
            end

            // BLUE YELLOW: allow 3 seconds before ALL-RED
            BLUE_YELLOW: begin
                if (yellow_count >= YELLOW_MAX)
                    next_state = ALL_RED_TO_PURPLE;
            end
            
            // ALL-RED: allow 2 seconds before Purple Street turns green
            ALL_RED_TO_PURPLE: begin
                if (all_red_count >= ALL_RED_MAX)
                    next_state = PURPLE_GREEN;
            end

            // PURPLE GREEN: switch when Blue Street has waited 10 seconds
            // OR Purple Street's 30-second green limit expires
            PURPLE_GREEN: begin
                if ((blue_waiting_count >= BLUE_WAITING_MAX) || purple_green_timer_done)
                    next_state = PURPLE_YELLOW;
            end

            // PURPLE YELLOW: allow 3 seconds before ALL-RED
            PURPLE_YELLOW: begin
                if (yellow_count >= YELLOW_MAX)
                    next_state = ALL_RED_TO_BLUE;
            end

            // DEFAULT: start state is ALL_RED_TO_BLUE
            // much like C++/Java, Verilog requires a default case
            default: next_state = ALL_RED_TO_BLUE;
        endcase
    end

    // implement sequential logic that updates current_state on the positive clock edge
    always @(posedge clk or posedge reset) begin
        if (reset) current_state <= ALL_RED_TO_BLUE;
        else       current_state <= next_state;
    end

    /********************* ELAPSED SECONDS COUNTER *********************/

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            elapsed_seconds <= 6'd0;
            previous_state  <= ALL_RED_TO_BLUE;
        end
        else begin
            // Reset elapsed time when a new phase begins
            if (current_state != previous_state) begin
                elapsed_seconds <= 6'd0;
                previous_state  <= current_state;
            end

            // Increment once per second, stopping before overflow
            else if (one_second_tick && elapsed_seconds < 6'd59) begin
                elapsed_seconds <= elapsed_seconds + 1'b1;
            end
        end
    end

    /********************* DISPLAY REFRESH COUNTER *********************/

    always @(posedge clk or posedge reset) begin
        if (reset)
            refresh_counter <= 20'd0;
        else
            refresh_counter <= refresh_counter + 1'b1;
    end

    /********************* DISPLAY DIGIT SELECTION *********************/

    always @(*) begin
        // DEFAULT: all digits disabled
        an = 4'b1111;
        display_digit = 4'd0;

        case (refresh_counter[19:18])
            2'b00: begin
                an = 4'b1110;           // rightmost digit
                display_digit = elapsed_ones;
            end

            2'b01: begin
                an = 4'b1101;
                display_digit = elapsed_tens;
            end

            2'b10: begin
                an = 4'b1011;
                display_digit = 4'd0;
            end

            2'b11: begin
                an = 4'b0111;           // leftmost digit
                display_digit = 4'd0;
            end
        endcase
    end

    /***********************************************************************************************************/
    /****************************************** 6. FSM OUTPUT LOGIC ********************************************/
    /***********************************************************************************************************/

    // set traffic light outputs based on the current state
    always @(*) begin
        // DEFAULT: all outputs are off
        blue_green     = 1'b0;
        blue_yellow    = 1'b0;
        blue_red       = 1'b0;
        purple_green   = 1'b0;
        purple_yellow  = 1'b0;
        purple_red     = 1'b0;

        case (current_state)
            // ALL_RED_TO_BLUE: Blue Street = RED, Purple Street = RED
            ALL_RED_TO_BLUE: begin
                blue_red = 1'b1;
                purple_red = 1'b1;
            end

            // BLUE_GREEN: Blue Street = GREEN, Purple Street = RED
            BLUE_GREEN: begin
                blue_green = 1'b1;
                purple_red = 1'b1;
            end

            // BLUE_YELLOW: Blue Street = YELLOW, Purple Street = RED
            BLUE_YELLOW: begin
                blue_yellow = 1'b1;
                purple_red = 1'b1;
            end

            // ALL_RED_TO_PURPLE: Blue Street = RED, Purple Street = RED
            ALL_RED_TO_PURPLE: begin
                blue_red = 1'b1;
                purple_red = 1'b1;
            end

            // PURPLE_GREEN: Blue Street = RED, Purple Street = GREEN
            PURPLE_GREEN: begin
                blue_red = 1'b1;
                purple_green = 1'b1;
            end

            // PURPLE_YELLOW: Blue Street = RED, Purple Street = YELLOW
            PURPLE_YELLOW: begin
                blue_red = 1'b1;
                purple_yellow = 1'b1;
            end

            // DEFAULT: Blue Street = RED, Purple Street = RED
            default: begin
                blue_red = 1'b1;
                purple_red = 1'b1;
            end
        endcase
    end

    // set waiting indicator outputs based on the current state
    always @(*) begin
        // DEFAULT: both waiting indicators are off
        blue_waiting   = 1'b0;
        purple_waiting = 1'b0;

        // Blue Street waiting
        if (blue_waiting_condition) blue_waiting = 1'b1;

        // Purple Street waiting
        if (purple_waiting_condition) purple_waiting = 1'b1;
    end

    /********************* SEVEN-SEGMENT DECODER *********************/

    always @(*) begin
        dp = 1'b1;  // decimal point off
    
        case (display_digit)
            4'd0: seg = 7'b1000000;
            4'd1: seg = 7'b1111001;
            4'd2: seg = 7'b0100100;
            4'd3: seg = 7'b0110000;
            4'd4: seg = 7'b0011001;
            4'd5: seg = 7'b0010010;
            4'd6: seg = 7'b0000010;
            4'd7: seg = 7'b1111000;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end
    
endmodule
