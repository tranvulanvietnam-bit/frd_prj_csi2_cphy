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

module top_layer_pixel2application #(
   parameter int unsigned CDC_FIFO_DEPTH = 32'd8
) (
   input  logic        pxl_clk       ,
   input  logic        async_rst_n   ,
   input  logic        app_clk       ,

   input  logic [39:0] s_axis_tdata  ,                   
   input  logic        s_axis_tvalid ,                   
   output logic        s_axis_tready ,                   
   input  axi_tuser_t  s_axis_tuser  , // TUSER[0]: SOF  
   input  logic        s_axis_tlast  , // EOL    
         
   output fifo2dld_t   out_data      ,
   output logic        out_valid     ,
   input  logic        out_ready   
);
    
payload_sb_t                 pixel2cdc_data        ;  
logic                        pixel2cdc_valid       ;

payload_sb_t                 cdc2application_data  ;   
logic                        cdc2application_valid ;
logic                        cdc2application_ready ;
    
logic                        sync_pxl_rst_n ;
logic                        sync_app_rst_n ;
    
logic                        cdc_full  ;
logic                        cdc_empty ;    
    
logic                        vsync       ;
logic                        hsync       ;
logic                        vid_en      ;
video_interface_t            native_data ;    
    
rdc_ff u_rdc_ff( 
  .pxl_clk        (pxl_clk        ),
  .app_clk        (app_clk        ), 
  .async_rst_n    (async_rst_n    ), 
                
  .sync_pxl_rst_n (sync_pxl_rst_n ),  
  .sync_app_rst_n (sync_app_rst_n )
);    
    
axis_to_native_video u_axi2native (
  .clk            (pxl_clk        ),
  .reset_n        (sync_pxl_rst_n ),
 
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
  .rst_n     (sync_pxl_rst_n  ),
                              
  .in_vsync  (vsync           ),
  .in_hsync  (hsync           ),
  .in_vid_en (vid_en          ),
                              
  .in_data   (native_data     ),
                       
  .out_data  (pixel2cdc_data  ),
  .out_valid (pixel2cdc_valid )
);    
    
cdc_fifo_top #(
  .FIFO_DEPTH (CDC_FIFO_DEPTH)
) u_cdc_fifo ( 
  .wr_clk    (pxl_clk               ),
  .wr_rst_n  (sync_pxl_rst_n        ),
  
  .rd_clk    (app_clk               ),
  .rd_rst_n  (sync_app_rst_n        ),
 
  .in_data   (pixel2cdc_data        ),
  .in_valid  (pixel2cdc_valid       ),
  .full      (cdc_full),
  
  .out_data  (cdc2application_data  ),
  .out_valid (cdc2application_valid ),
  .out_ready (cdc2application_ready ),
  .empty     (cdc_empty             )
);

application_layer u_application_layer (
  .clk       (app_clk               ),  
  .rst_n     (sync_app_rst_n        ),  
  
  .in_data   (cdc2application_data  ), 
  .in_valid  (cdc2application_valid ), 
  .in_ready  (cdc2application_ready ), 
  
  .out_data  (out_data              ),
  .out_valid (out_valid             ),
  .out_ready (out_ready             ) 
);
    
endmodule
