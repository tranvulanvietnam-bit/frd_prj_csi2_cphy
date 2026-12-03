`timescale 1ns / 1ps 

import pixel_pkg::*;

module output_pack(
   input              clk                  ,
   input              rst_n                ,
 
   input payload_sb_t in_data              ,
   input payload_sb_t mem                  ,
  
   input logic [3:0]  payload_last_nbytes  ,

   input logic        extra_tx             ,
   input logic        is_spkt_sof          ,
   input logic        first_frame_sof      ,

   input logic [15:0] crc_sp_lph_result    ,
   input logic [15:0] crc_lp_payload_result,
 
   output fifo2dld_t  out_data
);
   logic [15:0] frame_end_num;
   logic last_14_or_15;
   
   // 14 = 4'b_111_0
   // 15 = 4'b_111_1
   // compare [3:1] wth 111 => last_nbyte is 14 or 15, 
   // continue compare [0] to know 14 or 15
   assign last_14_or_15 = &payload_last_nbytes[3:1];
       
   // vsync, assign frame num for frame end or start 
   assign frame_end_num = (extra_tx)? 
                          mem.frame_num[15:0] - 1'b1 :
                          mem.frame_num[15:0];
                          
//-------------------------------------------------------
// OUT data assignment                        
//-------------------------------------------------------
   always_ff @(posedge clk or negedge rst_n) begin
      if (!rst_n) begin
         out_data <= '0;
   end else   
      case (mem.payload_id) 
      BEAT_SHORT: begin
         out_data.payload_id <= BEAT_SHORT;
         out_data.nbytes     <= 5'd6;
         
         if (is_spkt_sof | first_frame_sof) begin
            out_data.pixel <= 128'({      
               RES, vc[1:0], SP_DT_FS,   
               mem.frame_num[15:0],  
               crc_sp_lph_result[15:0]});
         end else begin               // 
            out_data.pixel <= 128'({
               RES, vc[1:0], SP_DT_FE, 
               frame_end_num[15:0],
               crc_sp_lph_result[15:0]});
         end
      end
      BEAT_LONG: begin
         out_data.payload_id <= BEAT_LONG;
         out_data.nbytes     <= 5'd6;
         out_data.pixel      <= 128'({
            RES, vc[1:0], mem.data_id[5:0], 
            mem.word_count[15:0],
            crc_sp_lph_result[15:0],
            mem.pixel[63:0]}); 
      end
      BEAT_BODY: begin
         out_data.payload_id <= BEAT_BODY;
         out_data.nbytes     <= 5'd16;
         out_data.pixel      <= mem.pixel;
      end
      BEAT_LAST: begin
         if (last_14_or_15) begin
            if (payload_last_nbytes[0]) begin // payload_last_nbytes == 4'd15
               if (extra_tx) begin
                  out_data.payload_id <= BEAT_LAST;
                  out_data.nbytes     <= 5'd1;
                  out_data.pixel      <= 128'(crc_lp_payload_result[15:8]);
               end else begin
                  out_data.payload_id <= BEAT_BODY;
                  out_data.nbytes     <= 5'd16;
                  out_data.pixel      <= {
                     crc_lp_payload_result[7:0],
                     mem.pixel[119:0]};
               end
            end else begin // payload_last_nbytes == 4'd14
               out_data.payload_id <= BEAT_LAST;
               out_data.nbytes     <= 5'd16;
               out_data.pixel      <= {
                  crc_lp_payload_result[15:0],
                  mem.pixel[111:0]};
            end
         end else begin // if (!last_14_or_15)
            out_data.payload_id <= BEAT_LAST;
            out_data.nbytes     <= 
               {1'b0, (payload_last_nbytes[3:0] + 4'd2)};
            // payload_last_nbytes[3:0], 3'b000 == payload_last_nbytes * 8
            out_data.pixel      <= 
               mem.pixel |
               (128'(crc_lp_payload_result) 
               << {payload_last_nbytes[3:0], 3'b000});
         end
      end
      endcase
   end
                     
endmodule











//`timescale 1ns / 1ps 

//import pixel_pkg::*;

//module output_pack(
//   input payload_sb_t in_data,
//   input payload_sb_t mem,
  
//   input logic [3:0]  payload_last_nbytes,

//   input logic        extra_tx,
//   input logic        is_spkt_sof,
//   input logic        first_frame_sof,

//   input logic [15:0] crc_sp_lph_result,
//   input logic [15:0] crc_lp_payload_result,
 
//   output fifo2dld_t  out_data
//);
//   logic [15:0] frame_end_num;
//   logic last_14_or_15;
   
//   // 14 = 4'b_111_0
//   // 15 = 4'b_111_1
//   // compare [3:1] wth 111 => last_nbyte is 14 or 15, 
//   // continue compare [0] to know 14 or 15
//   assign last_14_or_15 = &payload_last_nbytes[3:1];
       
//   // vsync, assign frame num for frame end or start 
//   assign frame_end_num = (extra_tx)? 
//                          mem.frame_num[15:0] - 1'b1 :
//                          mem.frame_num[15:0];
                          
////-------------------------------------------------------
//// OUT data assignment                        
////-------------------------------------------------------
//   always_comb begin
//      out_data = '0;
   
//      case (mem.payload_id) 
//      BEAT_SHORT: begin
//         out_data.payload_id = BEAT_SHORT;
//         out_data.nbytes     = 5'd6;
         
//         if (is_spkt_sof | first_frame_sof) begin
//            out_data.pixel = 128'({      
//               RES, vc[1:0], SP_DT_FS,   
//               mem.frame_num[15:0],  
//               crc_sp_lph_result[15:0]});
//         end else begin               // 
//            out_data.pixel = 128'({
//               RES, vc[1:0], SP_DT_FE, 
//               frame_end_num[15:0],
//               crc_sp_lph_result[15:0]});
//         end
//      end
//      BEAT_LONG: begin
//         out_data.payload_id = BEAT_LONG;
//         out_data.nbytes     = 5'd6;
//         out_data.pixel      = 128'({
//            RES, vc[1:0], mem.data_id[5:0], 
//            mem.word_count[15:0],
//            crc_sp_lph_result[15:0],
//            mem.pixel[63:0]}); 
//      end
//      BEAT_BODY: begin
//         out_data.payload_id = BEAT_BODY;
//         out_data.nbytes     = 5'd16;
//         out_data.pixel      = mem.pixel;
//      end
//      BEAT_LAST: begin
//         if (last_14_or_15) begin
//            if (payload_last_nbytes[0]) begin // payload_last_nbytes == 4'd15
//               if (extra_tx) begin
//                  out_data.payload_id = BEAT_BODY;
//                  out_data.nbytes     = 5'd16;
//                  out_data.pixel      = {
//                     crc_lp_payload_result[7:0],
//                     mem.pixel[119:0]};
//               end else begin
//                  out_data.payload_id = BEAT_LAST;
//                  out_data.nbytes     = 5'd1;
//                  out_data.pixel      = 128'(crc_lp_payload_result[15:8]);
//               end
//            end else begin // payload_last_nbytes == 4'd14
//               out_data.payload_id = BEAT_LAST;
//               out_data.nbytes     = 5'd16;
//               out_data.pixel      = {
//                  crc_lp_payload_result[15:0],
//                  mem.pixel[111:0]};
//            end
//         end else begin
//            out_data.payload_id = BEAT_LAST;
//            out_data.nbytes     = 
//               {1'b0, (payload_last_nbytes[3:0] + 4'd2)};
//            // payload_last_nbytes[3:0], 3'b000 == payload_last_nbytes * 8
//            out_data.pixel      = 
//               mem.pixel |
//               (128'(crc_lp_payload_result) 
//               << {payload_last_nbytes[3:0], 3'b000});
//         end
//      end
//      endcase
//   end
                     
//endmodule
