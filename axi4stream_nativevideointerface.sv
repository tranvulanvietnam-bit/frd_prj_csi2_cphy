//   typedef struct packed {
//      logic                   pixel_mode; //1:MONO, 0: DUAL
//      logic [5:0]             data_id;
//      logic [15:0]            word_count;
//      logic [15:0]            frame_num;
//      logic [15:0]            line_num;
//      logic [39:0]            pixel;
//   } video_interface_t;

//   typedef struct packed {
//      logic        lof              ; // end of LAST frame
//      logic [15:0] vertical_porch   ; 
//      logic [15:0] horizontal_porch ;
//      logic        pixel_mode       ;      //1:MONO, 0: DUAL
//      logic [5:0]  data_id          ;
//      logic [15:0] word_count       ;
//      logic        sof              ;
//   } axi_tuser_t;

import pixel_pkg::*;   

module axis_to_native_video (
    input  logic             clk           ,
    input  logic             reset_n       ,

    input  logic [39:0]      s_axis_tdata  ,
    input  logic             s_axis_tvalid , 
    output logic             s_axis_tready ,
    input  axi_tuser_t       s_axis_tuser  , // TUSER[0]: SOF
    input  logic             s_axis_tlast  , // EOL

    output logic             hsync         ,
    output logic             vsync         ,
    output logic             vid_en        ,
    output video_interface_t native_data
);
    logic [39:0] beat_pixel;
    logic        format_supported;
    logic        in_handshake;
    
    logic [15:0] v_porch_cnt, h_porch_cnt; 
    logic [15:0] total_beats_per_line, active_beats_per_line;
    
    // FSM
   typedef enum logic [2:0] {
       WAIT_SOF     ,
       WAIT_VB_PORCH,
       WAIT_HB_PORCH,
       WAIT_HF_PORCH,
       WAIT_VF_PORCH,
       ACCEPT_BEAT  ,
       STOP_TX      
   } state_t;
   state_t state, next_state;
    
 //---------------------------------------------------------------------
 // Vertical Blanking Calculation
 //---------------------------------------------------------------------
    // vertical blanking for active pixel part
    always_comb begin
       active_beats_per_line = '0;
       case ({s_axis_tuser.pixel_mode, s_axis_tuser.data_id})
          {1'b1, DATATYPE_IS_RAW20}: begin
             active_beats_per_line = (s_axis_tuser.word_count / 5) * 2;
          end
          {1'b0, DATATYPE_IS_RAW20}: begin
             active_beats_per_line = s_axis_tuser.word_count / 5;
          end
          {1'b1, DATATYPE_IS_RGB565}: begin
             active_beats_per_line = s_axis_tuser.word_count / 2;
          end
          {1'b0, DATATYPE_IS_RGB565}: begin
             active_beats_per_line = s_axis_tuser.word_count / 4;
          end
       endcase
    end
    
    assign total_beats_per_line = 
       s_axis_tuser.horizontal_porch * 2 + active_beats_per_line;
    
//---------------------------------------------------------------------    
// HANDSHAKE to AXI4-stream Control    
//---------------------------------------------------------------------
    assign s_axis_tready = reset_n && (state == ACCEPT_BEAT);
    
    assign in_handshake = s_axis_tvalid && s_axis_tready;

//------------------------------------------------------------\\
// next_state 
//------------------------------------------------------------
always_comb begin
   next_state = state;
   case (state)
   WAIT_SOF: begin // v_p_cnt <= Vertical Back Porch
      if (s_axis_tuser.lof) begin // priority lof over sof
         next_state = STOP_TX;
      end else if (s_axis_tuser.sof) begin
         next_state = WAIT_VB_PORCH;
      end
   end
   WAIT_VB_PORCH: begin 
      if (v_porch_cnt == 16'b1) begin
         next_state = WAIT_HB_PORCH;
      end
   end
   // if nxt_state = wait_h_p: h_p_cnt <= tuser.h_p
   WAIT_HB_PORCH: begin
      if (h_porch_cnt == 16'b1) begin
         next_state = ACCEPT_BEAT;
      end
   end
   ACCEPT_BEAT: begin
      if (s_axis_tvalid & s_axis_tready & s_axis_tlast) begin
         next_state = WAIT_HF_PORCH;
      end
   end
   WAIT_HF_PORCH: begin
      if (h_porch_cnt == 16'b1) begin
         if (s_axis_tuser.sof || s_axis_tuser.lof )
            next_state = WAIT_VF_PORCH;
         else 
            next_state = WAIT_HB_PORCH;
      end
   end
   WAIT_VF_PORCH: begin 
      if (v_porch_cnt == 16'b1) begin
         next_state = WAIT_SOF;
      end
   end
   STOP_TX: begin
      next_state = STOP_TX;
   end
   default: begin
      next_state = WAIT_SOF;
   end
   endcase
end

//--------------------------------------------------------------------------------
// configure beat_pixel
//--------------------------------------------------------------------------------
    always_comb begin
        format_supported = 1'b1;

        case ({s_axis_tuser.data_id, s_axis_tuser.pixel_mode})
            {DATATYPE_IS_RGB565, 1'b1}: beat_pixel = {24'b0, s_axis_tdata[15:0]};
            {DATATYPE_IS_RGB565, 1'b0}: beat_pixel = { 8'b0, s_axis_tdata[31:0]};
            {DATATYPE_IS_RAW20,  1'b1}: beat_pixel = {20'b0, s_axis_tdata[19:0]};
            {DATATYPE_IS_RAW20,  1'b0}: beat_pixel = s_axis_tdata;
            default: begin
                beat_pixel       = '0;
                format_supported = 1'b0;
            end
        endcase
    end

//--------------------------------------------------------------------------------
// state change 
//--------------------------------------------------------------------------------
always_ff @(posedge clk or negedge reset_n) begin
   if (!reset_n) begin
      state <= WAIT_SOF;
   end else begin
      state <= next_state;
   end
end

//--------------------------------------------------------------------------------
// config vertical and horizontal counter
//--------------------------------------------------------------------------------
always_ff @(posedge clk or negedge reset_n) begin
   if (!reset_n) begin
      v_porch_cnt <= '0;
      h_porch_cnt <= '0;
   end else begin
      if (next_state != state) begin
         case (next_state)
            WAIT_VB_PORCH: 
               v_porch_cnt <= s_axis_tuser.vertical_porch * total_beats_per_line;
            WAIT_VF_PORCH: 
               v_porch_cnt <= s_axis_tuser.vertical_porch * total_beats_per_line;
            WAIT_HF_PORCH: 
               h_porch_cnt <= s_axis_tuser.horizontal_porch;
            WAIT_HB_PORCH: 
               h_porch_cnt <= s_axis_tuser.horizontal_porch;
         default: begin
            v_porch_cnt <= '0;
            h_porch_cnt <= '0;
         end
         endcase
      end else begin
         if (state == WAIT_VB_PORCH || state == WAIT_VF_PORCH)
             v_porch_cnt <= v_porch_cnt - 16'd1;

         if (state == WAIT_HB_PORCH || state == WAIT_HF_PORCH)
             h_porch_cnt <= h_porch_cnt - 16'd1;
      end
   end
end

//--------------------------------------------------------------------------------
// output hsync, vsync
//--------------------------------------------------------------------------------
   always_ff @(posedge clk or negedge reset_n) begin
      if (!reset_n) begin
         vsync <= 1'b0;
         hsync <= 1'b0;
      end else begin
         vsync <= ((state == WAIT_SOF) && (s_axis_tuser.sof || s_axis_tuser.lof));
         
         hsync <= ((next_state != state) && 
                  ((next_state == WAIT_HB_PORCH) ||
                   (next_state == WAIT_VF_PORCH)));
      end
   end

//--------------------------------------------------------------------------------
// native_data.pixel & vid_en
//--------------------------------------------------------------------------------
assign vid_en                 =(in_handshake) && 
                               (state == ACCEPT_BEAT) &&
                               format_supported;

// ONLY UPDATE SIDEBAND ON vsync
always_ff @(posedge clk or negedge reset_n) begin
   if (!reset_n) begin
      native_data.data_id    <= '0;
      native_data.word_count <= '0; 
      native_data.pixel_mode <= '0; 
      native_data.frame_num  <= '0; 
   end else begin
      if ((state == WAIT_SOF) && (s_axis_tuser.sof || s_axis_tuser.lof)) begin
         native_data.data_id    <= s_axis_tuser.data_id   ;
         native_data.word_count <= s_axis_tuser.word_count;
         native_data.pixel_mode <= s_axis_tuser.pixel_mode;
         native_data.frame_num  <= s_axis_tuser.frame_num ;
                
      end 
   end
end
assign native_data.line_num = s_axis_tuser.line_num  ; 
assign native_data.pixel    = beat_pixel; 

endmodule