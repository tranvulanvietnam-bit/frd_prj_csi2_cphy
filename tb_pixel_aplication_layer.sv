`timescale 1ns/1ps

module tb_top_layer_pixel2application;
    import pixel_pkg::*;

    parameter int FRAMES          = 2;
    parameter int ACTIVE_LINES    = 10;
    parameter int PIXELS_PER_LINE = 200;

    // DATA_TYPE: 6'h22 = RGB565, 6'h2F = RAW20.
    // MONO_MODE: 1 = one pixel per beat, 0 = two pixels per beat.
    parameter logic [5:0] DATA_TYPE = DATATYPE_IS_RAW20;
    parameter bit MONO_MODE = 1'b0;

    parameter logic [15:0] V_PORCH = 16'd2;
    parameter logic [15:0] H_PORCH = 16'd3;

    longint unsigned axis_timeout_cycles;

    bit pxl_clk, app_clk;
    logic async_rst_n = 1'b0;
    wire sync_pxl_rst_n = dut.sync_pxl_rst_n;
    wire sync_app_rst_n = dut.sync_app_rst_n;

    axi_tuser_t s_axis_tuser;
    logic [39:0] s_axis_tdata;
    logic s_axis_tlast, s_axis_tvalid, s_axis_tready;
    logic axis_line_open;

    fifo2dld_t out_data;
    logic out_valid;
    wire out_ready = 1'b1;

    always #5  pxl_clk = ~pxl_clk;
    always #15 app_clk = ~app_clk;

    top_layer_pixel2application dut (
        .pxl_clk        (pxl_clk),
        .async_rst_n    (async_rst_n),
        .app_clk        (app_clk),
        .s_axis_tdata   (s_axis_tdata),
        .s_axis_tvalid  (s_axis_tvalid),
        .s_axis_tready  (s_axis_tready),
        .s_axis_tuser   (s_axis_tuser),
        .s_axis_tlast   (s_axis_tlast),
        .out_data       (out_data),
        .out_valid      (out_valid),
        .out_ready      (out_ready)
    );

    // Pixel packing and accumulator.
    wire hsync_rise = dut.u_pixel_layer.hsync_rise;
    wire vsync_rise = dut.u_pixel_layer.vsync_rise;
    wire video_interface_t packed_data =
        dut.u_pixel_layer.u_input_packing.out_data;
    wire packed_valid = dut.u_pixel_layer.u_input_packing.out_valid;
    wire [7:0] accum_bit_count =
        dut.u_pixel_layer.u_pxl_accumulator_128bits.bit_count;
    wire payload_sb_t pixel2cdc_data = dut.pixel2cdc_data;
    wire pixel2cdc_valid = dut.pixel2cdc_valid;

    // CDC FIFO.
    wire cdc_full = dut.cdc_full;
    wire cdc_empty = dut.cdc_empty;
    wire cdc_push = dut.u_cdc_fifo.wr_push;
    wire cdc_pop = dut.u_cdc_fifo.rd_pop;
    wire [3:0] cdc_wr_ptr = dut.u_cdc_fifo.wr_bin;
    wire [3:0] cdc_rd_ptr = dut.u_cdc_fifo.rd_bin;
    wire payload_sb_t cdc2app_data = dut.cdc2application_data;
    wire cdc2app_valid = dut.cdc2application_valid;
    wire cdc2app_ready = dut.cdc2application_ready;

    // Application register and CRC.
    wire payload_sb_t decode2crc_data = dut.u_application_layer.decode2crc_data;
    wire decode2crc_valid = dut.u_application_layer.decode2crc_valid;
    wire decode2crc_ready = dut.u_application_layer.decode2crc_ready;
    wire payload_sb_t crc_mem = dut.u_application_layer.u_crc.mem;
    wire extra_tx = dut.u_application_layer.u_crc.u_extra_beat_ctrl.extra_tx;
    wire first_frame_sof =
        dut.u_application_layer.u_crc.u_extra_beat_ctrl.first_frame_sof;
    wire is_spkt_sof =
        dut.u_application_layer.u_crc.u_extra_beat_ctrl.is_spkt_sof;
    wire [5:0] last_nbytes = dut.u_application_layer.u_crc.payload_last_nbytes;
    wire [15:0] header_crc = dut.u_application_layer.u_crc.crc_sp_lph_result;
    wire [15:0] payload_crc = dut.u_application_layer.u_crc.crc_lp_payload_result;

    function automatic logic [19:0] raw20_test_pixel(
        input int unsigned pixel_index
    );
        logic [7:0] b0, b1, b2, b3, b4;

        // Expected payload bytes for this pixel pair.
        b0 = 8'(5 * (pixel_index / 2));
        b1 = b0 + 8'd1;
        b2 = b0 + 8'd2;
        b3 = b0 + 8'd3;
        b4 = b0 + 8'd4;

        if (pixel_index[0] == 1'b0)
            return {b0, b4[7:6], b1, b4[5:4]};

        return {b2, b4[3:2], b3, b4[1:0]};
    endfunction

    always @(posedge pxl_clk or negedge sync_pxl_rst_n) begin
        if (!sync_pxl_rst_n) begin
            axis_line_open <= 1'b0;
        end else begin
            if (axis_line_open && (s_axis_tready === 1'b1))
                assert (s_axis_tvalid === 1'b1)
                    else $fatal(1, "Mid-line gap: TREADY=1, TVALID=0");

            if (s_axis_tvalid && s_axis_tready)
                axis_line_open <= !s_axis_tlast;
        end
    end

    task automatic send_axis_beat(
        input logic [39:0] data,
        input axi_tuser_t user_fields,
        input bit eol
    );
        begin : wait_for_axis
            @(negedge pxl_clk);
            s_axis_tuser  = user_fields;
            s_axis_tdata  = data;
            s_axis_tlast  = eol;
            s_axis_tvalid = 1'b1;

            repeat (axis_timeout_cycles) begin
                @(posedge pxl_clk);
                if (s_axis_tvalid && (s_axis_tready === 1'b1))
                    disable wait_for_axis;
            end

            $fatal(1, "AXI timeout: data=%h SOF=%b TLAST=%b", data, user_fields.sof, eol);
        end
    endtask

    task automatic active_line(input axi_tuser_t frame_user, input int line_index);
        axi_tuser_t beat_user;
        int pixels_per_beat;
        int unsigned line_base;
        logic [39:0] data;

        beat_user = frame_user;
        pixels_per_beat = frame_user.pixel_mode ? 1 : 2;
        line_base = (int'(frame_user.frame_num) << 15) + (line_index << 8);

        for (int i = 0; i < PIXELS_PER_LINE; i += pixels_per_beat) begin
            data = '0;

            case (frame_user.data_id)
                DATATYPE_IS_RAW20: begin
                    data[19:0] = raw20_test_pixel(i);
                    if (!frame_user.pixel_mode)
                        data[39:20] = raw20_test_pixel(i + 1);
                end

                DATATYPE_IS_RGB565: begin
                    data[15:0] = 16'(line_base + i);
                    if (!frame_user.pixel_mode)
                        data[31:16] = 16'(line_base + i + 1);
                end

                default: $fatal(1, "Unsupported data_id %h", frame_user.data_id);
            endcase

            beat_user.sof = (line_index == 0) && (i == 0);
            send_axis_beat(
                data,
                beat_user,
                (i + pixels_per_beat == PIXELS_PER_LINE)
            );
        end
    endtask

    task automatic close_last_frame();
        // Called just after the final TLAST handshake. Keep its metadata for FE.
        @(negedge pxl_clk);
        s_axis_tvalid     = 1'b0;
        s_axis_tlast      = 1'b0;
        s_axis_tdata      = '0;
        s_axis_tuser.sof  = 1'b0;
        s_axis_tuser.lof  = 1'b1;

        // Wait for the converter to finish both front porches and assert VSYNC.
        repeat (axis_timeout_cycles) begin
            @(negedge pxl_clk);
            if (dut.vsync === 1'b1)
                return;
        end
        $fatal(1, "Timeout waiting for final VSYNC after LOF");
    endtask

    typedef struct packed {
        logic [1:0] id;
        logic [5:0] dt;
        logic [15:0] frame_num;
    } expected_t;

    expected_t expected[$];
    int errors = 0;
    int observed = 0;

    payload_sb_t fifo_expected[$];
    payload_sb_t prior_cdc_data;
    bit          prior_cdc_valid;

    always @(posedge pxl_clk) begin
        if (sync_pxl_rst_n && pixel2cdc_valid) begin
            if (cdc_push !== 1'b1) begin
                $error("%0t Pixel beat was not written. full=%b", $time, cdc_full);
                errors++;
            end else begin
                fifo_expected.push_back(pixel2cdc_data);
            end
        end
    end

    always @(posedge app_clk) begin : check_internal_transfers
        payload_sb_t written;

        if (!sync_app_rst_n) begin
            prior_cdc_valid = 1'b0;
        end else begin
            // Compare the registered FIFO word at the application handshake.
            if (cdc2app_valid && cdc2app_ready) begin
                if (fifo_expected.size() == 0) begin
                    $error("%0t CDC read without a matching write", $time);
                    errors++;
                end else begin
                    written = fifo_expected.pop_front();
                    if (cdc2app_data !== written) begin
                        $error("%0t CDC data mismatch. expected=%h actual=%h",
                               $time, written, cdc2app_data);
                        errors++;
                    end
                end
            end

            // Sample before NBA updates. u_decode delays the transfer by one edge.
            if ((decode2crc_valid !== prior_cdc_valid) ||
                (prior_cdc_valid && decode2crc_data !== prior_cdc_data)) begin
                $error("%0t CDC-to-CRC mismatch. expected_valid=%b actual_valid=%b expected=%h actual=%h",
                       $time, prior_cdc_valid, decode2crc_valid,
                       prior_cdc_data, decode2crc_data);
                errors++;
            end

            if (cdc2app_ready && cdc2app_valid) begin
                prior_cdc_valid = 1'b1;
                prior_cdc_data = cdc2app_data;
            end else if (decode2crc_ready) begin
                prior_cdc_valid = 1'b0;
            end
        end
    end

    task automatic expect_beat(
        input logic [1:0] id,
        input logic [5:0] dt,
        input int frame_num
    );
        expected_t item;
        item = {id, dt, 16'(frame_num)};
        expected.push_back(item);
    endtask

    always @(posedge app_clk) begin : check_output
        expected_t item;

        if (sync_app_rst_n && out_valid && out_ready) begin
            observed++;

            if (expected.size() == 0) begin
                errors++;
                $display("%0t Unexpected trailing output: %h", $time, out_data);
            end else begin
                item = expected[0];
                if ((out_data.payload_id !== item.id) ||
                    ((item.id == BEAT_SHORT) &&
                     ({out_data.pixel[37:32], out_data.pixel[31:16]} !==
                      {item.dt, item.frame_num}))) begin
                    errors++;
                    $display("%0t Beat %0d: expected id=%0d dt=%h frame=%0d, got id=%0d pixel=%h",
                             $time, observed, item.id, item.dt, item.frame_num,
                             out_data.payload_id, out_data.pixel);
                end else begin
                    item = expected.pop_front();
                end
            end
        end
    end

    task automatic send_frames(
        input int frame_num, line_num,
        input bit pixel_mode,
        input logic [5:0] data_id
    );
        axi_tuser_t frame_user;
        longint wc;
        int active_beats, body_beats;
        bit crc_spills;

        wc = longint'(PIXELS_PER_LINE) * ((data_id == DATATYPE_IS_RAW20) ? 20 : 16) / 8;
        active_beats = pixel_mode ? PIXELS_PER_LINE : PIXELS_PER_LINE / 2;
        body_beats = int'((wc - 8) / 16);
        crc_spills = ((wc - 8) % 16 == 15);

        if (V_PORCH == 0 || H_PORCH == 0)
            $fatal(1, "V_PORCH and H_PORCH must be nonzero");

        if (data_id !== DATATYPE_IS_RAW20 && data_id !== DATATYPE_IS_RGB565)
            $fatal(1, "Unsupported data_id %h", data_id);

        if (PIXELS_PER_LINE <= 0 || PIXELS_PER_LINE % 2 != 0)
            $fatal(1, "PIXELS_PER_LINE must be positive and even");

        if (wc < 8 || wc > 65535)
            $fatal(1, "Line must fit the 8-byte HDR prefix and 16-bit word_count");

        if (frame_num < 1 || frame_num > 65535 ||
            line_num < 1 || line_num > 65535)
            $fatal(1, "Frame and line counts must fit the 16-bit metadata");

        $display("Video config: format=%s mode=%s pixels_per_line=%0d word_count=%0d",
                 (data_id == DATATYPE_IS_RAW20) ? "RAW20" : "RGB565",
                 pixel_mode ? "MONO" : "DUAL", PIXELS_PER_LINE, wc);

        for (int frame = 0; frame < frame_num; frame++) begin
            expect_beat(BEAT_SHORT, SP_DT_FS, frame);

            repeat (line_num) begin
                expect_beat(BEAT_LONG, 6'd0, frame);
                repeat (body_beats)
                    expect_beat(BEAT_BODY, 6'd0, frame);
                if (crc_spills)
                    expect_beat(BEAT_BODY, 6'd0, frame);
                expect_beat(BEAT_LAST, 6'd0, frame);
            end

            expect_beat(BEAT_SHORT, SP_DT_FE, frame);
        end

        // A held SOF can span both the prior front and the new back porch.
        axis_timeout_cycles = 2 * (longint'(V_PORCH) * (2 * int'(H_PORCH) + active_beats)
                                   + int'(H_PORCH)) + 16;

        frame_user = '0;
        frame_user.vertical_porch   = V_PORCH;
        frame_user.horizontal_porch = H_PORCH;
        frame_user.pixel_mode       = pixel_mode;
        frame_user.data_id          = data_id;
        frame_user.word_count       = 16'(wc);
        frame_user.line_num         = 16'(line_num); // Total active lines per frame.

        for (int f = 0; f < frame_num; f++) begin
            frame_user.frame_num = 16'(f);
            for (int l = 0; l < line_num; l++)
                active_line(frame_user, l);
        end
        close_last_frame();
    endtask

    initial begin
//        if ($test$plusargs("VCD")) begin
//            $dumpfile("tb_top_layer_pixel2application.vcd");
//            $dumpvars(0, tb_top_layer_pixel2application);
//        end

        async_rst_n   = 1'b0;
        s_axis_tdata  = '0;
        s_axis_tvalid = 1'b0;
        s_axis_tlast  = 1'b0;
        s_axis_tuser  = '0;

        repeat (6) @(negedge app_clk);
        async_rst_n = 1'b1;

        begin : wait_for_reset_release
            repeat (16) begin
                @(negedge app_clk);
                if (sync_pxl_rst_n && sync_app_rst_n)
                    disable wait_for_reset_release;
            end
            $fatal(1, "Reset release timed out: pixel=%b app=%b",
                   sync_pxl_rst_n, sync_app_rst_n);
        end

        send_frames(FRAMES, ACTIVE_LINES, MONO_MODE, DATA_TYPE);

        repeat (40) @(negedge app_clk);

        if (fifo_expected.size() != 0)
            $fatal(1, "%0d CDC writes still pending after drain",
                   fifo_expected.size());

        if (errors != 0 || expected.size() != 0)
            $fatal(1, "Output check failed: mismatches=%0d missing=%0d observed=%0d",
                   errors, expected.size(), observed);

        $display("PASS: %0d frames, %0d active lines/frame, %0d output beats",
                 FRAMES, ACTIVE_LINES, observed);
        $finish;
    end
endmodule
