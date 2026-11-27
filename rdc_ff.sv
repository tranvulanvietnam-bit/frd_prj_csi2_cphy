`timescale 1ns / 1ps

module rdc_ff(
   input logic pxl_clk          ,
   input logic app_clk          ,
   input logic async_rst_n      ,
   
   output logic sync_pxl_rst_n  ,
   output logic sync_app_rst_n  
);  
    
reset_sync u_pxl_layer_rst_n (
  .clk         (pxl_clk       ),
  .async_rst_n (async_rst_n   ),
            
  .sync_rst_n  (sync_pxl_rst_n)
);

reset_sync u_app_layer_rst_n (
  .clk         (app_clk       ),
  .async_rst_n (async_rst_n   ),
                                
  .sync_rst_n  (sync_app_rst_n) 
);

    
endmodule

module reset_sync (
   input  logic clk         , 
   input  logic async_rst_n ,
   
   output logic sync_rst_n
);

    logic ff1, ff2;

    always_ff @(posedge clk or negedge async_rst_n) begin
        if (!async_rst_n) begin
            ff1 <= 1'b0;
            ff2 <= 1'b0;
        end else begin
            ff1 <= 1'b1;
            ff2 <= ff1 ;
        end
    end
    
assign sync_rst_n = ff2;

endmodule

