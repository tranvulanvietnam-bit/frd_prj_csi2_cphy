//////////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps

//module axis_to_native_video (
//    input  logic             clk           ,
//    input  logic             reset_n       ,

//    input  logic [39:0]      s_axis_tdata  ,
//    input  logic             s_axis_tvalid ,
//    output logic             s_axis_tready ,
//    input  axi_tuser_t       s_axis_tuser  , // TUSER[0]: SOF
//    input  logic             s_axis_tlast  , // EOL

//    output logic             hsync         ,
//    output logic             vsync         ,
//    output logic             vid_en        ,
//    output video_interface_t native_data
//);

import pixel_pkg::*;

module top_layer_pxl2app_no_cdc (
   input  logic        pxl_clk       ,
   input  logic        async_rst_n   ,

   input  logic [39:0] s_axis_tdata  ,                   
   input  logic        s_axis_tvalid ,                   
   output logic        s_axis_tready ,                   
   input  axi_tuser_t  s_axis_tuser  , // TUSER[0]: SOF  
   input  logic        s_axis_tlast  , // EOL    
         
   output fifo2dld_t   out_data      ,
   output logic        out_valid     ,
   input  logic        out_ready   
);
    
payload_sb_t                 pixel2app_data  ;  
logic                        pixel2app_valid ;
  
logic                        sync_rst_n      ;
    
logic                        vsync           ;
logic                        hsync           ;
logic                        vid_en          ;
video_interface_t            native_data     ;    
    
reset_sync u_rdc_ff( 
  .clk         (pxl_clk     ),
  .async_rst_n (async_rst_n ), 
               
  .sync_rst_n  (sync_rst_n  )  
);    
    
axis_to_native_video u_axi2native (
  .clk            (pxl_clk        ),
  .reset_n        (sync_rst_n     ),
 
  .s_axis_tdata   (s_axis_tdata   ),
  .s_axis_tvalid  (s_axis_tvalid  ),
  .s_axis_tready  (s_axis_tready  ),
  .s_axis_tuser   (s_axis_tuser   ),
  .s_axis_tlast   (s_axis_tlast   ),
  
  .hsync          (hsync          ),
  .vsync          (vsync          ),
  .vid_en         (vid_en         ),
  .native_data    (native_data    )
);    
    
pixel_layer u_pixel_layer (
  .clk       (pxl_clk         ),
  .rst_n     (sync_rst_n      ),
                              
  .in_vsync  (vsync           ),
  .in_hsync  (hsync           ),
  .in_vid_en (vid_en          ),
                              
  .in_data   (native_data     ),
                       
  .out_data  (pixel2app_data  ),
  .out_valid (pixel2app_valid )
);    
    


application_layer u_application_layer (
  .clk       (pxl_clk               ),  
  .rst_n     (sync_rst_n            ),  
  
  .in_data   (pixel2app_data        ), 
  .in_valid  (pixel2app_valid       ), 
  .in_ready  (                      ), 
  
  .out_data  (out_data              ),
  .out_valid (out_valid             ),
  .out_ready (out_ready             ) 
);

    
endmodule

